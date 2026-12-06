require "vips"

# 1200x630 link preview for a resort (iMessage, Slack, X): a storm poster. Falling snow and mountains whose caps get
# deeper with the forecast, the 7-day total as one big number in whole inches (the same number the app and its share
# text use), the biggest day, and a line with some fun in it. Dark like the website, so it reads on a phone.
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
    mood = AppLook.mood(week: total, three: days.first(3).sum, today: days.first.to_f)
    c = AppLook::Canvas.new(WIDTH, HEIGHT, mood: mood, flakes: flakes(total))
    c.glow(930, 40, 520, AppLook::ICE, strength: total.positive? ? 0.12 : 0.08)
    c.glow(230, 260, 420, AppLook::SNOW, strength: total.positive? ? 0.3 : 0.12) # the number glows

    # Mountains: the snow on top grows with the storm.
    cap = (total * 1.3).clamp(total.positive? ? 8 : 0, 60)
    c.mountains([ [ 0.0, 120 ], [ 0.1, 175 ], [ 0.2, 130 ], [ 0.33, 215 ], [ 0.45, 150 ], [ 0.58, 255 ], [ 0.68, 190 ],
                  [ 0.8, 300 ], [ 0.92, 210 ], [ 1.0, 240 ] ], color: BACK_RANGE, snow: cap * 0.8, seed: 3, snow_color: [ 200, 240, 252 ])
    c.mountains([ [ 0.0, 70 ], [ 0.14, 120 ], [ 0.27, 80 ], [ 0.42, 135 ], [ 0.55, 95 ], [ 0.72, 175 ], [ 0.86, 120 ],
                  [ 1.0, 150 ] ], color: FRONT_RANGE, snow: cap, seed: 11, snow_color: [ 228, 249, 255 ])
    c.big_flakes(total >= 12 ? 26 : total >= 3 ? 12 : 0)

    # The words.
    c.text(total >= 6 ? "SNOW ALERT" : "THIS WEEK", 64, 52, size: 24, weight: "ExtraBold", color: AppLook::SNOW)
    c.text(@resort.name, 64, 86, size: name_size, weight: "ExtraBold", width: 700)
    num_w, = c.text("#{total}\"", 56, 150, size: 210, weight: "ExtraBold", gradient: [ AppLook::ICE, AppLook::SNOW, [ 6, 182, 212 ] ])
    c.text("of snow in", 56 + num_w + 22, 262, size: 34, weight: "Bold", color: AppLook::LABEL)
    c.text("the next 7 days", 56 + num_w + 22, 304, size: 34, weight: "Bold")
    c.pill(ShareCard.vibe(total), 64, 388, size: 30, fill: AMBER)

    # Top right: the brand, the rank, the biggest day.
    c.wordmark(1136 - c.text_width("SNOWWAY", 32, "ExtraBold"), 52, size: 32)
    y = 104
    if total.positive?
      c.pill("##{@summary.rank} of #{@summary.ranked_count} resorts", 1136, y, size: 22, align: :right, fill: AppLook::SNOW)
      peak = days.each_with_index.max_by(&:first)
      if peak && peak[0] >= 1
        c.text("Biggest day: #{day_name(peak[1])}, #{peak[0].round}\"", 1136, y + 66, size: 26, weight: "Bold", align: :right)
      end
    end

    c.text("snowway.app", 1136, 580, size: 24, weight: "Bold", color: AppLook::LABEL, align: :right)
    c.to_png
  end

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

  def name_size = @resort.name.length > 20 ? 50 : 60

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
