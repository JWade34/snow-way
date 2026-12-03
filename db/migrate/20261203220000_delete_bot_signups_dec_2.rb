# Justin asked (12/3) to delete the 12/2 bot signups, which 20261203000000 had only unsubscribed. Same window, and
# only rows still unsubscribed, so anyone real who re-subscribed since is kept.
class DeleteBotSignupsDec2 < ActiveRecord::Migration[8.1]
  WHERE = "created_at >= '2026-12-02 00:00:00' AND created_at < '2026-12-03 06:00:00' AND unsubscribed_at IS NOT NULL"

  def up
    say "deleting #{select_value("SELECT COUNT(*) FROM subscribers WHERE #{WHERE}")} bot subscriber rows from 12/2"
    execute "DELETE FROM subscribers WHERE #{WHERE}"
  end

  def down; end
end
