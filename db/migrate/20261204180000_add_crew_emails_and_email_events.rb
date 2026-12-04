class AddCrewEmailsAndEmailEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :crew_members, :email, :string
    add_column :crew_members, :email_token, :string
    add_column :crew_members, :email_opted_at, :datetime
    add_column :crew_members, :email_unsubscribed_at, :datetime
    add_index :crew_members, :email_token, unique: true
    add_column :trips, :reminder_sent_at, :datetime

    # Resend delivery events (webhook), one row per event: what happened to which email, without storing the address.
    create_table :email_events do |t|
      t.string :resend_id
      t.string :event, null: false   # delivered, opened, clicked, bounced, complained, ...
      t.string :kind                 # weekly_report, powder_alert, welcome, trip_reminder, ...
      t.integer :subscriber_id
      t.integer :crew_member_id
      t.string :link
      t.datetime :occurred_at, null: false
      t.timestamps
    end
    add_index :email_events, [ :resend_id, :event ]
    add_index :email_events, :occurred_at
  end
end
