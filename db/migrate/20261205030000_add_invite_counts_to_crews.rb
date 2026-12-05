# Counted on the server so ad blockers can't hide them: how many times a friend opened this crew's invite link,
# and how many tapped "Get the app" from the crew page. Joins are already counted by crew_members.invited_by_id.
class AddInviteCountsToCrews < ActiveRecord::Migration[8.1]
  def change
    add_column :crews, :invite_opens, :integer, default: 0, null: false
    add_column :crews, :app_taps, :integer, default: 0, null: false
  end
end
