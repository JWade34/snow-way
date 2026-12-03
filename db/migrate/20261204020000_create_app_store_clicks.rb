# Taps on "Download on the App Store" links on the website, by page (no cookies, no personal data).
class CreateAppStoreClicks < ActiveRecord::Migration[8.1]
  def change
    create_table :app_store_clicks do |t|
      t.string :page_path, null: false
      t.datetime :created_at, null: false
    end
    add_index :app_store_clicks, :created_at
  end
end
