# Admin "App engagement" box: what people do in the iPhone and Android apps, from SnowWay's own tables
# (no PostHog call). Counts are for the report window unless the label says otherwise.
class AppEngagement
  APP_PLATFORMS = %w[ios android].freeze

  def initialize(range)
    @time = range.first.beginning_of_day..range.last.end_of_day
  end

  def phones = PushSubscription.where(platform: APP_PLATFORMS)

  def phones_by_platform = phones.group(:platform).distinct.count(:endpoint)
  def new_phones = phones.where(created_at: @time).distinct.count(:endpoint)
  def alerted_phones = phones.where(last_alerted_at: @time).distinct.count(:endpoint)
  def failing_phones = phones.where("failures > 0").distinct.count(:endpoint)
  def weekly_on = phones.where(weekly: true).distinct.count(:endpoint)
  def deals_on = phones.where(deals: true).distinct.count(:endpoint)
  def crews_created = Crew.where(created_at: @time).count
  def members_joined = CrewMember.where(created_at: @time).count
  def rsvps = CrewMember.where(rsvp_at: @time).count
  def trips = Trip.where(created_at: @time).count
  def trip_answers = TripRsvp.where(created_at: @time).count
  def live_activities = LiveActivity.where(started_at: @time).count
  def inbox_sent = AppNotification.where(created_at: @time).count
  def inbox_seen = AppNotification.where(created_at: @time).where.not(seen_at: nil).count
end
