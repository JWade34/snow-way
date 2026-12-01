# Fun images to send friends, in the SocialCard look (dark slate, falling snow, cyan + amber).
#   ShareCard.storm(resort, format: :story).to_png   # "Vail 14" next 7 days. Powder day incoming."
#   ShareCard.crew(crew, format: :square).to_png     # "Saturday Shredders powder pick: Vail 14""
# Formats: story 1080x1920 (texts, Instagram stories), square 1080x1080 (group chats, feeds).
class ShareCard < SocialCard
  FORMATS = { story: [ 1080, 1920 ], square: [ 1080, 1080 ] }.freeze
  ICE = [ 186, 230, 253 ].freeze # sky-200, for the big flakes

  # The headline line scales with the storm. Plain and a little cheeky.
  def self.vibe(inches)
    case inches
    when 24.. then "Call in sick?"
    when 12...24 then "Powder day incoming"
    when 6...12 then "Fresh snow on the way"
    when 1...6 then "A little fresh snow"
    else "Bluebird week ahead"
    end
  end

  def self.storm(resort, format: :story)
    inches = Resort.projected_totals.fetch(resort.id, 0.0).round
    new(format:, data: { kind: :storm, name: resort.name, place: [ resort.state_province, resort.country ].compact_blank.uniq.join(", "),
                         inches:, path: "snowway.app/resorts/#{resort.slug}" })
  end

  # lead is the crew's top resort from Crew#ranking: [resort, 7-day inches, 3-day inches].
  def self.crew(crew, lead, format: :square)
    new(format:, data: { kind: :crew, crew: crew.name, members: crew.members.count, name: lead&.first&.name, home: crew.home_resort_id.present?,
                         place: lead && [ lead[0].state_province, lead[0].country ].compact_blank.uniq.join(", "), inches: lead ? lead[1].to_i : 0 })
  end

  def initialize(format: :story, data: {})
    @w, @h = FORMATS.fetch(format.to_sym, FORMATS[:story])
    @data = data
  end

  def to_png
    @img = background
    flakes
    @data[:kind] == :crew ? draw_crew : draw_storm
    @img.write_to_buffer(".png", compression: 9)
  end

  private

  def story? = @h > 1400

  # Long names (Arizona Snowbowl, Jackson Hole Mountain Resort) get a smaller font before they'd need "…".
  def shrink_to_fit(str, size, max_width)
    min = (size * 0.62).round
    size -= 4 while size > min && render(ERB::Util.h(str.to_s), size, "ExtraBold").width > max_width
    size
  end

  def draw_storm
    d = @data
    snow = d[:inches].positive?
    y = story? ? 230 : 80
    logo(y, size: story? ? 60 : 48)
    y += story? ? 170 : 120
    text(snow ? "SNOW ALERT" : "SNOW FORECAST", y, size: story? ? 40 : 34, weight: "ExtraBold", color: AMBER, align: :center, spacing: 8)
    y += story? ? 80 : 62
    name_size = shrink_to_fit(d[:name], story? ? 104 : 84, @w - 2 * PAD)
    text(fit(d[:name], name_size, "ExtraBold", @w - 2 * PAD), y, size: name_size, weight: "ExtraBold", color: WHITE, align: :center)
    y += name_size + (story? ? 34 : 22)
    text(d[:place].to_s, y, size: story? ? 40 : 34, weight: "SemiBold", color: MUTED, align: :center) if d[:place].present?
    y += story? ? 110 : 66
    big = story? ? 380 : 260
    text("#{d[:inches]}\"", y, size: big, weight: "ExtraBold", color: CYAN, align: :center)
    y += (big * (story? ? 0.98 : 1.04)).round
    text("of snow in the next 7 days", y, size: story? ? 46 : 38, weight: "Bold", color: WHITE, align: :center)
    y += story? ? 150 : 90
    pill(self.class.vibe(d[:inches]), y, size: story? ? 64 : 50)
    if story?
      text(snow ? "Who's in?" : "Still a great week to ski.", y + 190, size: 56, weight: "ExtraBold", color: AMBER, align: :center)
    end
    footer(d[:path])
  end

  def draw_crew
    d = @data
    y = story? ? 260 : 80
    logo(y, size: story? ? 60 : 48)
    y += story? ? 170 : 118
    text("#{d[:crew].to_s.upcase} CREW", y, size: story? ? 40 : 34, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    y += story? ? 80 : 60
    text(d[:home] ? "Our mountain\nthis week" : "Our powder pick\nthis week", y, size: story? ? 92 : 72, weight: "ExtraBold", color: WHITE, align: :center)
    y += story? ? 260 : 190
    if d[:name]
      name_size = shrink_to_fit(d[:name], story? ? 84 : 66, @w - 2 * PAD)
      text(fit(d[:name], name_size, "ExtraBold", @w - 2 * PAD), y, size: name_size, weight: "ExtraBold", color: CYAN, align: :center)
      y += name_size + (story? ? 30 : 18)
      big = story? ? 300 : 190
      text("#{d[:inches]}\"", y, size: big, weight: "ExtraBold", color: WHITE, align: :center)
      y += (big * 1.08).round
      text("next 7 days", y, size: story? ? 44 : 36, weight: "Bold", color: MUTED, align: :center)
      y += story? ? 130 : 80
      pill(d[:inches] >= 6 ? "Who's in?" : self.class.vibe(d[:inches]), y, size: story? ? 60 : 46)
    else
      text("Add your pass and we'll\nfind where we can all ski.", y + 60, size: story? ? 60 : 48, weight: "SemiBold", color: WHITE, align: :center)
    end
    crew_line = d[:members].to_i > 1 ? "#{d[:members]} of us so far. Join the crew on snowway.app" : "Join the crew on snowway.app"
    footer(crew_line)
  end

  # A rounded amber pill with dark text, centered.
  def pill(str, y, size:)
    t = render(ERB::Util.h(str), size, "ExtraBold")
    pad_x, pad_y = (size * 0.7).round, (size * 0.38).round
    w, h = t.width + 2 * pad_x, t.height + 2 * pad_y
    x = (@w - w) / 2
    r = h / 2
    @img = @img.draw_rect(AMBER, x + r, y, w - 2 * r, h, fill: true)
    @img = @img.draw_circle(AMBER, x + r, y + r, r, fill: true)
    @img = @img.draw_circle(AMBER, x + w - r, y + r, r, fill: true)
    paste(t, x + pad_x, y + pad_y, BOTTOM)
  end

  # A few big six-armed snowflakes in the corners, drawn as lines so no emoji font is needed.
  def flakes
    spots = story? ? [ [ 120, 150, 70 ], [ 960, 330, 50 ], [ 140, 1500, 56 ], [ 950, 1700, 80 ], [ 70, 900, 34 ] ] :
                     [ [ 110, 120, 56 ], [ 970, 150, 40 ], [ 120, 930, 46 ], [ 960, 900, 64 ] ]
    spots.each { |x, y, r| flake(x, y, r) }
  end

  def flake(cx, cy, r)
    color = ICE.each_with_index.map { |c, i| (c * 0.35 + BOTTOM[i] * 0.65).round }
    6.times do |i|
      a = Math::PI / 3 * i
      ex, ey = (cx + r * Math.cos(a)).round, (cy + r * Math.sin(a)).round
      thick(cx, cy, ex, ey, color)
      # two small branches on each arm
      bx, by = cx + r * 0.6 * Math.cos(a), cy + r * 0.6 * Math.sin(a)
      [ -0.6, 0.6 ].each do |turn|
        thick(bx.round, by.round, (bx + r * 0.3 * Math.cos(a + turn)).round, (by + r * 0.3 * Math.sin(a + turn)).round, color)
      end
    end
  end

  def thick(x1, y1, x2, y2, color)
    [ [ 0, 0 ], [ 1, 0 ], [ 0, 1 ], [ 1, 1 ] ].each { |dx, dy| @img = @img.draw_line(color, x1 + dx, y1 + dy, x2 + dx, y2 + dy) }
  end
end
