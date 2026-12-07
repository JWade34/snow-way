class CreateRideTags < ActiveRecord::Migration[8.1]
  def change
    # "Rode with" tags for friends who aren't on SnowWay yet: one short link (snowway.app/r/<token>) per friend.
    # Each tagged friend shares a small crew with the person who tagged them, so later days tag them together.
    create_table :ride_tags do |t|
      t.string :token, null: false
      t.references :crew, null: false, foreign_key: true
      t.references :inviter, null: false, foreign_key: { to_table: :crew_members }
      t.references :crew_ski_day, foreign_key: true # the inviter's day it came from (its totals, never the route)
      t.string :name, null: false                     # the friend's first name, as the inviter typed or picked it
      t.references :claimed_by, foreign_key: { to_table: :crew_members }
      t.datetime :claimed_at
      t.integer :opens, null: false, default: 0
      t.timestamps
    end
    add_index :ride_tags, :token, unique: true
  end
end
