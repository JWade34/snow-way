# "Rode with" for a friend who isn't on SnowWay yet. The app sends them a short link (snowway.app/r/<token>) by text.
# Opening it shows the day you rode together; joining puts them in a small crew with you (reused for every later
# tag of the same friend), so when you both record at the same mountain and time SnowWay tags you together.
# Only a first name is stored. Phone numbers never leave the inviter's phone.
class RideTag < ApplicationRecord
  belongs_to :crew
  belongs_to :inviter, class_name: "CrewMember"
  belongs_to :crew_ski_day, optional: true
  belongs_to :claimed_by, class_name: "CrewMember", optional: true

  before_validation { self.token ||= SecureRandom.alphanumeric(8).downcase }
  validates :token, presence: true, uniqueness: true
  validates :name, presence: true, length: { maximum: 30 }

  def to_param = token
  def url = "https://snowway.app/r/#{token}"
  def claimed? = claimed_by_id.present?

  # The text that goes out with the link, in the inviter's words.
  def invite_text
    day = crew_ski_day
    where = day&.resort&.name
    when_text = day && "on #{day.skied_on.strftime("%A")}" # the server can't tell the rider's "today"
    rode = where ? "Fun riding #{where} with you #{when_text}!" : "Fun riding with you!"
    stats = day && day.vertical_m.positive? ? " #{ActiveSupport::NumberHelper.number_to_delimited((day.vertical_m * 3.28084).round)} ft and #{day.runs} #{day.runs == 1 ? "run" : "runs"}." : ""
    "#{rode}#{stats} I track my days on SnowWay. Get it and ours show up together: #{url}"
  end

  # The day for the friend's app and the link's page: totals only.
  def day_json
    d = crew_ski_day or return nil
    { resort: d.resort&.name, resort_slug: d.resort&.slug, skied_on: d.skied_on.iso8601, started_at: d.started_at.iso8601,
      ended_at: d.ended_at.iso8601, sport: d.sport, vertical_m: d.vertical_m.round, runs: d.runs, top_speed_ms: d.top_speed_ms.round(1) }
  end
end
