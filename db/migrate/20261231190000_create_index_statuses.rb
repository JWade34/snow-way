# What Google says about each page (Search Console URL Inspection API), refreshed daily by IndexStatusJob.
class CreateIndexStatuses < ActiveRecord::Migration[8.1]
  def change
    create_table :index_statuses do |t|
      t.string :path, null: false, index: { unique: true }
      t.string :verdict
      t.string :coverage_state
      t.string :indexing_state
      t.datetime :last_crawled_at
      t.datetime :checked_at, null: false
      t.timestamps
    end
  end
end
