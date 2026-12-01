# Every notification sent to the phone apps, so the app can show what the red badge was about.
class CreateAppNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :app_notifications do |t|
      t.string :endpoint, null: false
      t.string :title, null: false
      t.string :body
      t.string :url
      t.string :tag
      t.datetime :seen_at
      t.timestamps
    end
    add_index :app_notifications, [ :endpoint, :created_at ]
  end
end
