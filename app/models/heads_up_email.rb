# One-time heads-up before the first promo email (SubscriberMailer#heads_up): goes to people who signed up before the
# forms said "plus occasional tips and deals" (12/3/2026). Each address gets it once. Sent from the admin Subscribers
# page (button) or `bin/rails email:heads_up CONFIRM=yes`, only after Justin approves the wording.
module HeadsUpEmail
  CUTOFF = Time.find_zone("America/Denver").parse("2026-12-03 23:00")

  module_function

  def people = Subscriber.where(unsubscribed_at: nil, created_at: ...CUTOFF).order(:created_at).to_a.uniq { |s| s.email.downcase }
  def sent_emails = Subscriber.where.not(heads_up_sent_at: nil).pluck(:email).map(&:downcase).to_set
  def pending = (sent = sent_emails) && people.reject { |s| sent.include?(s.email.downcase) }

  def deliver!
    list = pending
    list.each_with_index do |s, i|
      SubscriberMailer.heads_up(s).deliver_later(wait: (i * 2).seconds)
      Subscriber.where("LOWER(email) = ?", s.email.downcase).update_all(heads_up_sent_at: Time.current)
    end
    list.size
  end
end
