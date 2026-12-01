# iPhone app launch in the subscriber emails (Justin, 2026-12-01: one merged send, not an extra blast).
# Launch week: the Thursday email leads with Justin's note and sends even on a quiet snow week.
# After that, a one-line reminder through Christmas Eve, then it disappears on its own.
module AppLaunch
  LAUNCH_WEEK = Date.new(2026, 12, 2)..Date.new(2026, 12, 9)
  REMINDER = Date.new(2026, 12, 10)..Date.new(2026, 12, 24)

  def self.launch_week?(date = Date.current) = LAUNCH_WEEK.cover?(date) && AppLinks.app_store_url.present?
  def self.reminder?(date = Date.current) = REMINDER.cover?(date) && AppLinks.app_store_url.present?

  def self.url(campaign) = "https://snowway.app/app?utm_source=email&utm_medium=#{campaign}&utm_campaign=app-launch"
end
