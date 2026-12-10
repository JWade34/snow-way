# Forecast verification: what we forecast each day (kept forever) and what the stations measured, so we can score
# our snowfall numbers against reality later.
class CreateForecastSnapshotsAndSnowObservations < ActiveRecord::Migration[8.1]
  def change
    create_table :forecast_snapshots do |t|
      t.references :resort, null: false, foreign_key: true
      t.date :issued_on, null: false
      t.date :valid_on, null: false
      t.integer :lead_days, null: false
      t.decimal :snowfall_inches, precision: 5, scale: 1
      t.decimal :snowfall_summit_inches, precision: 5, scale: 1
      t.integer :temp_high_f
      t.integer :temp_low_f
      t.datetime :fetched_at
      t.timestamps
    end
    add_index :forecast_snapshots, [ :resort_id, :issued_on, :valid_on ], unique: true, name: "index_forecast_snapshots_unique"
    add_index :forecast_snapshots, [ :valid_on, :lead_days ]

    create_table :snow_observations do |t|
      t.references :resort, null: false, foreign_key: true
      t.date :observed_on, null: false
      t.string :source, null: false # snotel or noaa
      t.string :station_id, null: false
      t.decimal :snow_depth_in, precision: 5, scale: 1
      t.decimal :swe_in, precision: 5, scale: 1      # SNOTEL water in the snowpack
      t.decimal :new_snow_in, precision: 5, scale: 1 # NOAA observer's 24-hour snowfall
      t.timestamps
    end
    add_index :snow_observations, [ :resort_id, :observed_on ], unique: true
  end
end
