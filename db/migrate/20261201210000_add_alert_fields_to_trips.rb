class AddAlertFieldsToTrips < ActiveRecord::Migration[8.1]
  def change
    add_column :trips, :forecast_alert_inches, :integer
    add_column :trips, :last_alerted_on, :date
    add_column :trips, :join_alerted_at, :datetime
  end
end
