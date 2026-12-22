# A ski crew: a shared link where friends add their pass and see which resorts they can all ski,
# ranked by forecast snow. No accounts: each member is remembered by a cookie on their device.
class Crew < ApplicationRecord
  has_many :trips, dependent: :destroy # before members: a trip points at the member who made it
  has_many :ride_tags, dependent: :destroy # before members: a tag points at the member who sent it
  has_many :members, class_name: "CrewMember", dependent: :destroy
  has_many :push_subscriptions, dependent: :nullify
  # Optional: the one mountain this crew is about (a college crew that always goes to Telluride).
  # It leads the crew page, the share picture, Who's in and alerts, even on a week another resort has more snow.
  belongs_to :home_resort, class_name: "Resort", optional: true

  MAX_MEMBERS = 30
  ALERT_INCHES = 12 # 3-day forecast at a crew resort that sends a crew powder alert

  before_validation { self.token ||= SecureRandom.alphanumeric(8).downcase }
  validates :name, presence: true, length: { maximum: 40 }
  validates :token, presence: true, uniqueness: true

  def to_param = token

  # Whoever made the crew (its first member) can rename it.
  def creator = members.min_by(&:created_at)

  def passes = members.filter_map(&:pass).uniq.select { |p| Resort::PICKABLE_PASSES.key?(p) }

  # Resorts every member can ski on their own pass. With no passes picked yet, every resort.
  def shared_resorts(pool = Resort.all)
    picked = passes
    pool.to_a.select { |r| picked.all? { |p| r.on_pass?(p) } }
  end

  # [[resort, 7-day inches, 3-day inches], ...] best first. Falls back to all crew passes when nobody overlaps.
  def ranking(limit: 8)
    (@ranking_cache ||= {})[limit] ||= compute_ranking(limit) # the page and the lead ask more than once per request
  end

  private def compute_ranking(limit)
    week, three = Resort.projected_totals(days: 7), Resort.projected_totals(days: 3)
    pool = Resort.where(id: week.keys)
    list = shared_resorts(pool)
    @overlap = list.any? || passes.empty?
    list = pool.to_a.select { |r| passes.any? { |p| r.on_pass?(p) } } unless @overlap
    list = list.reject { |r| r.id == home_resort_id } if home_resort_id
    list.sort_by { |r| -week[r.id].to_f }.first(limit).map { |r| [ r, week[r.id].to_f.round, three[r.id].to_f.round ] }
  end

  public

  # The crew's mountain this week: [resort, 7-day inches, 3-day inches]. The home mountain when the crew has one,
  # else the snowiest resort everyone can ski.
  # "Start a trip" for this weekend at the crew's pick (web card and the apps' native card). nil when the crew
  # has a trip coming up or no mountain worth showing.
  def start_trip_offer(lead = self.lead)
    return unless lead && (home_resort || lead[1].to_i.positive?)
    return if next_trip && !next_trip.over?
    weekend = TripPlanner.date_options.first
    resort = lead[0]
    draft = Trip.new(resort: resort, starts_on: weekend.starts_on, ends_on: weekend.ends_on)
    passes = members.map(&:pass).reject { |p| p.blank? || p == "none" }
    { resort: resort, starts_on: weekend.starts_on, ends_on: weekend.ends_on,
      label: "#{weekend.label} · #{weekend.starts_on.strftime("%b %-d")} to #{weekend.ends_on.strftime("%b %-d")}",
      inches: (draft.forecast_inches if draft.forecast?),
      everyone: members.size > 1 && passes.size == members.size && passes.all? { |p| resort.on_pass?(p) },
      rooms_for: [ members.size, 2 ].max }
  end

  def lead
    return ranking.first unless home_resort
    week, three = Resort.projected_totals(days: 7), Resort.projected_totals(days: 3)
    [ home_resort, week[home_resort_id].to_f.round, three[home_resort_id].to_f.round ]
  end

  # The trip this crew is on or heading to; a trip that ended in the last 3 days stays up for its recap.
  def next_trip(today = Date.current)
    trips.includes(:resort, :rsvps).where(ends_on: today..).order(:starts_on).first ||
      trips.includes(:resort, :rsvps).where(ends_on: (today - 3)...today).order(ends_on: :desc).first
  end

  def overlap? = @overlap.nil? ? (ranking && @overlap) : @overlap

  # Invite text for the group chat. Names the crew's snowiest resort when snow is coming.
  # The group-chat message. from is who's sending it, so friends see who invited them before they tap.
  def invite_text(url, lead = nil, from: nil, trip: next_trip)
    who = from&.name.present? ? "#{from.display_name} invited you to the #{name} crew on SnowWay." : "Join our #{name} crew on SnowWay."
    # Most crews are one trip: name it, so friends see where and when before they tap.
    if trip && !trip.over?
      return "#{who} #{trip.resort.name}, #{trip.dates_label}. Tap to see the snow for our dates and say if you're in: #{url}"
    end
    if home_resort
      snow = lead && lead[1].to_i.positive? ? " #{home_resort.name} has #{lead[1]}\" coming this week." : ""
      return "#{who}#{snow} Tap to join, pick your pass, and say if you're in: #{url}"
    end
    pitch = lead && lead[1].to_i.positive? ? " #{lead[0].name} leads with #{lead[1]}\" this week." : ""
    "#{who}#{pitch} Tap to join and pick your pass, and we'll see where we can all ski: #{url}"
  end

  # {"in" => [members], "maybe" => [...], "out" => [...]} for the crew's top resort this week.
  def rsvps(resort)
    members.sort_by(&:created_at).group_by { |m| m.rsvp_for(resort) }.except(nil)
  end
end
