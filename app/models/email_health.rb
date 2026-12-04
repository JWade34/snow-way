# Admin "Email health" box: what SnowWay sent in the last 7 days (from the subscriber send marks), anything that
# didn't go out, and how Resend says the most recent SnowWay emails ended up (delivered, bounced, marked as spam).
class EmailHealth
  RESEND_FREE_DAILY = SignupDigest::RESEND_FREE_DAILY
  GAVE_UP_KEY = "email_gave_up"

  def self.record_gave_up!
    key = "#{GAVE_UP_KEY}:#{Date.current}"
    Rails.cache.write(key, Rails.cache.read(key).to_i + 1, expires_in: 10.days)
  end

  def since = 7.days.ago

  def sent
    {
      "Welcome emails" => Subscriber.where(welcomed_at: since..).count,
      "Thursday reports" => Subscriber.where(weekly_sent_at: since..).distinct.count(:email),
      "Powder alerts" => Subscriber.where(last_alerted_at: since..).count,
      "Follow-ups" => Subscriber.where(follow_up_sent_at: since..).count
    }
  end

  # Emails that failed 6 times and were dropped (SubscriberEmailJob), last 7 days.
  def gave_up = (0..6).sum { |i| Rails.cache.read("#{GAVE_UP_KEY}:#{Date.current - i}").to_i }

  def last_thursday
    d = Date.current
    d -= 1 until d.thursday?
    d.in_time_zone("America/Denver").change(hour: 7)
  end

  # People on the Thursday list who didn't get the most recent report (only meaningful after Thursday's 1pm catch-up).
  def thursday_unsent
    return nil if Time.current < last_thursday + 6.hours
    Subscriber.where(unsubscribed_at: nil, weekly_report: true, created_at: ...last_thursday)
      .where("weekly_sent_at IS NULL OR weekly_sent_at < ?", last_thursday).distinct.count(:email)
  end

  def weekly_list = Subscriber.where(unsubscribed_at: nil, weekly_report: true).distinct.count(:email)
  def near_free_cap? = weekly_list >= RESEND_FREE_DAILY * 0.8

  # { "delivered" => 41, "bounced" => 1, ... } for the most recent SnowWay emails Resend has, or an error string.
  def resend_events
    Rails.cache.fetch("email_health:resend_events", expires_in: 30.minutes) do
      next { error: "RESEND_API_KEY isn't set" } if ENV["RESEND_API_KEY"].blank?
      rows = Array(Resend::Emails.list(limit: 100)[:data]).map(&:with_indifferent_access).select { |e| e[:from].to_s.include?("snowway.app") }
      { events: rows.map { |e| e[:last_event].presence || "unknown" }.tally.sort_by { |_, n| -n }, count: rows.size,
        oldest: rows.map { |e| e[:created_at] }.min }
    rescue StandardError => e
      { error: e.message.to_s.truncate(160) }
    end
  end

  def problems(events = resend_events[:events].to_h)
    events.slice("bounced", "complained", "failed", "suppressed").sum { |_, n| n }
  end
end
