class CreateForecasterTakes < ActiveRecord::Migration[8.1]
  def change
    create_table :forecaster_takes do |t|
      t.string :forecaster_name, null: false
      t.string :outlet_name
      t.string :url, null: false
      t.text :body, null: false
      t.string :region
      t.string :resort_slugs
      t.date :posted_on, null: false
      t.boolean :published, null: false, default: false
      t.timestamps
    end
    add_index :forecaster_takes, [ :published, :posted_on ]
  end
end
