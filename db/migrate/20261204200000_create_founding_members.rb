class CreateFoundingMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :founding_members do |t|
      t.string :email, null: false
      t.string :stripe_session_id, null: false
      t.integer :amount_cents
      t.string :currency
      t.datetime :paid_at, null: false
      t.timestamps
    end
    add_index :founding_members, :stripe_session_id, unique: true
    add_index :founding_members, :email
  end
end
