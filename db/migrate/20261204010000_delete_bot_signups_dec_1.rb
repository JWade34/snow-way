# Justin asked (12/3) to delete all bot signups. On 12/1 a script posted other people's addresses into the
# Grand Targhee alert form: PostHog shows one visit to that page that day and no signups from it. Earlier days had
# real signups only (Purgatory, Wolf Creek, trip planner), and 12/2's bots were deleted in 20261203220000.
# Logs a per-day, per-page count of what's left (no addresses) so the cleanup can be checked.
class DeleteBotSignupsDec1 < ActiveRecord::Migration[8.1]
  WHERE = "created_at >= '2026-12-01 00:00:00' AND created_at < '2026-12-02 12:00:00' " \
          "AND (page_path = '/resorts/grand-targhee' OR source LIKE '%/resorts/grand-targhee%')"

  def up
    say "deleting #{select_value("SELECT COUNT(*) FROM subscribers WHERE #{WHERE}")} bot subscriber rows from 12/1 (Grand Targhee form)"
    execute "DELETE FROM subscribers WHERE #{WHERE}"
    select_rows("SELECT date(created_at), coalesce(page_path, ''), COUNT(*) FROM subscribers WHERE unsubscribed_at IS NULL GROUP BY 1, 2 ORDER BY 1, 2").each do |day, page, n|
      say "left: #{day} #{page} #{n}"
    end
  end

  def down; end
end
