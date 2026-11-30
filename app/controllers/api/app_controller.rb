# Small read-only JSON feed for the SnowWay iPhone app's native features (Siri, Shortcuts, Spotlight).
# Public forecast data only, the same numbers every resort page shows. Cached for 15 minutes.
module Api
  class AppController < ApplicationController
    before_action { expires_in 15.minutes, public: true }

    # Top resorts by forecast snow: the answer to "Hey Siri, where's the powder?"
    # Optional: pass=epic|ikon|indy|mountain_collective, and lat/lng (+ miles, default 300) for "near me".
    def powder
      week = Resort.projected_totals(days: 7)
      three = Resort.projected_totals(days: 3)
      list = Resort.where(id: week.keys).to_a
      list = list.select { |r| r.on_pass?(params[:pass]) } if Resort::PICKABLE_PASSES.key?(params[:pass])
      near = params[:lat].present? && params[:lng].present?
      if near
        lat, lng, miles = params[:lat].to_f, params[:lng].to_f, params.fetch(:miles, 300).to_i.clamp(25, 1000)
        list = list.select { |r| r.miles_from(lat, lng) <= miles }
      end
      top = list.sort_by { |r| -week[r.id].to_f }.first(params.fetch(:limit, 5).to_i.clamp(1, 20))
      render json: { updated_at: SnowForecast.maximum(:updated_at),
                     resorts: top.map { |r| card(r, week, three).merge(near ? { miles: r.miles_from(lat, lng) } : {}) } }
    end

    # Resort search for Siri's resort picker. With no query, the snowiest resorts come first.
    def resorts
      q = params[:q].to_s.strip
      scope = q.present? ? Resort.where("name LIKE ?", "%#{Resort.sanitize_sql_like(q)}%").order(:name) : Resort.order(:name)
      scope = scope.where(slug: params[:slugs].to_s.split(",")) if params[:slugs].present?
      week = Resort.projected_totals(days: 7)
      list = scope.limit(500).to_a
      list = list.sort_by { |r| -week[r.id].to_f } if q.blank?
      render json: { resorts: list.first(q.present? ? 25 : 50).map { |r| { slug: r.slug, name: r.name, region: region(r) } } }
    end

    # "My mountains" on the app home: the starred resorts, in the order given (home mountain first).
    def mine
      slugs = params[:slugs].to_s.split(",").map(&:strip).compact_blank.uniq.first(20)
      by_slug = Resort.where(slug: slugs).index_by(&:slug)
      week, three = Resort.projected_totals(days: 7), Resort.projected_totals(days: 3)
      render json: { resorts: slugs.filter_map { |s| by_slug[s] }.map { |r| card(r, week, three) } }
    end

    def resort
      r = Resort.find_by!(slug: params[:slug])
      render json: card(r, Resort.projected_totals(days: 7), Resort.projected_totals(days: 3))
    end

    private

    def card(r, week, three)
      { slug: r.slug, name: r.name, region: region(r), next_3_days_in: three[r.id].to_f.round, next_7_days_in: week[r.id].to_f.round,
        temp_f: r.current_temp_f, url: "https://snowway.app/resorts/#{r.slug}" }
    end

    def region(r) = [ r.state_province, r.country ].compact_blank.uniq.join(", ")
  end
end
