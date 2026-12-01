class CreateTrips < ActiveRecord::Migration[8.1]
  def change
    create_table :trips do |t|
      t.string :token, null: false
      t.references :crew, null: false, foreign_key: true
      t.references :resort, null: false, foreign_key: true
      t.references :created_by, foreign_key: { to_table: :crew_members }
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.timestamps
    end
    add_index :trips, :token, unique: true

    create_table :trip_rsvps do |t|
      t.references :trip, null: false, foreign_key: true
      t.references :crew_member, null: false, foreign_key: true
      t.string :status, null: false
      t.timestamps
    end
    add_index :trip_rsvps, [ :trip_id, :crew_member_id ], unique: true

    add_column :crew_members, :home_airport, :string
  end
end
