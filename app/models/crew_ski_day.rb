# A ski day's totals shared with one crew: resort, date, times, vertical, runs, top speed. Never the route.
# Days at the same resort on the same date whose times overlap are "rode with" each other.
class CrewSkiDay < ApplicationRecord
  belongs_to :crew_member
  belongs_to :resort, optional: true
  has_many :ride_tags, dependent: :nullify

  SPORTS = %w[ski snowboard].freeze
  validates :day_id, presence: true, length: { maximum: 64 }, uniqueness: { scope: :crew_member_id }
  validates :sport, inclusion: { in: SPORTS }
  validates :skied_on, :started_at, :ended_at, presence: true
  validates :vertical_m, numericality: { greater_than_or_equal_to: 0, less_than: 40_000 }
  validates :runs, numericality: { greater_than_or_equal_to: 0, less_than: 500 }
  validate { errors.add(:ended_at, "before start") if started_at && ended_at && ended_at < started_at }

  # Saves a member's day from the app's form fields (re-sending the same day_id updates it). Check errors after.
  def self.record(member, p)
    day = member.ski_days.find_or_initialize_by(day_id: p[:day_id].to_s)
    started = (Time.zone.parse(p[:started_at].to_s) rescue nil)
    ended = (Time.zone.parse(p[:ended_at].to_s) rescue nil)
    local_date = (Date.parse(p[:skied_on].to_s) rescue started&.to_date)
    day.assign_attributes(resort: Resort.find_by(slug: p[:resort_slug].presence), started_at: started, ended_at: ended, skied_on: local_date,
                          sport: p[:sport].presence_in(SPORTS) || "ski",
                          vertical_m: p[:vertical_m].to_f, runs: p[:runs].to_i, top_speed_ms: p[:top_speed_ms].to_f)
    day.save
    day
  end

  # Crew members (other than this one) who skied the same resort the same day, at overlapping times.
  def rode_with
    return CrewMember.none unless resort_id
    others = CrewSkiDay.joins(:crew_member)
      .where(crew_members: { crew_id: crew_member.crew_id }).where.not(crew_member_id: crew_member_id)
      .where(resort_id: resort_id, skied_on: skied_on)
      .where("started_at < ? AND ended_at > ?", ended_at, started_at)
    CrewMember.where(id: others.select(:crew_member_id)).order(:created_at)
  end

  # Ski seasons run August to July: the 2026/27 season starts Aug 1, 2026.
  def self.season_start(today = Date.current) = Date.new(today.month >= 8 ? today.year : today.year - 1, 8, 1)

  # The crew's season so far, most vertical first: days skied and total vertical per member who recorded.
  def self.leaderboard(crew, today = Date.current)
    rows = joins(:crew_member).where(crew_members: { crew_id: crew.id }).where(skied_on: season_start(today)..today)
      .group(:crew_member_id).pluck(:crew_member_id, Arel.sql("COUNT(DISTINCT skied_on)"), Arel.sql("SUM(vertical_m)"))
    members = crew.members.where(id: rows.map(&:first)).index_by(&:id)
    rows.map { |id, days, vertical| { member: members[id], days: days, vertical_m: vertical.to_f.round } }
      .select { |r| r[:member] }.sort_by { |r| [ -r[:vertical_m], -r[:days] ] }
  end

  # One trip's numbers per member who recorded a day in its dates: days, vertical, runs, top speed. Most vertical first.
  def self.recap(crew, dates)
    rows = joins(:crew_member).where(crew_members: { crew_id: crew.id }).where(skied_on: dates)
      .group(:crew_member_id).pluck(:crew_member_id, Arel.sql("COUNT(DISTINCT skied_on)"), Arel.sql("SUM(vertical_m)"), Arel.sql("SUM(runs)"), Arel.sql("MAX(top_speed_ms)"))
    members = crew.members.where(id: rows.map(&:first)).index_by(&:id)
    rows.map { |id, days, vertical, runs, top| { member: members[id], days: days, vertical_m: vertical.to_f.round, runs: runs.to_i, top_speed_ms: top.to_f } }
      .select { |r| r[:member] }.sort_by { |r| [ -r[:vertical_m], -r[:days] ] }
  end
end
