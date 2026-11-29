# Mountain bike frame sizes by rider height, for /mountain-bike-size-chart.
# The page's calculator (mtb_size_controller.js) gets these tables as JSON, so the numbers live only here.
# Heights are in cm. Brand charts overlap on purpose: in an overlap, either size can fit.
#
# Sources (read 2026-11-29):
# - Academy Sports + Outdoors, "What size mountain bike do I need?": a general chart with frame sizes in inches.
# - Trek Fuel EX size chart with inseam, as published by Ridley's Cycle (a Trek dealer).
# - Giant Trance size chart, as published by Edinburgh Bicycle Co-op (a Giant dealer).
# - Santa Cruz Hightower size chart, as published by Leisure Lakes Bikes (a Santa Cruz dealer).
# - Trek, "What size mountain bike do I need?": reach, and going up or down a size.
# - Santa Cruz Rider Support, "Bike sizing": 2-3 inches of standover clearance on a mountain bike.
# - The Pro's Closet, "Specialized S-Sizing explained".
module MtbSize
  READ_ON = Date.new(2026, 11, 29)

  # [size, min cm, max cm, frame size in inches]
  GENERAL = [
    [ "XS", 148, 158, "13 to 14 in" ], [ "S", 158, 168, "15 to 16 in" ], [ "M", 168, 178, "17 to 18 in" ],
    [ "L", 178, 185, "19 to 20 in" ], [ "XL", 185, 193, "21 to 22 in" ], [ "XXL", 193, 198, "23 to 24 in" ]
  ].freeze

  # [size, min cm, max cm] (+ inseam min/max cm for Trek)
  BRANDS = [
    { key: "trek", name: "Trek Fuel EX", via: "Ridley's Cycle",
      sizes: [ [ "XS", 137, 155, 64, 73 ], [ "S", 153, 167, 72, 79 ], [ "M", 161, 172, 76, 81 ], [ "M/L", 166, 179, 77, 84 ], [ "L", 177, 188, 83, 88 ], [ "XL", 186, 196, 87, 92 ] ] },
    { key: "giant", name: "Giant Trance", via: "Edinburgh Bicycle Co-op",
      sizes: [ [ "S", 163, 172 ], [ "M", 171, 180 ], [ "L", 179, 188 ], [ "XL", 187, 198 ] ] },
    { key: "santa_cruz", name: "Santa Cruz Hightower", via: "Leisure Lakes Bikes",
      sizes: [ [ "S", 155, 165 ], [ "M", 165, 175 ], [ "L", 175, 185 ], [ "XL", 183, 193 ], [ "XXL", 193, 201 ] ] }
  ].freeze

  SOURCES = [
    [ "Academy Sports + Outdoors: What size mountain bike do I need?", "https://www.academy.com/expert-advice/what-size-mountain-bike-do-i-need" ],
    [ "Ridley's Cycle: Trek Fuel EX size chart", "https://www.ridleys.com/products/trek-fuel-ex-pg1624.htm" ],
    [ "Edinburgh Bicycle Co-op: Giant bike sizing guide", "https://www.edinburghbicycle.com/info/bike-sizing-by-brand/giant-bikes-sizing-guide" ],
    [ "Leisure Lakes Bikes: Santa Cruz size guide", "https://www.leisurelakesbikes.com/blog/santa-cruz-size-guide/" ],
    [ "Trek: What size mountain bike do I need?", "https://www.trekbikes.com/us/en_US/mountain_buyers_guide/size/" ],
    [ "Santa Cruz Bicycles Rider Support: Bike sizing", "https://ridersupport.santacruzbicycles.com/bike-sizing" ],
    [ "The Pro's Closet: Specialized S-Sizing explained", "https://theproscloset.com/blogs/news/specialized-s-sizing-explained" ]
  ].freeze

  module_function

  def cm(feet, inches = 0) = ((feet * 12 + inches) * 2.54).round

  def ft_in(cm)
    total = (cm / 2.54).round
    "#{total / 12}'#{total % 12}\""
  end

  # Every size whose range includes this height (two in an overlap).
  def matches(sizes, height_cm)
    sizes.select { |s| height_cm >= s[1] && height_cm <= s[2] }.map(&:first)
  end

  def general(height_cm)
    row = GENERAL.find { |s| height_cm >= s[1] && height_cm < s[2] } ||
          (height_cm == GENERAL.last[2] ? GENERAL.last : nil)
    row && { size: row[0], frame: row[3] }
  end

  def heights = (4..6).flat_map { |ft| (0..11).map { |i| [ ft, i ] } }.select { |ft, i| cm(ft, i).between?(150, 198) }.select { |_, i| i.even? }

  def to_json_data
    { general: GENERAL, brands: BRANDS.map { |b| { name: b[:name], sizes: b[:sizes] } } }.to_json
  end
end
