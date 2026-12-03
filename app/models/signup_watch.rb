# Keeps hourly counts of blocked bot signups and welcome-cap hits (in Rails.cache) so Justin hears about an attack
# from SnowWay, not from Resend's quota email (12/2). Emails him the first time in an hour that bots pass
# BLOCKED_ALERT_AT or the welcome cap is hit, and feeds the daily signup summary.
module SignupWatch
  BLOCKED_ALERT_AT = 20
  KEEP = 3.days

  module_function

  def blocked!
    alert(:bots, BLOCKED_ALERT_AT) if bump("blocked") == BLOCKED_ALERT_AT
  end

  def welcome_capped!
    alert(:welcome_cap, Subscriber::WELCOMES_PER_HOUR) if bump("capped") == 1
  end

  # Total for the last `hours` whole hours, this one included.
  def count(kind, hours: 24)
    (0...hours).sum { |i| Rails.cache.read(key(kind, i.hours.ago)).to_i }
  end

  def bump(kind)
    k = key(kind)
    Rails.cache.increment(k, 1, expires_in: KEEP) || Rails.cache.read(k).to_i
  end

  def key(kind, at = Time.current) = "signup_watch:#{kind}:#{at.utc.strftime("%Y%m%d%H")}"

  def alert(kind, number)
    Rails.logger.warn("[signup] alert: #{kind} #{number} this hour")
    GrowthMailer.signup_alert(kind.to_s, number).deliver_later
  end
end
