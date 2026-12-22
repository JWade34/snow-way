class AddInviteNudgesToCrews < ActiveRecord::Migration[8.1]
  def change
    add_column :crews, :invite_nudges_sent, :integer, default: 0, null: false
    add_column :crews, :storm_nudged_on, :date
  end
end
