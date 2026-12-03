# Where the signup happened: Website, Installed web app, iPhone app or Android app.
class AddPlatformToSubscribers < ActiveRecord::Migration[8.1]
  def change
    add_column :subscribers, :platform, :string
  end
end
