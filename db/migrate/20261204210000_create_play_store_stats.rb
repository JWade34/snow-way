class CreatePlayStoreStats < ActiveRecord::Migration[8.1]
  def change
    create_table :play_store_stats do |t|
      t.date :date, null: false
      t.string :metric, null: false
      t.string :dimension, null: false, default: ""
      t.integer :value, null: false, default: 0
      t.timestamps
    end
    add_index :play_store_stats, [ :date, :metric, :dimension ], unique: true, name: "index_play_store_stats_unique"
  end
end
