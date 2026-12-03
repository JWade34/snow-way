class CreateAppStoreStats < ActiveRecord::Migration[8.1]
  def change
    create_table :app_store_stats do |t|
      t.date :date, null: false
      t.string :metric, null: false
      t.string :dimension, null: false, default: ""
      t.integer :value, null: false, default: 0
      t.timestamps
    end
    add_index :app_store_stats, %i[date metric dimension], unique: true, name: "index_app_store_stats_unique"
  end
end
