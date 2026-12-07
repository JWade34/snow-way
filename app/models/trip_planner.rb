# Ranks resorts for a trip: dates plus a crew (or one pass). Inside the forecast window it ranks by the live forecast
# for those dates; further out by the measured share of powder days in that month (PowderOdds). Resorts every crew
# member's pass covers come first. Never shows an inch total that isn't a forecast.
class TripPlanner
  Pick = Struct.new(:resort, :kind, :value, :covered, :group_size, keyword_init: true) do
    def everyone? = covered == group_size
    def coverage_label = group_size > 1 ? "#{covered} of #{group_size} passes work here" : nil
  end
  DateOption = Struct.new(:key, :label, :starts_on, :ends_on, keyword_init: true)

  # This weekend, next weekend and the holiday weekends still ahead this season (Fri to Sun; Sat to Mon for holidays).
  def self.date_options(today = Date.current)
    friday = today + ((5 - today.wday) % 7)
    friday -= 7 if today.saturday? || today.sunday? # mid-weekend: "this weekend" is the one we're in
    options = []
    # By Sunday only today is left of it, and people planning on a Sunday mean next weekend: start there.
    options << DateOption.new(key: "this-weekend", label: "This weekend", starts_on: [ friday, today ].max, ends_on: friday + 2) unless today >= friday + 2
    options << DateOption.new(key: "next-weekend", label: "Next weekend", starts_on: friday + 7, ends_on: friday + 9)
    season = today.month >= 7 ? today.year + 1 : today.year
    { "mlk" => [ "MLK weekend", 1 ], "presidents" => [ "Presidents' Day", 2 ] }.each do |key, (label, month)|
      monday = nth_monday(season, month, 3)
      # Kept through the holiday Monday itself (the App Store event links here until then), starting from today.
      options << DateOption.new(key: key, label: label, starts_on: [ monday - 2, today ].max, ends_on: monday) if monday >= today
    end
    options.uniq { |o| [ o.starts_on, o.ends_on ] }
  end

  def self.nth_monday(year, month, n)
    first = Date.new(year, month, 1)
    first + ((1 - first.wday) % 7) + 7 * (n - 1)
  end

  attr_reader :starts_on, :ends_on

  # where: a resort (it leads, with the best others in its state after it) or a state/province (ranks only there).
  # near: [lat, lng] of whoever is asking. Resorts with the same snow then rank closest first.
  def initialize(starts_on:, ends_on:, crew: nil, pass: nil, resort: nil, state: nil, near: nil)
    @starts_on, @ends_on, @crew, @pass, @resort, @state, @near = starts_on, ends_on, crew, pass, resort, state, near
  end

  # What someone typed in "Where": [resort, nil], [nil, state] or [nil, nil] for anywhere.
  def self.resolve_where(typed)
    q = typed.to_s.squish
    return [ nil, nil ] if q.blank? || q.casecmp?("anywhere")
    state = Resort.distinct.pluck(:state_province).compact.find { |s| s.casecmp?(q) }
    state ? [ nil, state ] : [ Resort.match_name(q), nil ]
  end

  def forecast? = ends_on <= Date.current + (Trip::FORECAST_DAYS - 1)

  # The passes in the group, one per person (nil = no pass), so coverage counts people.
  def group_passes
    @group_passes ||= @crew ? @crew.members.map { |m| m.pass.presence_in(Resort::PICKABLE_PASSES.keys) } : [ @pass.presence_in(Resort::PICKABLE_PASSES.keys) ]
  end

  def picks(limit: 3)
    state = @state || @resort&.state_province
    ranked = (state ? Resort.where(state_province: state) : Resort.all).where.not(id: @resort&.id).filter_map { |r|
      pick = pick_for(r)
      next if pick.value.nil? || (!forecast? && pick.value.zero?)
      next if pick.covered.zero? && group_passes.compact.any?
      next unless in_season?(r) # lifts are closed (the other hemisphere's summer)
      next if open_by_start?(r) == false # known not to be open yet on day one
      pick
    }
    # Early season (October to December), only resorts we know are open, or will be by day one. Ones with no opening
    # news fill in only when none are known open, e.g. a state of small hills nobody reports on. From January on,
    # nearly everything is running, so no news is fine.
    known = early_season? ? ranked.select { |p| open_by_start?(p.resort) } : []
    ranked = (known.any? ? known : ranked).sort_by { |p| [ p.everyone? ? 0 : 1, -p.value, miles(p.resort), p.resort.name ] }
    ([ (pick_for(@resort) if @resort) ].compact + ranked).first(limit)
  end

  def pick_for(r)
    @snow ||= forecast? ? forecast_totals : {}
    value = forecast? ? @snow[r.id].to_f.round : PowderOdds.best(r)&.first&.dig(starts_on.month)
    Pick.new(resort: r, kind: forecast? ? :forecast : :odds, value: value,
             covered: group_passes.count { |p| p.nil? || r.on_pass?(p) }, group_size: group_passes.size)
  end

  private

  def in_season?(r)
    months = (starts_on..ends_on).map(&:month).uniq
    (months & r.ski_season_months).any?
  end

  # true: open now, or set to open by the first day. false: known to open later (or delayed with no date).
  # nil: no opening news for this resort.
  def open_by_start?(r)
    case r.opening_status
    when "opened" then true
    when "scheduled" # a date already behind us that nobody confirmed is no news
      r.opening_date.present? && r.opening_date >= Date.current ? r.opening_date <= starts_on : nil
    when "delayed" then r.opening_date.present? && r.opening_date > Date.current && r.opening_date <= starts_on
    end
  end

  def early_season? = [ 10, 11, 12 ].include?(starts_on.month)

  def miles(r)
    @near && r.latitude ? r.miles_from(*@near) : 0
  end

  def forecast_totals
    SnowForecast.where(forecast_date: starts_on..ends_on).group(:resort_id).sum(:snowfall_inches)
  end
end
