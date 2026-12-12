class AddMeasuredSnowToResorts < ActiveRecord::Migration[8.1]
  def change
    add_column :resorts, :measured_12h_in, :decimal, precision: 5, scale: 1
    add_column :resorts, :measured_24h_in, :decimal, precision: 5, scale: 1
    add_column :resorts, :measured_48h_in, :decimal, precision: 5, scale: 1
    add_column :resorts, :measured_at, :datetime
  end
end
