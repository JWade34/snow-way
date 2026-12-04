# Sends powder alerts after each full forecast refresh: emails to subscribers and phone notifications to
# push subscriptions. One alert per subscriber or device per 3 days at most.
class PowderAlertJob < ApplicationJob
  queue_as :default

  GENERAL_THRESHOLD = 12 # inches in 3 days, for subscribers without a specific resort
  COOLDOWN = 3.days

  def perform
    totals = Resort.projected_totals(days: 3)
    return if totals.empty?

    resorts = Resort.where(id: totals.keys).index_by(&:id)
    ranked = totals.sort_by { |_, v| -v }.map { |id, v| [ resorts[id], v ] }.select(&:first)

    Subscriber.where(unsubscribed_at: nil).where("last_alerted_at IS NULL OR last_alerted_at < ?", COOLDOWN.ago).find_each do |subscriber|
      alerts = alerts_for(subscriber, totals, resorts, ranked)
      next if alerts.blank?

      SubscriberEmailJob.perform_later("powder_alert", [ subscriber.id ], subscriber, alerts) # marks last_alerted_at once sent
    end

    return unless PushSubscription.enabled? # deliver skips a platform whose keys aren't set
    StormTracker.run
    PushSubscription.where("last_alerted_at IS NULL OR last_alerted_at < ?", COOLDOWN.ago).find_each do |sub|
      alerts = alerts_for(sub, totals, resorts, ranked)
      next if alerts.blank?

      message = self.class.push_message(alerts)
      message = message.merge(subtitle: "#{sub.crew.name} crew", url: "/crew/#{sub.crew.token}?utm_source=push&utm_medium=notification&utm_campaign=crew_alert") if sub.crew
      PushDeliveryJob.perform_later(sub.id, **message)
      sub.update_column(:last_alerted_at, Time.current)
    end
  end

  TIME_SENSITIVE_INCHES = 18 # a storm this big breaks through Focus on iPhone (Apple asks that time-sensitive be rare)

  # Notification text: the lead resort in the title, the next few in the body. Opens that resort's page.
  # The iPhone app also gets a subtitle, a forecast picture, "Places to stay" and "Forecast" buttons, and Focus level.
  def self.push_message(alerts)
    (resort, inches), *others = alerts
    body = others.any? ? "Also: " + others.first(3).map { |r, v| "#{r.name} #{v.round}\"" }.join(", ") : "Tap for the forecast."
    utm = "utm_source=push&utm_medium=notification&utm_campaign=powder_alert"
    { title: "#{resort.name}: #{inches.round}\" in the next 3 days", body: body,
      url: "/resorts/#{resort.slug}?#{utm}", tag: "powder-#{resort.slug}",
      subtitle: [ "Powder alert", [ resort.state_province, resort.country ].compact_blank.first ].compact.join(" · "),
      category: "POWDER_ALERT", level: inches >= TIME_SENSITIVE_INCHES ? "time-sensitive" : "active",
      relevance: (inches / 24.0).clamp(0.3, 1.0).round(2),
      image: "https://snowway.app/og/resorts/#{resort.slug}.png?v=#{Date.current.strftime("%Y%m%d")}",
      stay_url: Affiliate.stay_link(resort, utm: utm, absolute: false) }
  end

  private

  # Works for email subscribers and push subscriptions: both have resort_id and threshold_inches.
  def alerts_for(subscriber, totals, resorts, ranked)
    if subscriber.respond_to?(:crew) && subscriber.crew
      if (home = subscriber.crew.home_resort_id) # a crew about one mountain hears about that mountain
        return totals[home].to_f >= Crew::ALERT_INCHES ? [ [ resorts[home] || Resort.find(home), totals[home].to_f ] ] : nil
      end
      ids = subscriber.crew.shared_resorts(Resort.where(id: totals.keys)).map(&:id)
      mine = ranked.select { |r, _| ids.include?(r.id) }
      mine.first(4) if mine.any? && mine.first.last >= Crew::ALERT_INCHES
    elsif subscriber.resort_id
      inches = totals[subscriber.resort_id].to_f
      return if inches < (subscriber.threshold_inches || 6)
      [ [ resorts[subscriber.resort_id], inches ] ] + ranked.reject { |r, _| r.id == subscriber.resort_id }.select { |_, v| v >= 6 }.first(4)
    else
      top = ranked.select { |_, v| v >= 6 }.first(5)
      top if top.any? && top.first.last >= GENERAL_THRESHOLD
    end
  end
end
