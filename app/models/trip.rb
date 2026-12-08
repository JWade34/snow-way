# A ski trip: one crew, one resort, a few dates. Its link works like a crew link: friends tap it, join the crew with
# one tap, and say if they're in. Snow numbers stay honest: inside the forecast window it's the live forecast for the
# trip dates; further out it's the measured share of powder days for that month, never a made-up inch total.
class Trip < ApplicationRecord
  belongs_to :crew
  belongs_to :resort
  belongs_to :created_by, class_name: "CrewMember", optional: true
  has_many :rsvps, class_name: "TripRsvp", dependent: :destroy

  FORECAST_DAYS = 14 # the forecast runs 16 days; trust it for the first 14
  MAX_DAYS = 14

  before_validation { self.token ||= SecureRandom.alphanumeric(8).downcase }
  validates :token, presence: true, uniqueness: true
  validates :starts_on, :ends_on, presence: true
  validate :dates_make_sense

  scope :upcoming, -> { where(ends_on: Date.current..).order(:starts_on) }

  def to_param = token
  def dates = starts_on..ends_on
  def days = (ends_on - starts_on).to_i + 1
  def days_to_go = (starts_on - Date.current).to_i
  def underway? = dates.cover?(Date.current)
  def over? = ends_on < Date.current
  def title = "#{resort.name} trip"

  def dates_label
    same_month = starts_on.month == ends_on.month
    finish = same_month ? ends_on.day.to_s : ends_on.strftime("%b %-d")
    starts_on == ends_on ? starts_on.strftime("%b %-d") : "#{starts_on.strftime('%b %-d')} to #{finish}"
  end

  def countdown_label
    return "Trip's over" if over?
    return "Happening now" if underway?
    days_to_go == 1 ? "Tomorrow" : "#{days_to_go} days to go"
  end

  # The live forecast covers the whole trip (or what's left of it).
  def forecast? = !over? && ends_on <= Date.current + (FORECAST_DAYS - 1)

  def forecast_days
    resort.snow_forecasts.where(forecast_date: dates).order(:forecast_date)
  end

  def forecast_inches = forecast_days.sum(:snowfall_inches).to_f.round

  # [percent of days with 1"+ of new snow in the trip's month, :measured | :weather], or nil when no station data.
  def powder_odds
    odds, source = PowderOdds.best(resort)
    pct = odds && odds[starts_on.month]
    [ pct, source ] if pct&.positive?
  end

  def status_for(member) = member && rsvps.find { |r| r.crew_member_id == member.id }&.status

  def members_by_status
    by_id = rsvps.index_by(&:crew_member_id)
    crew.members.sort_by(&:created_at).group_by { |m| by_id[m.id]&.status || "waiting" }
  end

  # Once the trip starts: what the crew skied in its dates (from ski days members share with the crew).
  def recap = (underway? || over?) ? CrewSkiDay.recap(crew, starts_on..[ ends_on, Date.current ].min) : []

  def going = members_by_status.fetch("in", [])
  def waiting = members_by_status.fetch("waiting", [])

  # Lodging searches sized to the crew that's coming (at least 2 adults).
  def adults = [ going.size, 2 ].max

  private

  def dates_make_sense
    return unless starts_on && ends_on
    errors.add(:ends_on, "is before the start") if ends_on < starts_on
    errors.add(:ends_on, "makes the trip too long") if days > MAX_DAYS
  end
end
