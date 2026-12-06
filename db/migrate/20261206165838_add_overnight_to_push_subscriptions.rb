class AddOvernightToPushSubscriptions < ActiveRecord::Migration[8.1]
  def change
    add_column :push_subscriptions, :overnight, :boolean, default: false, null: false
    add_column :push_subscriptions, :last_overnight_on, :date
  end
end
