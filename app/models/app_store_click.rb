# A tap on an App Store link on the website (TrackingController#app_store). The first step of the path into the app.
class AppStoreClick < ApplicationRecord
  def self.by_page(range) = where(created_at: range.first.beginning_of_day..range.last.end_of_day).group(:page_path).count.sort_by { -_2 }
end
