# A ski day's totals shared with one crew: resort, date, times, vertical, runs, top speed. Never the route.
# Days at the same resort on the same date whose times overlap are "rode with" each other.
class CrewSkiDay < ApplicationRecord
  belongs_to :crew_member
  belongs_to :resort, optional: true

  SPORTS = %w[ski snowboard].freeze
  validates :day_id, presence: true, length: { maximum: 64 }, uniqueness: { scope: :crew_member_id }
  validates :sport, inclusion: { in: SPORTS }
  validates :vertical_m, numericality: { greater_than_or_equal_to: 0, less_than: 40_000 }
  validates :runs, numericality: { greater_than_or_equal_to: 0, less_than: 500 }
  validate { errors.add(:ended_at, "before start") if started_at && ended_at && ended_at < started_at }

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
end
