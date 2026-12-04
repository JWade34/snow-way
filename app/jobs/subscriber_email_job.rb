# Sends one Thursday report or powder alert and only then marks those subscriber rows as sent. Before 12/3 the rows
# were marked when the email was queued, so a send Resend refused (daily quota, rate limit, outage) was silently
# skipped. Now a refused send retries with backoff, and if it still fails the row stays unmarked so the next run
# (the Thursday 1pm catch-up, or the next forecast refresh for alerts) picks it up.
class SubscriberEmailJob < ApplicationJob
  queue_as :default

  MARKS = { "weekly_report" => :weekly_sent_at, "new_england_report" => :weekly_sent_at, "powder_alert" => :last_alerted_at,
            "follow_up" => :follow_up_sent_at }.freeze

  retry_on StandardError, wait: :polynomially_longer, attempts: 6 do |job, error|
    Rails.logger.error("[email] #{job.arguments.first} to subscriber(s) #{job.arguments.second.inspect} gave up: #{error.class}: #{error.message}")
    EmailHealth.record_gave_up!
  end

  def perform(kind, ids, *args)
    column = MARKS.fetch(kind)
    SubscriberMailer.public_send(kind, *args).deliver_now
    Subscriber.where(id: ids).update_all(column => Time.current)
  end
end
