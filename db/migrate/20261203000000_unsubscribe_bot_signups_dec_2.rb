# On 2026-12-02 a script posted other people's email addresses into the signup form (about 80 welcome emails,
# zero real signups in PostHog that day). Take those rows off every list so the Thursday report and powder
# alerts never reach people who didn't sign up. Rows are kept (not deleted) so the admin still shows them.
class UnsubscribeBotSignupsDec2 < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE subscribers SET unsubscribed_at = CURRENT_TIMESTAMP, weekly_report = 0
      WHERE created_at >= '2026-12-02 00:00:00' AND created_at < '2026-12-03 06:00:00' AND unsubscribed_at IS NULL
    SQL
  end

  def down; end
end
