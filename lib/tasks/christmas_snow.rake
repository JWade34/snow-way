namespace :resorts do
  # Feeds the white Christmas odds study (WhiteChristmas). Same stations as the powder day odds (good/ok quality only).
  # For every Christmas from 2010 to 2025: snow depth on the ground on December 25, and whether new snow fell on
  # December 24 or 25 (same new-snow rule as the powder day odds).
  desc "Write db/christmas_snow.yml: Christmas Day snow depth and Christmas Eve/Day new snow at each resort's SNOTEL station"
  task christmas_snow: :environment do
    require "net/http"
    stations = YAML.load_file(Rails.root.join("db/snow_stations.yml"))
    first, last = 2010, 2025
    out = {
      "source" => "USDA NRCS SNOTEL station measurements, Christmas #{first} to Christmas #{last}. Depth is the station's snow depth " \
                  "sensor reading on December 25. New snow means the snow pillow's water reading rose 0.1 inch or more (about an inch " \
                  "of snow) on December 24 or 25 on a day that averaged 34°F or colder, the same rule as the powder day odds.",
      "generated_on" => Date.current.iso8601, "resorts" => {}
    }
    stations["resorts"].each do |slug, st|
      r = Resort.find_by(slug: slug) or next
      next unless PowderOdds.measured(r) # only stations the site already uses
      uri = URI("https://wcc.sc.egov.usda.gov/awdbRestApi/services/v1/data?" + { stationTriplets: st["triplet"], elements: "SNWD,WTEQ,TAVG",
        duration: "DAILY", beginDate: "#{first}-12-01", endDate: "#{last}-12-31" }.to_query)
      body = nil
      3.times do |attempt|
        res = Net::HTTP.get_response(uri)
        if res.code == "200" then body = JSON.parse(res.body); break end
        sleep 10 * (attempt + 1)
      end
      next puts("#{slug}: skipped") unless body
      el = Array(body.first&.dig("data")).to_h { |e| [ e.dig("stationElement", "elementCode"), e["values"].to_h { |v| [ v["date"], v["value"] ] } ] }
      depth, swe, temp = el.fetch("SNWD", {}), el.fetch("WTEQ", {}), el.fetch("TAVG", {})
      years = (first..last).filter_map do |y|
        d = depth["#{y}-12-25"]
        next if d.nil? || d.negative?
        fresh = [ 24, 25 ].any? do |day|
          a, b, t = swe["#{y}-12-#{day}"], swe["#{y}-12-#{day - 1}"], temp["#{y}-12-#{day}"]
          a && b && t && a - b >= 0.1 && t <= 34
        end
        [ y, { "depth_in" => d.round, "new_snow" => fresh } ]
      end.to_h
      next puts("#{slug}: too few Christmases (#{years.size})") if years.size < 10
      out["resorts"][slug] = { "christmases" => years }
      puts "#{slug}: #{years.size} Christmases"
      sleep 0.5
    end
    File.write(Rails.root.join("db/christmas_snow.yml"), out.to_yaml)
  end
end
