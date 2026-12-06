require "vips"

# 1200x630 link preview for a resort (iMessage, Slack, X), in the app's look: the sky matches the snow, the 7-day total
# as a big number in whole inches (the same number the app and the share text use), the week as bars in a glass card,
# and the rank as a white pill.
class OgImage
  WIDTH = 1200
  HEIGHT = 630

  def initialize(summary)
    @summary = summary
    @resort = summary.resort
  end

  def to_png
    days = week
    total = @summary.total.round
    c = AppLook::Canvas.new(WIDTH, HEIGHT, mood: AppLook.mood(week: total, three: days.first(3).sum, today: days.first.to_f))

    c.wordmark(64, 54, size: 34)
    c.pill("##{@summary.rank} of #{@summary.ranked_count} resorts", 704, 48, size: 24, align: :right) if total.positive?

    # Left: where, then the number.
    _, name_h = c.text(@resort.name, 64, 132, size: name_size, weight: "ExtraBold", width: 600)
    c.text(@resort.location, 64, 132 + name_h + 10, size: 30, weight: "SemiBold", color: AppLook::LABEL)
    c.text("#{total}\"", 58, 300, size: 176, weight: "ExtraBold", gradient: true)
    c.text("of snow in the next 7 days", 66, 518, size: 32, weight: "Bold")

    # Right: the week, day by day.
    c.glass(752, 48, 384, 470, radius: 36)
    c.text("NEXT 7 DAYS", 784, 82, size: 22, weight: "ExtraBold", color: AppLook::LABEL)
    c.bars(days, day_letters, 784, 132, 320, 300, label_size: 22)
    summit = @summary.summit_total.round
    note = summit > total ? "#{summit}\" at the summit" : "mid-mountain"
    c.text(note, 784, 462, size: 24, weight: "Bold", color: summit > total ? AppLook::ICE : AppLook::LABEL)

    c.text("snowway.app", 1136, 552, size: 26, weight: "Bold", color: AppLook::LABEL, align: :right)
    c.to_png
  end

  private

  def name_size = @resort.name.length > 18 ? 54 : 66

  # Inches for each of the next 7 days (mid-mountain), the same days as the 7-day total.
  def week
    window = Resort.forecast_window(days: 7).to_a
    by_day = @resort.snow_forecasts.where(forecast_date: window).pluck(:forecast_date, :snowfall_inches).to_h
    window.map { |d| by_day[d].to_f }
  end

  def day_letters = Resort.forecast_window(days: 7).map { |d| d == Date.current ? "Now" : d.strftime("%a")[0] }
end
