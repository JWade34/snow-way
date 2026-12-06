class CreateBacklinkSnapshots < ActiveRecord::Migration[8.1]
  def change
    create_table :backlink_snapshots do |t|
      t.date :checked_on, null: false
      t.integer :referring_domains, null: false, default: 0
      t.integer :quality_domains, null: false, default: 0
      t.json :domains, null: false, default: []
      t.timestamps
    end
    add_index :backlink_snapshots, :checked_on, unique: true
  end
end
