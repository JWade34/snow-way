# Where each signup came from: the first outside site or campaign that brought that browser to SnowWay, and the
# first page they landed on (saved in the browser on the first visit, sent with the signup form).
class AddFirstTouchToSubscribers < ActiveRecord::Migration[8.1]
  def change
    add_column :subscribers, :channel, :string
    add_column :subscribers, :referrer_host, :string
    add_column :subscribers, :utm_source, :string
    add_column :subscribers, :utm_medium, :string
    add_column :subscribers, :utm_campaign, :string
    add_column :subscribers, :landing_path, :string
  end
end
