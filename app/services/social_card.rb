require "vips"

# Instagram-sized graphics in the SnowWay look (dark slate, falling snow, cyan + amber).
#   SocialCard.new(:report, format: :post).to_png   # this week's snowiest resorts, live data
#   SocialCard.new(:brand, format: :story).to_png
# Formats: post 1080x1350 (Instagram portrait), square 1080x1080, story 1080x1920.
class SocialCard
  FORMATS = { post: [ 1080, 1350 ], square: [ 1080, 1080 ], story: [ 1080, 1920 ] }.freeze
  KINDS = %i[report brand calendar tip storm regions pass].freeze
  PASSES = { "ikon" => "Ikon", "epic" => "Epic", "indy" => "Indy", "mountain_collective" => "Mountain Collective" }.freeze
  TIP_LABELS = { "family" => "FAMILY TIP", "gear" => "GEAR TIP", "trip" => "TRIP TIP", "beginner" => "FIRST-TIMER TIP", "powder" => "POWDER TIP" }.freeze
  FONT = OgImage::FONT_FAMILY
  TOP = [ 30, 41, 59 ].freeze       # slate-800
  BOTTOM = [ 15, 23, 42 ].freeze    # slate-900
  CYAN = OgImage::CYAN
  AMBER = [ 251, 191, 36 ].freeze   # amber-400
  WHITE = OgImage::WHITE
  MUTED = OgImage::MUTED
  PAD = 90

  def self.tips
    @tips ||= YAML.load_file(Rails.root.join("db/social_tips.yml"))
  end

  # Storm call: the biggest forecast totals over the next 3 days (today and the next two), North America.
  def self.storm_data(as_of = Date.current)
    totals = Resort.projected_totals(as_of, days: 3)
    top = Resort.north_america.to_a.select { |r| totals.fetch(r.id, 0.0) > 0 }.sort_by { |r| [ -totals[r.id], r.name ] }.first(5)
    { "window" => [ as_of.iso8601, (as_of + 2).iso8601 ],
      "top" => top.map { |r| { "slug" => r.slug, "name" => r.name, "region" => r.state_province, "inches" => totals[r.id] } } }
  end

  # Weekend best bet in each big ski region, from the same numbers as the regional weekend pages.
  def self.regions_data(today = Date.current)
    picks = WeekendForecast::REGIONS.keys.map { |key| WeekendForecast.new(today, region: key) }
    first = picks.first
    { "window" => [ first.days.first.iso8601, first.days.last.iso8601 ],
      "top" => picks.map do |w|
        r = w.ranked.first
        { "slug" => r&.slug, "name" => r&.name, "region" => w.place_adj, "inches" => r ? w.total(r) : 0.0, "path" => w.path }
      end }
  end

  # Pass card: the best 3 North American resorts on one pass by 7-day forecast snow, the same numbers as /<pass>-pass-resorts.
  def self.pass_data(pass, as_of = Date.current)
    pass = PASSES.key?(pass.to_s) ? pass.to_s : "ikon"
    totals = Resort.projected_totals(as_of)
    top = Resort.north_america.to_a.select { |r| r.on_pass?(pass) && totals.fetch(r.id, 0.0) > 0 }.sort_by { |r| [ -totals[r.id], r.name ] }.first(3)
    { "pass" => pass, "window" => [ as_of.iso8601, (as_of + 6).iso8601 ],
      "top" => top.map { |r| { "slug" => r.slug, "name" => r.name, "region" => r.state_province, "inches" => totals[r.id] } } }
  end

  def initialize(kind, format: :post, data: nil, tip: nil, pass: nil)
    @kind = KINDS.include?(kind.to_sym) ? kind.to_sym : :brand
    @tip = tip.is_a?(Hash) ? tip : self.class.tips.find { |t| t["slug"] == tip } || self.class.tips.first
    @w, @h = FORMATS.fetch(format.to_sym, FORMATS[:post])
    @data = data
    @pass = pass
  end

  def to_png
    @img = background
    send("draw_#{@kind}")
    @img.write_to_buffer(".png", compression: 9)
  end

  private

  def draw_brand
    mid = @h / 2
    text("CHASE THE POWDER", mid - 190, size: 44, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    logo(mid - 90, size: 150)
    text("Find the most snow.\nBook the trip. Send it.", mid + 110, size: 52, weight: "Medium", color: MUTED, align: :center)
    footer("7-day snow forecasts for 200+ ski resorts")
  end

  def draw_calendar
    mid = @h / 2
    text("FREE DOWNLOAD", mid - 330, size: 40, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    text("The Powder\nCalendar", mid - 250, size: 120, weight: "ExtraBold", color: WHITE, align: :center)
    text("The best month for powder\nat every major ski resort,\non one page.", mid + 40, size: 50, weight: "Medium", color: MUTED, align: :center)
    text("snowway.app/powder-calendar", mid + 300, size: 44, weight: "Bold", color: CYAN, align: :center)
    logo(@h - PAD - 70, size: 56)
  end

  def draw_tip
    t = @tip
    story = @h > 1400
    y = story ? 380 : 130
    logo(y, size: 54)
    text(TIP_LABELS.fetch(t["category"], "SNOW TIP"), y + 120, size: 38, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    head = render(ERB::Util.h(t["headline"]), 84, "ExtraBold", width: @w - 2 * PAD, align: :center)
    paste(head, (@w - head.width) / 2, y + 185, WHITE)
    top = y + 185 + head.height + 40
    lines = t["bullets"].first(3).map { |b| render(ERB::Util.h(b), 54, "SemiBold", width: @w - 2 * PAD - 80) }
    gap = 60
    block = lines.sum(&:height) + gap * (lines.size - 1)
    y = top + ((@h - PAD - 80 - top - block) / 2).clamp(0, 110)
    lines.each do |line|
      @img = @img.draw_circle(CYAN, PAD + 24, y + 36, 14, fill: true)
      paste(line, PAD + 70, y, WHITE)
      y += line.height + gap
    end
    footer("Full guide: snowway.app/guides/#{t["guide"]}")
  end

  def draw_report
    data = @data || PowderReport.build_data
    from, to = data["window"].map { |d| Date.parse(d) }
    rows = data["top"].first(5)
    top_y = @h > 1400 ? 360 : 110

    logo(top_y, size: 54)
    text("WHERE IT'S DUMPING", top_y + 110, size: 38, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    text("Snowiest resorts\nthis week", top_y + 170, size: 92, weight: "ExtraBold", color: WHITE, align: :center)
    text("#{span(from, to)} · 7-day forecast", top_y + 400, size: 38, weight: "SemiBold", color: MUTED, align: :center)

    ranked_rows(rows, top_y + 480, quiet: "A quiet week.\nNo big storms in the forecast yet.")
    footer("Full list: snowway.app/powder-report")
  end

  # Storm call card: post it on storm days. Top 5 three-day totals with the dates.
  def draw_storm
    data = @data || self.class.storm_data
    from, to = data["window"].map { |d| Date.parse(d) }
    top_y = @h > 1400 ? 360 : 110
    logo(top_y, size: 54)
    text("STORM CALL", top_y + 110, size: 38, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    text("Biggest snow totals\nin the next 3 days", top_y + 170, size: 84, weight: "ExtraBold", color: WHITE, align: :center)
    text("#{span(from, to)} · 3-day forecast", top_y + 400, size: 38, weight: "SemiBold", color: MUTED, align: :center)
    ranked_rows(data["top"].first(5), top_y + 480, quiet: "No big storms in the\nnext 3 days. We'll call the next one.")
    footer("Live list: snowway.app/where-is-it-snowing")
  end

  # Weekend card: the best bet in each region (Colorado, Utah, Tahoe, New England, Pacific Northwest).
  def draw_regions
    data = @data || self.class.regions_data
    from, to = data["window"].map { |d| Date.parse(d) }
    top_y = @h > 1400 ? 360 : 110
    logo(top_y, size: 54)
    text("WEEKEND POWDER", top_y + 110, size: 38, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    text("Best bet this weekend,\nregion by region", top_y + 170, size: 84, weight: "ExtraBold", color: WHITE, align: :center)
    text("#{span(from, to)} · Fri to Sun forecast", top_y + 400, size: 38, weight: "SemiBold", color: MUTED, align: :center)
    rows = data["top"].map { |r| r.merge("name" => r["region"], "region" => r["inches"].to_f > 0 ? r["name"] : "Dry weekend so far") }
    ranked_rows(rows, top_y + 480, numbered: false, quiet: "A dry weekend everywhere.\nWe'll call the next storm.")
    footer("Every resort: snowway.app/ski-forecast-this-weekend")
  end

  # Pass card: "Your Ikon Pass this week", top 3 resorts on that pass.
  def draw_pass
    data = @data || self.class.pass_data(@pass)
    name = PASSES.fetch(data["pass"])
    from, to = data["window"].map { |d| Date.parse(d) }
    top_y = @h > 1400 ? 360 : 110
    logo(top_y, size: 54)
    long = name.size > 6
    text(long ? name.upcase : "#{name.upcase} PASS", top_y + 110, size: 38, weight: "ExtraBold", color: AMBER, align: :center, spacing: 6)
    text(long ? "#{name}\nthis week" : "Your #{name} Pass\nthis week", top_y + 170, size: long ? 84 : 92, weight: "ExtraBold", color: WHITE, align: :center)
    text("#{span(from, to)} · best 3 by 7-day snow", top_y + 400, size: 38, weight: "SemiBold", color: MUTED, align: :center)
    ranked_rows(data["top"], top_y + 480, quiet: "No #{name} resorts have snow\nin the forecast yet.")
    footer("Every resort: snowway.app/#{data["pass"].tr("_", "-")}#{data["pass"] == "mountain_collective" ? "" : "-pass"}-resorts")
  end

  def span(from, to) = "#{from.strftime("%b %-d")}–#{to.strftime(from.month == to.month ? "%-d" : "%b %-d")}"

  # Rows of name, region and inches with a bar scaled to the biggest total.
  def ranked_rows(rows, y, quiet:, numbered: true)
    max = rows.map { |r| r["inches"].to_f }.max.to_f
    row_h = 122
    return text(quiet, y + 100, size: 52, weight: "SemiBold", color: WHITE, align: :center) if max <= 0
    left = numbered ? PAD + 100 : PAD + 36
    rows.each_with_index do |r, i|
      snow = r["inches"].to_f.round.positive?
      bar_w = ((@w - 2 * PAD) * (r["inches"].to_f / max)).round.clamp(8, @w - 2 * PAD)
      @img = @img.draw_rect(CYAN.each_with_index.map { |c, j| (c * 0.18 + BOTTOM[j] * 0.82).round }, PAD, y, bar_w, row_h - 18, fill: true) if snow
      text("#{i + 1}", y + 26, size: 50, weight: "ExtraBold", color: CYAN, x: PAD + 28) if numbered
      text(fit(r["name"], 44, "Bold", @w - PAD - left - 230), y + 12, size: 44, weight: "Bold", color: WHITE, x: left)
      text(fit(r["region"].to_s, 30, "Medium", @w - PAD - left - 230), y + 62, size: 30, weight: "Medium", color: MUTED, x: left)
      text(snow ? "#{r["inches"].to_f.round}\"" : "–", y + 22, size: 64, weight: "ExtraBold", color: snow ? CYAN : MUTED, x: @w - PAD - 28, align: :right)
      y += row_h
    end
  end

  # Shorten a single line with an ellipsis until it fits max_width.
  def fit(str, size, weight, max_width)
    return str if render(ERB::Util.h(str), size, weight).width <= max_width
    cut = str.dup
    cut = cut[0..-2].rstrip while cut.length > 4 && render(ERB::Util.h("#{cut}…"), size, weight).width > max_width
    "#{cut}…"
  end

  def background
    img = Vips::Image.black(@w, @h, bands: 3).copy(interpretation: :srgb)
    # vertical gradient TOP -> BOTTOM
    t = Vips::Image.xyz(@w, @h).extract_band(1).cast(:float) / (@h - 1)
    bands = 3.times.map { |i| t * (BOTTOM[i] - TOP[i]) + TOP[i] }
    img = bands[0].bandjoin(bands[1..]).cast(:uchar).copy(interpretation: :srgb)
    rng = Random.new(42)
    (@w * @h / 9000).times do
      x, y = rng.rand(@w), rng.rand(@h)
      shade = 90 + rng.rand(70)
      img = img.draw_circle([ shade, shade + 10, shade + 25 ], x, y, rng.rand(1..3), fill: true)
    end
    img
  end

  def logo(y, size:)
    snow = render("SNOW", size, "ExtraBold")
    way = render("WAY", size, "ExtraBold")
    x = (@w - snow.width - way.width) / 2
    paste(snow, x, y, WHITE)
    paste(way, x + snow.width, y, CYAN)
  end

  def footer(str)
    text(str, @h - PAD - 10, size: 34, weight: "SemiBold", color: MUTED, align: :center)
  end

  def text(str, y, size:, weight:, color:, align: :left, x: nil, width: nil, spacing: nil)
    markup = spacing ? %(<span letter_spacing="#{spacing * 1024}">#{ERB::Util.h(str)}</span>) : ERB::Util.h(str)
    t = render(markup, size, weight, width: width, align: align)
    x = case align
    when :center then (@w - t.width) / 2
    when :right then (x || @w - PAD) - t.width
    else x || PAD
    end
    paste(t, x, y, color)
  end

  def render(str, size, weight, width: nil, align: :left)
    opts = { font: "#{FONT} #{weight} #{size}", rgba: true, dpi: 72, align: (align == :center ? :centre : :low) }
    opts[:width] = width if width
    file = Rails.root.join("vendor/fonts/PlusJakartaSans-#{weight}.ttf")
    opts[:fontfile] = file.to_s if file.exist? # macOS Pango ignores fontconfig dirs; load the bundled font directly
    Vips::Image.text(str, **opts)
  end

  def paste(t, x, y, color)
    alpha = t.extract_band(3)
    colored = t.extract_band(0, n: 3).new_from_image(color).copy(interpretation: :srgb).bandjoin(alpha)
    @img = @img.composite2(colored, :over, x: x, y: y).flatten
  end
end
