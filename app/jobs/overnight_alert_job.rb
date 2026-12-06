# The 5 AM overnight alert (SnowWay Plus): at 5 AM at each resort, phones that asked for it hear how much snow fell
# overnight, when it's a real powder morning. Runs every hour; each resort's own clock decides when it's 5 AM there.
class OvernightAlertJob < ApplicationJob
  queue_as :default

  HOUR = 5        # local time at the resort
  MIN_INCHES = 3  # less than this overnight isn't worth waking anyone for

  def perform(now = Time.current)
    return unless PushSubscription.enabled?
    PushSubscription.where(overnight: true).where.not(resort_id: nil).includes(:resort).group_by(&:resort).each do |resort, subs|
      local = resort.local_now(now)
      next unless local && local.hour == HOUR
      inches = resort.overnight_snow(now)
      next if inches < MIN_INCHES
      today = local.to_date
      message = self.class.message(resort, inches)
      subs.each do |sub|
        next if sub.last_overnight_on == today # once a morning
        PushDeliveryJob.perform_later(sub.id, **message)
        sub.update_column(:last_overnight_on, today)
      end
    end
  end

  def self.message(resort, inches)
    utm = "utm_source=push&utm_medium=notification&utm_campaign=overnight_alert"
    { title: "#{resort.name}: #{inches.round}\" overnight", body: "Fresh snow on the mountain this morning. First chair?",
      url: "/resorts/#{resort.slug}?#{utm}", tag: "overnight-#{resort.slug}",
      subtitle: "Powder morning", category: "POWDER_ALERT", level: inches >= 8 ? "time-sensitive" : "active",
      relevance: (inches / 12.0).clamp(0.4, 1.0).round(2) }
  end
end
