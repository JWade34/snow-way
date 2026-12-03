class AddFollowUpSentAtToSubscribers < ActiveRecord::Migration[8.1]
  def change
    add_column :subscribers, :follow_up_sent_at, :datetime
  end
end
