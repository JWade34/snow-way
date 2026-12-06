class CreateCrewSkiDays < ActiveRecord::Migration[8.1]
  def change
    # A ski day's totals, shared with a crew (never the GPS route): powers "rode with" and the season leaderboard.
    create_table :crew_ski_days do |t|
      t.references :crew_member, null: false, foreign_key: true
      t.string :day_id, null: false # the app's id for the day, so re-sending updates instead of duplicating
      t.references :resort, foreign_key: true
      t.date :skied_on, null: false
      t.datetime :started_at, null: false
      t.datetime :ended_at, null: false
      t.string :sport, null: false, default: "ski"
      t.float :vertical_m, null: false, default: 0
      t.integer :runs, null: false, default: 0
      t.float :top_speed_ms, null: false, default: 0
      t.timestamps
    end
    add_index :crew_ski_days, [ :crew_member_id, :day_id ], unique: true
    add_index :crew_ski_days, [ :resort_id, :skied_on ]
  end
end
