# Small read-only JSON feed for the SnowWay iPhone app's native features (Siri, Shortcuts, Spotlight).
# Public forecast data only, the same numbers every resort page shows. Cached for 15 minutes.
module Api
  class AppController < ApplicationController
    before_action { expires_in 15.minutes, public: true }
    # Forecast data only changes when the forecasts refresh (every 6 hours). Each answer says when the next refresh
    # is due, so the app shows its saved copy until then without asking. After that it asks "anything new since
    # this version?" and gets a 304 with no body (and no ranking work) when nothing changed.
    REFRESH_EVERY = 6.hours
    REFRESHED_KEY = "forecasts:refreshed_at"
    before_action :forecast_version_check, only: %i[powder resorts mine resort forecast plan]

    # Top resorts by forecast snow: the answer to "Hey Siri, where's the powder?"
    # Optional: pass=epic|ikon|indy|mountain_collective, and lat/lng (+ miles, default 300) for "near me".
    # With nearest=1 and lat/lng: the closest resorts at any distance, nearest first.
    def powder
      week = Resort.projected_totals(days: 7)
      three = Resort.projected_totals(days: 3)
      list = Resort.where(id: week.keys).to_a
      list = list.select { |r| r.on_pass?(params[:pass]) } if Resort::PICKABLE_PASSES.key?(params[:pass])
      near = params[:lat].present? && params[:lng].present?
      limit = params.fetch(:limit, 5).to_i.clamp(1, params[:map].present? ? 200 : 50)
      if near
        lat, lng, miles = params[:lat].to_f, params[:lng].to_f, params.fetch(:miles, 300).to_i.clamp(25, 1000)
      end
      top =
        if near && params[:nearest].present?
          # Far from the mountains (most of the world): the closest resorts at any distance, nearest first.
          list.sort_by { |r| r.exact_miles_from(lat, lng) }.first(limit)
        else
          list = list.select { |r| r.miles_from(lat, lng) <= miles } if near
          list.sort_by { |r| -week[r.id].to_f }.first(limit)
        end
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
      render json: { resorts: list.first(q.present? ? 25 : 50).map { |r| { slug: r.slug, name: r.name, region: region(r), lat: r.latitude&.to_f&.round(4), lng: r.longitude&.to_f&.round(4) } } }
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

    # The resort's lifts and runs from OpenStreetMap (db/resort_maps, built by script/resort_maps.py), drawn under the
    # tracker's day map and used to name runs. Changes only when we rebuild the files, so phones may cache it for a day.
    def map
      file = ResortMap.file(params[:slug])
      return head :not_found unless file
      expires_in 1.day, public: true
      send_file file, type: "application/json", disposition: "inline"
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
        # The lodging window around the biggest snow day (the same dates the resort's places-to-stay page uses).
        storm_stay: Affiliate.storm(ResortSummary.new(r))&.then { |st| { peak: st[:peak].iso8601, checkin: st[:checkin].iso8601, checkout: st[:checkout].iso8601 } },
        updated_at: rows.maximum(:updated_at),
        report: report_json(r),
        gear: gear_json(r),
        hours: hours_json(r),
        days: rows.map { |d|
          { date: d.forecast_date.iso8601, snow_in: d.snowfall_inches.to_f.round(1), summit_in: d.snowfall_summit_inches&.to_f&.round(1),
            high_f: d.temp_high_f, low_f: d.temp_low_f, wind_mph: d.wind_max_mph, sky: WeatherData::WEATHER_CODES.dig(d.weather_code, :description) }
        })
    end

    # The signed, timed key the email signup needs (the same bot guard as the website's forms). Never cached.
    def signup_key
      expires_now
      render json: { key: Subscriber.form_key }
    end

    # The crews this phone is in (the app reads the crew_<token> cookies its web view already has).
    # Public crew-page data only: anyone with a crew's link can see the same.
    def crews
      expires_now # who's in changes any time a friend joins
      tokens = params[:tokens].to_s.split(",").map(&:strip).grep(/\A[a-z0-9]{8}\z/).first(20)
      list = Crew.where(token: tokens).includes(:members, :home_resort).index_by(&:token)
      render json: { crews: tokens.filter_map { |t| list[t] }.map { |c| crew_json(c) } }
    end

    # The trip planner for the app's native Plan tab: the same ranking as /plan (TripPlanner), as JSON.
    # Params: when (a date option key) or starts_on + ends_on, where (resort or state), crew (token) or pass, limit.
    def plan
      expires_now if params[:crew].present? # depends on who's in the crew
      options = TripPlanner.date_options
      chosen = plan_dates || options.find { |o| o.key == params[:when] } || options.first
      where = params[:where].to_s.squish.truncate(60, omission: "")
      resort, state = TripPlanner.resolve_where(where)
      crew = Crew.includes(:members).find_by(token: params[:crew].to_s) if params[:crew].to_s.match?(/\A[a-z0-9]{8}\z/)
      pass = params[:pass].presence_in(Resort::PICKABLE_PASSES.keys)
      near = [ params[:lat].to_f, params[:lng].to_f ] if params[:lat].present? && params[:lng].present?
      planner = TripPlanner.new(starts_on: chosen.starts_on, ends_on: chosen.ends_on, crew: crew, pass: pass, resort: resort, state: state, near: near)
      picks = planner.picks(limit: params.fetch(:limit, 8).to_i.clamp(1, 20))
      render json: {
        date_options: options.map { |o| date_json(o) },
        when: date_json(chosen),
        where_label: resort&.name || state,
        where_missed: where.present? && !where.casecmp?("anywhere") && resort.nil? && state.nil?,
        forecast: planner.forecast?,
        month: Date::MONTHNAMES[chosen.starts_on.month],
        max_days: Trip::MAX_DAYS,
        places: (Resort.distinct.order(:state_province).pluck(:state_province).compact if params[:places].present?),
        place_resorts: (place_resorts if params[:places].present?),
        # "Where are you headed?" starts with the resorts closest to the phone (nearby=1, with lat and lng).
        nearby: (nearby_resorts(near) if params[:nearby].present? && near),
        # "Gear reviewers like": the same seasonal guide as the website's gear strip (it carries the Amazon links).
        gear_path: "/guides/#{GearPicks.warm(Date.current).guide.last}",
        picks: picks.map { |p|
          { slug: p.resort.slug, name: p.resort.name, region: region(p.resort), airport: p.resort.nearest_airport_code,
            kind: p.kind.to_s, value: p.value, coverage: p.coverage_label, everyone: p.everyone?, your_pick: p.resort == resort }
            .merge(trip_facts(p.resort))
        }
      }.compact
    end

    # This phone's upcoming crew trips (the tokens come from the crew cookies its web view keeps), for the Plan tab.
    def trips
      expires_now # member names, per crew
      tokens = params[:tokens].to_s.split(",").map(&:strip).grep(/\A[a-z0-9]{8}\z/).first(20)
      list = Trip.upcoming.joins(:crew).where(crews: { token: tokens }).includes(:resort, :rsvps, crew: :members).limit(5)
      render json: { trips: list.map { |t|
        { token: t.token, url: "/trip/#{t.token}", resort: t.resort.name, slug: t.resort.slug, crew: t.crew.name,
          dates: t.dates_label, countdown: t.countdown_label, going: t.going.size, members: t.crew.members.size,
          waiting: t.waiting.map(&:display_name).first(2),
          crew_token: t.crew.token, starts_on: t.starts_on.iso8601, ends_on: t.ends_on.iso8601 }
      } }
    end

    # The Plan tab's reading list: the trip-planning starters, then every guide topic.
    def guides
      starters = [
        [ "map", "Plan a ski trip", "Step by step, from dates to packing", "/guides/how-to-plan-a-ski-trip" ],
        [ "dollarsign.circle", "What a ski trip costs", "Tickets, lodging, rentals, food", "/guides/ski-trip-cost" ],
        [ "ticket", "Ikon vs Epic", "Which pass fits where you ski", "/ikon-vs-epic" ],
        [ "jacket", "What to wear skiing", "Layers for cold and powder days", "/guides/what-to-wear-skiing" ]
      ]
      render json: {
        starters: starters.map { |symbol, title, blurb, path| { symbol:, title:, blurb:, path: } },
        topics: GuideTopic.all.map { |t| { name: t.name, path: "/guides/#{t.slug}", count: t.guides.size } }
      }
    end

    private

    def forecast_version_check
      return if action_name == "plan" && params[:crew].present? # depends on who's in the crew, not only the forecast
      # The version is when the last full refresh finished (not the newest row, which moves mid-refresh), and the
      # answers also depend on today's date (totals, weekends, countdowns), so a new day is a new version.
      version = Rails.cache.read(REFRESHED_KEY) || SnowForecast.maximum(:updated_at)
      due = version && version + REFRESH_EVERY + 10.minutes
      due = 15.minutes.from_now unless due && due > Time.current
      due = [ due, Time.current.end_of_day + 1.minute ].min # never carry yesterday's totals past midnight
      due = [ due, 1.hour.from_now ].min if action_name == "forecast" # "snow starts" and "snowing now" move by the hour
      response.headers["X-SnowWay-Next-Refresh"] = due.iso8601
      fresh_when(etag: [ "app-feed-2", ENV["RAILWAY_GIT_COMMIT_SHA"], version&.to_i, Date.current.iso8601, request.path, request.query_parameters.sort ], public: true)
    end

    def date_json(o) = { key: o.key, label: o.label, starts_on: o.starts_on.iso8601, ends_on: o.ends_on.iso8601 }

    # Dates someone picked: today or later, at most Trip::MAX_DAYS long (the same rule as /plan).
    # Planning facts for the Plan tab (2.1+): getting there, what a day costs, whether it's open, and the pages that
    # book the trip. Older apps ignore these keys.
    def nearby_resorts(near, count = 4)
      Resort.all.min_by(count) { |r| r.exact_miles_from(*near) }
        .map { |r| { slug: r.slug, name: r.name, region: region(r), miles: r.miles_from(*near) } }
    end

    def trip_facts(r)
      tickets = LiftTickets.for(r)
      { airport_name: r.airport_name, opening: r.opening_label,
        lift_ticket: (tickets && LiftTickets.top_price(tickets)&.round),
        lift_tickets_path: ("/resorts/#{r.slug}/lift-tickets" if tickets),
        stay_path: ("/resorts/#{r.slug}/where-to-stay" if Lodging.slugs.include?(r.slug)) }.compact
    end

    def plan_dates
      from, to = Date.parse(params[:starts_on].to_s), Date.parse(params[:ends_on].to_s)
      return unless from >= Date.current && to >= from && (to - from).to_i < Trip::MAX_DAYS
      TripPlanner::DateOption.new(key: "custom", label: "Your dates", starts_on: from, ends_on: to)
    rescue Date::Error
      nil
    end

    def crew_json(c)
      lead = c.lead
      url = "https://snowway.app/crew/#{c.token}"
      { token: c.token, name: c.name, url: url, home: c.home_resort&.name,
        members: c.members.sort_by(&:created_at).map { |m| { name: m.display_name, pass: m.pass_label } },
        pick: lead && { slug: lead[0].slug, name: lead[0].name, region: region(lead[0]), next_7_days_in: lead[1].to_i, next_3_days_in: lead[2].to_i,
                        daily_in: daily_inches([ lead[0] ])[lead[0].id] },
        next_trip: c.trips.upcoming.includes(:resort).first&.then { |t| { token: t.token, resort: t.resort.name, dates: t.dates_label, countdown: t.countdown_label, going: t.going.size } },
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

    # The snow report tiles, as on the resort page: new snow, snow on the ground (one station), now, and the links.
    def report_json(r)
      summary = ResortSummary.new(r)
      station = r.snow_depth_station
      links = ResortLinks.for(r)
      now = summary.conditions?
      {
        last_24h_in: summary.last_24h, last_7_days_in: summary.last_7_days,
        depth_in: (r.snow_depth_in if station), depth_station: station&.dig("name"),
        season: r.season_status&.dig(:detail),
        wind_mph: (r.current_wind_mph if now), sky: (summary.weather_description if now),
        base_ft: r.elevation_base,
        official_url: r.website_url.presence,
        webcams_path: ("/resorts/#{r.slug}/webcams" if links["webcams"]),
        trail_map_path: ("/resorts/#{r.slug}/trail-map" if links["trail_map"]),
        # 2.1: the resort's own webcams and trail map, opened straight in the in-app browser.
        webcams_url: links["webcams"], trail_map_url: links["trail_map"]
      }.compact
    end

    # This week's gear at the resort, matched to the forecast (the same picks as the resort page).
    def gear_json(r)
      gear = ConditionsGear.new(ResortSummary.new(r))
      note = gear.storm? ? "Matched to the #{gear.summary.total.round} inches in the forecast" : "Matched to this week's weather"
      note += " and lows near #{gear.coldest}°F" if gear.cold? && gear.coldest
      {
        note: note + ".",
        sets: gear.sets.map { |g|
          { title: g.title, items: g.items.map { |label, query| { label: label, url: Affiliate.gear_url(query) } },
            guide: { label: g.guide_label, path: "/guides/#{g.guide_slug}" } }
        }
      }
    end

    # The next 14 days at mid-mountain in 3-hour blocks (the app shows 3 days free, all 14 with Plus). "at" is the
    # block's start (Unix seconds, so the app can drop blocks that have passed), "t" is resort local time for labels.
    def hours_json(r)
      hours = r.upcoming_hours(14 * 24)
      hours.each_slice(3).filter_map { |block|
        h = block.first
        next unless h["t"] && h["at"]
        snow = block.sum { |x| x["snow_in"].to_f }.round(1)
        { at: h["at"], t: h["t"], temp_f: h["temp_f"], snow_in: snow, rain: snow.zero? && block.any? { |x| x["rain"] },
          wind_mph: h["wind_mph"], sky: WeatherData::WEATHER_CODES.dig(h["code"], :description) }
      }
    end

    # Every resort, grouped by state or province (A to Z), for the Plan tab's "Where" picker.
    def place_resorts
      Resort.where.not(state_province: [ nil, "" ]).order(:state_province, :name).pluck(:state_province, :name, :slug)
        .group_by(&:first).map { |state, rows| { state: state, resorts: rows.map { |_, name, slug| { name: name, slug: slug } } } }
    end

    def region(r) = [ r.state_province, r.country ].compact_blank.uniq.join(", ")
  end
end
