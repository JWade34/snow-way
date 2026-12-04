# "Ski forecast this weekend": forecast snow Friday through Sunday at every North American resort.
# Monday to Thursday it covers the coming weekend; Friday to Sunday it covers the current one (days already past
# use the forecast stored for that day). Powers /ski-forecast-this-weekend.
class WeekendForecast
  PASSES = { "Epic" => :on_epic?, "Ikon" => :on_ikon?, "Indy" => ->(r) { r.on_pass?("indy") } }.freeze

  attr_reader :today, :days

  def initialize(today = Date.current)
    @today = today
    friday = today.wday.between?(1, 4) ? today + (5 - today.wday) : today - ((today.wday - 5) % 7)
    @days = (friday..(friday + 2)).to_a
  end

  def range = days.first..days.last
  def label = "#{days.first.strftime("%b %-d")}-#{days.last.month == days.first.month ? days.last.day : days.last.strftime("%b %-d")}"
  def resorts = @resorts ||= Resort.north_america.to_a

  # { resort_id => { date => inches } }
  def daily
    @daily ||= SnowForecast.where(forecast_date: range, resort_id: resorts.map(&:id))
      .pluck(:resort_id, :forecast_date, :snowfall_inches)
      .each_with_object(Hash.new { |h, k| h[k] = {} }) { |(id, d, v), h| h[id][d] = v.to_f.round(1) }
  end

  def totals = @totals ||= daily.transform_values { |by_day| by_day.values.sum.round(1) }
  def total(resort) = totals.fetch(resort.id, 0.0)
  def on(resort, date) = daily.dig(resort.id, date) || 0.0

  def ranked = @ranked ||= resorts.sort_by { |r| [ -total(r), r.name ] }
  def snowing = ranked.select { |r| total(r) > 0 }
  def top = ranked.first&.then { |r| r if total(r) > 0 }

  def pass_leaders
    PASSES.filter_map do |name, test|
      rs = ranked.select { |r| test.is_a?(Proc) ? test.call(r) : r.public_send(test) }.select { |r| total(r) > 0 }
      [ name, rs.first(3) ] if rs.any?
    end
  end

  def state_leaders
    resorts.group_by(&:state_province)
      .map { |state, rs| [ state, rs.max_by { |r| [ total(r), r.name ] } ] }
      .select { |_, r| total(r) > 0 }
      .sort_by { |state, r| [ -total(r), state ] }
  end

  def answer(date_label = today.strftime("%B %-d, %Y"))
    return "As of #{date_label}, no North American ski resort SnowWay tracks has meaningful snow in the forecast for this weekend (#{label}). Check back: the forecast updates every 6 hours." unless top
    runners = ranked[1..2].select { |r| total(r) > 0 }
    "As of #{date_label}, #{top.name} in #{top.state_province} leads the weekend ski forecast with #{fmt(total(top))} of snow expected Friday through Sunday (#{label})" \
      "#{runners.any? ? ", followed by #{runners.map { |r| "#{r.name} (#{fmt(total(r))})" }.to_sentence}" : ""}. " \
      "#{snowing.size} of #{resorts.size} North American resorts have snow in the weekend forecast."
  end

  def fmt(v) = "#{v.round(1).to_s.delete_suffix(".0")} inches".sub(/\A1 inches/, "1 inch")

  def updated_at = SnowForecast.maximum(:created_at)
end
