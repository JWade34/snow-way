require "vips"

# 1200x630 link preview for a resort (iMessage, Slack, X) and the picture on powder alerts. Data first, like the app:
# the 7-day total as one big number in whole inches (the same number the app and its share text use), the biggest day,
# the rank, and the week as bars with inches. The fun poster look is for the pictures people send on purpose (ShareCard).
class OgImage
  WIDTH = 1200
  HEIGHT = 630
  # Shared with SocialCard and ShareCard.
  FONT_FAMILY = AppLook::FONT_FAMILY
  BG = AppLook::INK
  CYAN = AppLook::SNOW
  WHITE = AppLook::WHITE
  MUTED = [ 148, 163, 184 ].freeze # slate-400
  AMBER = [ 251, 191, 36 ].freeze
  BACK_RANGE = [ 36, 50, 74 ].freeze
  FRONT_RANGE = [ 20, 30, 50 ].freeze

  def initialize(summary)
    @summary = summary
    @resort = summary.resort
  end

  def to_png
    days = week
    total = @summary.total.round
    peak = days.each_with_index.max_by(&:first)
    c = AppLook::Canvas.new(WIDTH, HEIGHT, mood: :snowing, flakes: 0)
    c.glow(260, 330, 460, AppLook::SNOW, strength: total.positive? ? 0.16 : 0.06)

    # Left: where, and the one number that matters.
    c.wordmark(72, 64, size: 28)
    c.text(@resort.name, 72, 142, size: name_size(c), weight: "ExtraBold") # one line: long names get smaller
    c.text(@resort.location, 72, 214, size: 28, weight: "SemiBold", color: AppLook::LABEL)
    c.text("#{total}\"", 62, 270, size: 200, weight: "ExtraBold", gradient: NUMBER)
    c.text("of snow in the next 7 days", 72, 492, size: 30, weight: "Bold")
    if peak && peak[0] >= 1
      c.text("Biggest day: #{day_name(peak[1])}, #{peak[0].round}\"", 72, 540, size: 26, weight: "Bold", color: AppLook::ICE)
    else
      c.text("Bluebird week ahead", 72, 540, size: 26, weight: "Bold", color: AppLook::ICE)
    end

    # Right: the rank, then the week as bars with the inches on top and the day under.
    c.text("##{@summary.rank} of #{@summary.ranked_count} resorts this week", 1128, 66, size: 24, weight: "Bold", color: AppLook::LABEL, align: :right) if total.positive?
    bars(c, days, peak && peak[0] >= 1 ? peak[1] : nil)
    c.text("snowway.app", 1128, 566, size: 24, weight: "Bold", color: AppLook::LABEL, align: :right)
    c.to_png
  end

  NUMBER = [ AppLook::ICE, AppLook::SNOW, [ 6, 182, 212 ] ].freeze

  private

  # The old drawing helpers, still used by OgCard (page previews): plain text on a flat image.
  def text_image(str, size, weight, width: nil)
    opts = { font: "#{FONT_FAMILY} #{weight} #{size}", rgba: true, dpi: 72 }
    opts[:width] = width if width
    Vips::Image.text(str, **opts)
  end

  def text_width(str, size, weight) = text_image(str, size, weight).width

  def draw(image, str, x, y, size:, weight:, color:, width: nil, align: :left)
    text = text_image(str, size, weight, width: width)
    alpha = text.extract_band(3)
    colored = text.extract_band(0, n: 3).new_from_image(color).copy(interpretation: :srgb).bandjoin(alpha)
    x -= text.width if align == :right
    image.composite2(colored, :over, x: x, y: y).flatten
  end

  def name_size(c)
    size = 58
    size -= 2 while size > 34 && c.text_width(@resort.name, size, "ExtraBold") > 500
    size
  end

  def bars(c, days, peak)
    x0, y0, w, h = 600, 150, 528, 320
    gap = 18
    bw = (w - gap * (days.size - 1)) / days.size
    top = [ days.max.to_f, 8.0 ].max # a little snow stays a little bar
    days.each_with_index do |v, i|
      bx = x0 + i * (bw + gap)
      snow = v >= 0.5
      bh = snow ? [ (v / top * (h - 60)).round, 10 ].max : 6
      by = y0 + h - bh
      fill = snow ? AppLook::SNOW : AppLook::WHITE
      c.send(:paste, c.send(:rounded, bw, bh, [ bw / 2, 14 ].min, fill, snow ? (i == peak ? 1.0 : 0.7) : 0.12), bx, by)
      c.text("#{v.round}\"", bx + bw / 2, by - 40, size: 24, weight: "ExtraBold", color: i == peak ? AppLook::WHITE : AppLook::LABEL, align: :center) if v >= 1
      c.text(i.zero? ? "Today" : (Date.current + i).strftime("%a"), bx + bw / 2, y0 + h + 14, size: 22, weight: "Bold", color: AppLook::LABEL, align: :center)
    end
  end

  def flakes(total)
    case total
    when 24.. then 140
    when 12...24 then 95
    when 6...12 then 60
    when 1...6 then 30
    else 0
    end
  end

  # Inches for each of the next 7 days (mid-mountain), the same days as the 7-day total.
  def week
    @window = Resort.forecast_window(days: 7).to_a
    by_day = @resort.snow_forecasts.where(forecast_date: @window).pluck(:forecast_date, :snowfall_inches).to_h
    @window.map { |d| by_day[d].to_f }
  end

  def day_name(i)
    d = @window[i]
    d == Date.current ? "today" : d == Date.current + 1 ? "tomorrow" : d.strftime("%A")
  end
end
