# Fun images to send friends, in the same look as the resort link preview (OgImage): falling snow, mountains whose
# caps get deeper with the storm, a glowing cyan number, and an amber line with some fun in it.
#   ShareCard.storm(resort, format: :story).to_png   # "Vail 14" next 7 days. Powder day incoming."
#   ShareCard.crew(crew, lead, format: :square).to_png  # "Saturday Shredders powder pick: Vail 14""
# Formats: story 1080x1920 (texts, Instagram stories), square 1080x1080 (group chats, feeds, the crew link preview).
class ShareCard
  FORMATS = { story: [ 1080, 1920 ], square: [ 1080, 1080 ] }.freeze
  AMBER = [ 251, 191, 36 ].freeze
  NUMBER = [ AppLook::ICE, AppLook::SNOW, [ 6, 182, 212 ] ].freeze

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
                         inches:, days: week(resort), path: "snowway.app/resorts/#{resort.slug}" })
  end

  # lead is the crew's top resort from Crew#ranking: [resort, 7-day inches, 3-day inches].
  def self.crew(crew, lead, format: :square)
    new(format:, data: { kind: :crew, crew: crew.name, members: crew.members.count, name: lead&.first&.name, home: crew.home_resort_id.present?,
                         place: lead && [ lead[0].state_province, lead[0].country ].compact_blank.uniq.join(", "), inches: lead ? lead[1].to_i : 0,
                         days: lead ? week(lead[0]) : [] })
  end

  # The trip link preview: who's going, where, when, and the snow for those dates (or the month's powder odds).
  def self.trip(trip, format: :square)
    odds = trip.powder_odds unless trip.forecast?
    host = trip.created_by&.name.presence
    named = trip.going.filter_map { |m| m.name.presence }
    new(format:, data: { kind: :trip, name: trip.resort.name, dates: trip.dates_label, countdown: trip.countdown_label,
                         forecast: trip.forecast?, inches: trip.forecast? ? trip.forecast_inches.to_i : 0,
                         odds: odds&.first, month: Date::MONTHNAMES[trip.starts_on.month],
                         who: named.size >= 2 ? "#{named.first(3).to_sentence} are in" : host ? "#{host} is in" : nil })
  end

  # Inches for each of the next 7 days (mid-mountain).
  def self.week(resort)
    window = Resort.forecast_window(days: 7).to_a
    by_day = resort.snow_forecasts.where(forecast_date: window).pluck(:forecast_date, :snowfall_inches).to_h
    window.map { |d| by_day[d].to_f }
  end

  def initialize(format: :story, data: {})
    @w, @h = FORMATS.fetch(format.to_sym, FORMATS[:story])
    @data = data
  end

  def to_png
    d = @data
    inches = d[:inches].to_i
    days = Array(d[:days])
    @c = AppLook::Canvas.new(@w, @h, mood: AppLook.mood(week: inches, three: days.first(3).sum, today: days.first.to_f), flakes: flakes(inches), flake_size: story? ? 1.6..3.4 : 1.2..2.6)
    @c.glow(@w / 2, story? ? 820 : 520, story? ? 560 : 420, AppLook::SNOW, strength: inches.positive? ? 0.28 : 0.1)
    mountains(inches)
    case d[:kind] when :crew then draw_crew when :trip then draw_trip else draw_storm end
    @c.to_png
  end

  private

  def story? = @h > 1400
  def cx = @w / 2

  def flakes(inches)
    base = inches >= 24 ? 150 : inches >= 12 ? 100 : inches >= 6 ? 65 : inches >= 1 ? 35 : 0
    story? ? (base * 1.6).round : base
  end

  def mountains(inches)
    s = story? ? 1.5 : 1.0
    cap = (inches * 1.3 * s).clamp(inches.positive? ? 10 : 0, 80 * s)
    back = [ [ 0.0, 140 ], [ 0.12, 210 ], [ 0.26, 150 ], [ 0.42, 260 ], [ 0.56, 180 ], [ 0.72, 300 ], [ 0.86, 210 ], [ 1.0, 250 ] ]
    front = [ [ 0.0, 90 ], [ 0.18, 150 ], [ 0.34, 100 ], [ 0.5, 170 ], [ 0.66, 110 ], [ 0.82, 190 ], [ 1.0, 120 ] ]
    @c.mountains(back.map { |x, h| [ x, h * s ] }, color: OgImage::BACK_RANGE, snow: cap * 0.8, seed: 3, snow_color: [ 200, 240, 252 ])
    @c.mountains(front.map { |x, h| [ x, h * s ] }, color: OgImage::FRONT_RANGE, snow: cap, seed: 11, snow_color: [ 228, 249, 255 ])
  end

  # Long names get a smaller font instead of running off the card.
  def fit_size(str, size, max)
    min = (size * 0.55).round
    size -= 4 while size > min && @c.text_width(str.to_s, size, "ExtraBold") > max
    size
  end

  def big_number(inches, y, size)
    _, h = @c.text("#{inches}\"", cx, y, size: size, weight: "ExtraBold", gradient: NUMBER, align: :center)
    h
  end

  # Spacing: story value, square value.
  def gap(story, square) = story? ? story : square

  def draw_storm
    d = @data
    inches = d[:inches].to_i
    y = gap(200, 64)
    @c.wordmark(cx, y, size: gap(56, 42), align: :center)
    y += gap(210, 112)
    _, h = @c.text(inches >= 6 ? "SNOW ALERT" : "THIS WEEK", cx, y, size: gap(40, 30), weight: "ExtraBold", color: AppLook::SNOW, align: :center)
    y += h + gap(30, 18)
    size = fit_size(d[:name], gap(104, 76), @w - 140)
    _, h = @c.text(d[:name].to_s, cx, y, size: size, weight: "ExtraBold", align: :center)
    y += h + gap(26, 16)
    if d[:place].present?
      _, h = @c.text(d[:place].to_s, cx, y, size: gap(40, 30), weight: "SemiBold", color: AppLook::LABEL, align: :center)
      y += h
    end
    y += gap(80, 40)
    y += big_number(inches, y, gap(360, 230)) + gap(44, 26)
    _, h = @c.text("of snow in the next 7 days", cx, y, size: gap(46, 34), weight: "Bold", align: :center)
    y += h + gap(36, 22)
    if (peak = biggest_day)
      _, h = @c.text(peak, cx, y, size: gap(40, 28), weight: "Bold", color: AppLook::ICE, align: :center)
      y += h + gap(70, 38)
    else
      y += gap(40, 20)
    end
    @c.pill(ShareCard.vibe(inches), cx, y, size: gap(56, 38), align: :center, fill: AMBER)
    footer(d[:path])
  end

  def draw_crew
    d = @data
    inches = d[:inches].to_i
    y = gap(200, 64)
    @c.wordmark(cx, y, size: gap(56, 42), align: :center)
    y += gap(210, 110)
    crew = "#{d[:crew].to_s.upcase} CREW"
    _, h = @c.text(crew, cx, y, size: fit_size(crew, gap(40, 30), @w - 160), weight: "ExtraBold", color: AppLook::SNOW, align: :center)
    y += h + gap(30, 18)
    _, h = @c.text(d[:home] ? "Our mountain this week" : "Our powder pick this week", cx, y, size: gap(64, 46), weight: "ExtraBold", align: :center)
    y += h + gap(70, 34)
    if d[:name]
      size = fit_size(d[:name], gap(84, 58), @w - 140)
      _, h = @c.text(d[:name].to_s, cx, y, size: size, weight: "ExtraBold", color: AppLook::ICE, align: :center)
      y += h + gap(50, 26)
      y += big_number(inches, y, gap(320, 200)) + gap(40, 22)
      _, h = @c.text("next 7 days", cx, y, size: gap(44, 32), weight: "Bold", color: AppLook::LABEL, align: :center)
      y += h + gap(70, 36)
      @c.pill(inches >= 6 ? "Who's in?" : ShareCard.vibe(inches), cx, y, size: gap(56, 38), align: :center, fill: AMBER)
    else
      @c.text("Add your pass and we'll find where we can all ski.", cx, y + 40, size: gap(56, 42), weight: "SemiBold", align: :center, width: @w - 200)
    end
    footer(d[:members].to_i > 1 ? "#{d[:members]} of us so far. Join the crew on snowway.app" : "Join the crew on snowway.app")
  end

  def draw_trip
    d = @data
    y = gap(200, 64)
    @c.wordmark(cx, y, size: gap(56, 42), align: :center)
    y += gap(220, 150)
    head = (d[:who] || "Ski trip").upcase
    _, h = @c.text(head, cx, y, size: fit_size(head, gap(40, 32), @w - 160), weight: "ExtraBold", color: AppLook::SNOW, align: :center)
    y += h + gap(36, 26)
    _, h = @c.text(d[:name].to_s, cx, y, size: fit_size(d[:name], gap(104, 80), @w - 140), weight: "ExtraBold", align: :center)
    y += h + gap(30, 22)
    _, h = @c.text("#{d[:dates]} · #{d[:countdown]}", cx, y, size: gap(42, 32), weight: "SemiBold", color: AppLook::LABEL, align: :center)
    y += h + gap(90, 60)
    if d[:forecast] && d[:inches].to_i.positive?
      y += big_number(d[:inches], y, gap(320, 200)) + gap(50, 30)
      _, h = @c.text("of snow forecast for the trip", cx, y, size: gap(44, 32), weight: "Bold", align: :center)
    elsif d[:odds]
      _, h = @c.text("#{d[:odds]}%", cx, y, size: gap(320, 200), weight: "ExtraBold", gradient: NUMBER, align: :center)
      y += h + gap(50, 30)
      _, h = @c.text("of #{d[:month]} days get fresh snow", cx, y, size: gap(44, 32), weight: "Bold", align: :center)
    else
      _, h = @c.text("Live forecast once it's close", cx, y + gap(60, 40), size: gap(56, 40), weight: "Bold", align: :center)
      h += gap(60, 40)
    end
    y += h + gap(90, 60)
    @c.pill("You in?", cx, y, size: gap(64, 44), align: :center, fill: AMBER)
    footer("Say I'm in with one tap. No app needed.")
  end

  def biggest_day
    days = Array(@data[:days])
    return if days.empty?
    inches, i = days.each_with_index.max_by(&:first)
    return if inches < 1
    date = Date.current + i
    name = i.zero? ? "today" : i == 1 ? "tomorrow" : date.strftime("%A")
    "Biggest day: #{name}, #{inches.round}\""
  end

  def footer(str)
    @c.text(str.to_s, cx, @h - (story? ? 110 : 70), size: story? ? 34 : 28, weight: "Bold", color: [ 226, 240, 250 ], align: :center)
  end
end
