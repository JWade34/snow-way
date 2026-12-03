# Thursday "where it's snowing this week" email. Goes only to subscribers who agreed to it
# (weekly_report), once per email address per week, skipping weeks with no meaningful snow. Each email is marked sent
# only once Resend accepts it (SubscriberEmailJob); a catch-up run at 1pm (catch_up = true) resends anyone missed,
# without a second round of phone notifications.
class WeeklyReportJob < ApplicationJob
  queue_as :default

  MIN_TOP_INCHES = 3

  NEW_ENGLAND_PATH = "/new-england"

  def perform(catch_up = false)
    send_new_england
    totals = Resort.projected_totals.slice(*Resort.north_america.ids)
    resorts = Resort.where(id: totals.keys).index_by(&:id)
    ranked = totals.sort_by { |_, v| -v }.filter_map { |id, v| [ resorts[id], v ] if resorts[id] }.first(8)
    return if ranked.empty? || (ranked.first.last < MIN_TOP_INCHES && !AppLaunch.launch_week?)

    send_push(ranked) if ranked.first.last >= MIN_TOP_INCHES && !catch_up

    Subscriber.where(weekly_report: true, unsubscribed_at: nil)
      .where("weekly_sent_at IS NULL OR weekly_sent_at < ?", 6.days.ago)
      .where.not(email: new_england_emails)
      .order(:created_at).group_by(&:email).each_value do |rows|
        subscriber = rows.first
        mine = rows.filter_map { |r| r.resort && [ r.resort, totals[r.resort_id].to_f ] }.uniq
        SubscriberEmailJob.perform_later("weekly_report", rows.map(&:id), subscriber, ranked, mine)
      end
  end

  private

  # Thursday Powder Report as a phone notification, for devices that opted in. One per device.
  def send_push(ranked)
    return unless PushSubscription.enabled?
    top = ranked.first(3)
    title = "Powder Report: #{top.first[0].name} leads with #{top.first[1].round}\""
    body = top.drop(1).map { |r, v| "#{r.name} #{v.round}\"" }.join(", ").presence || "See where it's snowing this week."
    PushSubscription.where(weekly: true).select("MIN(id) AS id").group(:endpoint).map(&:id).each do |id|
      PushDeliveryJob.perform_later(id, title:, body:, tag: "weekly", subtitle: "Next 7 days", category: "POWDER_ALERT", level: "active", relevance: 0.5,
                                    url: "/powder-report?utm_source=push&utm_medium=notification&utm_campaign=weekly")
    end
  end

  # People who signed up on /new-england get the New England forecast every Thursday instead of the
  # national report, even in a dry week: the Globe column runs every week and so does this.
  def send_new_england
    due.where(email: new_england_emails).order(:created_at).group_by(&:email).each_value do |rows|
      SubscriberEmailJob.perform_later("new_england_report", rows.map(&:id), rows.first)
    end
  end

  def due
    Subscriber.where(weekly_report: true, unsubscribed_at: nil).where("weekly_sent_at IS NULL OR weekly_sent_at < ?", 6.days.ago)
  end

  def new_england_emails
    Subscriber.where(page_path: NEW_ENGLAND_PATH).select(:email)
  end
end
