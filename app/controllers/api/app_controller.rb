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
      top = list.sort_by { |r| -week[r.id].to_f }.first(params.fetch(:limit, 5).to_i.clamp(1, params[:map].present? ? 200 : 50))
      days = daily_inches(top) if params[:daily].present? # the native Powder list draws a small bar per day
      render json: { updated_at: SnowForecast.maximum(:updated_at),
                     resorts: top.map { |r| card(r, week, three).merge(near ? { miles: r.miles_from(lat, lng) } : {}).merge(days ? { daily_in: days[r.id] } : {}) } }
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

    # Everything the native resort screen draws: 14 days of base and summit snow, temps and sky, plus the basics.
    def forecast
      r = Resort.find_by!(slug: params[:slug])
      rows = r.snow_forecasts.where(forecast_date: Resort.forecast_window(days: 14)).order(:forecast_date)
      week, three = Resort.projected_totals(days: 7), Resort.projected_totals(days: 3)
      render json: card(r, week, three).merge(
        id: r.id,
        next_14_days_in: rows.sum { |d| d.snowfall_inches.to_f }.round,
        last_48h_in: Resort.recent_totals.fetch(r.id, 0.0).round,
        passes: Resort::PICKABLE_PASSES.select { |k, _| r.on_pass?(k) }.values,
        status: r.season_status&.dig(:label),
        summit_ft: r.elevation_summit, mid_ft: r.mid_elevation, vertical_ft: r.vertical_drop,
        airport: r.nearest_airport_code,
        snow_starts_at: (starts = r.snow_start)[0]&.iso8601, snowing_now: starts[1],
        updated_at: rows.maximum(:updated_at),
        days: rows.map { |d|
          { date: d.forecast_date.iso8601, snow_in: d.snowfall_inches.to_f.round(1), summit_in: d.snowfall_summit_inches&.to_f&.round(1),
            high_f: d.temp_high_f, low_f: d.temp_low_f, wind_mph: d.wind_max_mph, sky: WeatherData::WEATHER_CODES.dig(d.weather_code, :description) }
        })
    end

    # The crews this phone is in (the app reads the crew_<token> cookies its web view already has).
    # Public crew-page data only: anyone with a crew's link can see the same.
    def crews
      tokens = params[:tokens].to_s.split(",").map(&:strip).grep(/\A[a-z0-9]{8}\z/).first(20)
      list = Crew.where(token: tokens).includes(:members, :home_resort).index_by(&:token)
      render json: { crews: tokens.filter_map { |t| list[t] }.map { |c| crew_json(c) } }
    end

    private

    def crew_json(c)
      lead = c.lead
      url = "https://snowway.app/crew/#{c.token}"
      { token: c.token, name: c.name, url: url, home: c.home_resort&.name,
        members: c.members.sort_by(&:created_at).map { |m| { name: m.display_name, pass: m.pass_label } },
        pick: lead && { slug: lead[0].slug, name: lead[0].name, region: region(lead[0]), next_7_days_in: lead[1].to_i, next_3_days_in: lead[2].to_i },
        invite_text: c.invite_text(url, lead) }
    end

    # { resort_id => [7 daily inches, today first] }
    def daily_inches(resorts)
      window = Resort.forecast_window(days: 7).to_a
      rows = SnowForecast.where(resort_id: resorts.map(&:id), forecast_date: window).pluck(:resort_id, :forecast_date, :snowfall_inches)
      by = rows.each_with_object(Hash.new { |h, k| h[k] = {} }) { |(id, d, v), h| h[id][d] = v.to_f.round(1) }
      resorts.to_h { |r| [ r.id, window.map { |d| by[r.id][d] || 0.0 } ] }
    end

    def card(r, week, three)
      { slug: r.slug, name: r.name, region: region(r), next_3_days_in: three[r.id].to_f.round, next_7_days_in: week[r.id].to_f.round,
        temp_f: r.current_temp_f, url: "https://snowway.app/resorts/#{r.slug}",
        lat: r.latitude&.to_f&.round(4), lng: r.longitude&.to_f&.round(4) }
    end

    def region(r) = [ r.state_province, r.country ].compact_blank.uniq.join(", ")
  end
end
