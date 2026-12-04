class CreateDailyTallies < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_tallies do |t|
      t.date :counted_on, null: false
      t.string :kind, null: false
      t.string :key, null: false, default: ""
      t.integer :count, null: false, default: 0
      t.timestamps
    end
    add_index :daily_tallies, %i[counted_on kind key], unique: true
  end
end
