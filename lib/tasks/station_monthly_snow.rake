namespace :resorts do
  # Feeds the "When does it snow in <state>" studies (SnowTiming). Same stations, rule and seasons as resorts:station_odds.
  # STATES=Colorado,Utah limits it to some states.
  desc "Write db/station_monthly_snow.yml: average new-snow water per month at each resort's SNOTEL station, 10 seasons"
  task station_monthly_snow: :environment do
    require "net/http"
    stations = YAML.load_file(Rails.root.join("db/snow_stations.yml"))
    only = ENV["STATES"].to_s.split(",").map(&:strip)
    slugs = ENV["SLUGS"].to_s.split(",").map(&:strip)
    file = Rails.root.join("db/station_monthly_snow.yml")
    out = File.exist?(file) ? YAML.load_file(file) : { "resorts" => {} }
    out["source"] = "USDA NRCS SNOTEL station measurements, July 2015 to June 2025. New-snow water is the daily rise in the snow " \
                    "pillow's water reading on days it rose 0.1 inch or more and averaged 34°F or colder (the same rule as the powder " \
                    "day odds), summed by month and averaged over the seasons with readings on 20 or more days of that month."
    out["generated_on"] = Date.current.iso8601
    stations["resorts"].each do |slug, st|
      r = Resort.find_by(slug: slug) or next
      next if only.any? && !only.include?(r.state_province)
      next if slugs.any? && !slugs.include?(slug)
      next unless PowderOdds.measured(r) # only stations the site already uses
      uri = URI("https://wcc.sc.egov.usda.gov/awdbRestApi/services/v1/data?" + { stationTriplets: st["triplet"], elements: "WTEQ,TAVG",
        duration: "DAILY", beginDate: "2015-06-30", endDate: "2025-06-30" }.to_query)
      body = nil
      3.times do |attempt|
        res = Net::HTTP.get_response(uri)
        if res.code == "200" then body = JSON.parse(res.body); break end
        sleep 10 * (attempt + 1)
      end
      next puts("#{slug}: skipped") unless body
      el = Array(body.first&.dig("data")).to_h { |e| [ e.dig("stationElement", "elementCode"), e["values"].to_h { |v| [ v["date"], v["value"] ] } ] }
      swe, temp = el.fetch("WTEQ", {}), el.fetch("TAVG", {})
      water = Hash.new { |h, k| h[k] = Hash.new(0.0) } # month => { season => new-snow water }
      valid = Hash.new { |h, k| h[k] = Hash.new(0) }   # month => { season => days with readings }
      (Date.new(2015, 7, 1)..Date.new(2025, 6, 30)).each do |d|
        a, b, t = swe[d.to_s], swe[(d - 1).to_s], temp[d.to_s]
        next unless a && b && t
        s = d.month >= 7 ? d.year : d.year - 1
        valid[d.month][s] += 1
        water[d.month][s] += a - b if a - b >= 0.1 && t <= 34
      end
      months = r.ski_season_months.filter_map do |m|
        full = valid[m].select { |_, n| n >= 20 }.keys
        [ m, (full.sum { |s| water[m][s] } / full.size).round(2) ] if full.size >= 8
      end.to_h
      next puts("#{slug}: too few seasons") if months.size < 6
      out["resorts"][slug] = { "water_in" => months }
      puts "#{slug}: #{months.inspect}"
      sleep 0.5
    end
    File.write(file, out.to_yaml)
  end
end
