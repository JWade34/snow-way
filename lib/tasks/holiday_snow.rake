namespace :resorts do
  # Feeds the holiday weekend snow studies (HolidaySnow): MLK weekend and Presidents' Day weekend. Same stations as the
  # powder day odds (good/ok quality only). For every holiday weekend from 2011 to 2026 (Saturday to Monday): snow depth
  # on Saturday, and which days of the weekend got new snow (same new-snow rule as the powder day odds and Christmas study).
  desc "Write db/holiday_snow.yml: MLK and Presidents' Day weekend snow depth and new snow at each resort's SNOTEL station"
  task holiday_snow: :environment do
    require "net/http"
    stations = YAML.load_file(Rails.root.join("db/snow_stations.yml"))
    first, last = 2011, 2026
    out = {
      "source" => "USDA NRCS SNOTEL station measurements, holiday weekends #{first} to #{last}. Depth is the station's snow depth " \
                  "sensor reading on the Saturday of the weekend. New snow means the snow pillow's water reading rose 0.1 inch or more " \
                  "(about an inch of snow) on Saturday, Sunday or Monday on a day that averaged 34°F or colder, the same rule as the powder day odds.",
      "generated_on" => Date.current.iso8601, "resorts" => {}
    }
    weekends = HolidaySnow::HOLIDAYS.keys.index_with { |h| (first..last).to_h { |y| [ y, HolidaySnow.monday(h, y) ] } }
    stations["resorts"].each do |slug, st|
      r = Resort.find_by(slug: slug) or next
      next unless PowderOdds.measured(r)
      uri = URI("https://wcc.sc.egov.usda.gov/awdbRestApi/services/v1/data?" + { stationTriplets: st["triplet"], elements: "SNWD,WTEQ,TAVG",
        duration: "DAILY", beginDate: "#{first}-01-01", endDate: "#{last}-02-28" }.to_query)
      body = nil
      3.times do |attempt|
        res = Net::HTTP.get_response(uri)
        if res.code == "200" then body = JSON.parse(res.body); break end
        sleep 10 * (attempt + 1)
      end
      next puts("#{slug}: skipped") unless body
      el = Array(body.first&.dig("data")).to_h { |e| [ e.dig("stationElement", "elementCode"), e["values"].to_h { |v| [ v["date"], v["value"] ] } ] }
      depth, swe, temp = el.fetch("SNWD", {}), el.fetch("WTEQ", {}), el.fetch("TAVG", {})
      entry = weekends.to_h do |holiday, mondays|
        years = mondays.filter_map do |y, mon|
          sat = mon - 2
          d = depth[sat.iso8601]
          next if d.nil? || d.negative?
          fresh = (sat..mon).count do |day|
            a, b, t = swe[day.iso8601], swe[(day - 1).iso8601], temp[day.iso8601]
            a && b && t && a - b >= 0.1 && t <= 34
          end
          [ y, { "depth_in" => d.round, "new_snow_days" => fresh } ]
        end.to_h
        [ holiday, years ]
      end
      next puts("#{slug}: too few weekends") if entry.values.any? { |y| y.size < 10 }
      out["resorts"][slug] = entry
      puts "#{slug}: #{entry.transform_values(&:size)}"
      sleep 0.5
    end
    File.write(Rails.root.join("db/holiday_snow.yml"), out.to_yaml)
  end
end
