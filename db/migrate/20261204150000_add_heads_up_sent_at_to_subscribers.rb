class AddHeadsUpSentAtToSubscribers < ActiveRecord::Migration[8.1]
  def change
    add_column :subscribers, :heads_up_sent_at, :datetime
  end
end
