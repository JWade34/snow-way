# The morning signup summary for Justin: new signups and where they came from, bots blocked, and anything about the
# email lists that needs him (a Resend free-plan limit coming up, Thursday emails that didn't go out).
# Sent only on mornings with something to say.
class SignupDigest
  RESEND_FREE_DAILY = 100

  attr_reader :since

  def initialize(since: 24.hours.ago)
    @since = since
  end

  def new_signups = active.where(created_at: since..).distinct.count(:email)
  def pages = active.where(created_at: since..).group(Arel.sql("COALESCE(page_path, source, 'unknown')")).count.sort_by { |_, n| -n }.first(6)
  def bots_blocked = SignupWatch.count("blocked")
  def welcome_cap_hours = SignupWatch.count("capped").positive?
  def active_total = active.distinct.count(:email)
  def weekly_list = active.where(weekly_report: true).distinct.count(:email)

  # Friday morning: Thursday report emails that never went out (still unmarked after the 1pm catch-up).
  def thursday_unsent
    return 0 unless Date.current.friday?
    thursday = Date.yesterday.in_time_zone("America/Denver").change(hour: 7)
    active.where(weekly_report: true, created_at: ...thursday).where("weekly_sent_at IS NULL OR weekly_sent_at < ?", thursday).distinct.count(:email)
  end

  def warnings
    list = []
    list << "Bots hit the signup form: #{bots_blocked} blocked in the last day (nothing saved or sent)." if bots_blocked >= SignupWatch::BLOCKED_ALERT_AT
    list << "The 30-an-hour welcome email cap was hit, so some new signups didn't get a welcome." if welcome_cap_hours
    if weekly_list >= RESEND_FREE_DAILY * 0.8
      list << "The Thursday list is #{weekly_list} people. Resend's free plan sends #{RESEND_FREE_DAILY} a day, so upgrade to Pro before Thursday if you haven't."
    end
    list << "#{thursday_unsent} people didn't get yesterday's Thursday report (Resend refused them all day). Check Resend." if thursday_unsent.positive?
    list
  end

  def worth_sending? = new_signups.positive? || bots_blocked.positive? || warnings.any?

  private

  def active = Subscriber.where(unsubscribed_at: nil)
end
