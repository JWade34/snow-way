class SubscriberMailer < ApplicationMailer
  helper ApplicationHelper, ResortsHelper

  # Sent on signup; includes the download link when a PDF was requested.
  def welcome(subscriber, magnet = nil)
    @subscriber = subscriber
    @magnet = LeadMagnetsController::MAGNETS[magnet] && magnet
    @download_url = download_url(@magnet, subscriber) if @magnet
    unsubscribe_headers
    mail to: subscriber.email, subject: @magnet ? "Your #{LeadMagnetsController::MAGNETS[@magnet][:label]} is here ❄️" : "You're on the SnowWay powder alert list ❄️"
  end

  # Once, a few days after signup (FollowUpEmailJob): when to go and where to stay for their resort (or the best places
  # to ski this month), then the app and crews. Approved by Justin 12/2/2026.
  def follow_up(subscriber)
    @subscriber = subscriber
    @resort = subscriber.resort
    @month = SkiMonth.current
    @utm = "utm_source=email&utm_medium=follow_up&utm_campaign=follow-up"
    unsubscribe_headers
    mail to: subscriber.email, subject: @resort ? "When to ski #{@resort.name}" : "Where to ski this month"
  end

  # One-time welcome from Justin to people who signed up before 12/3/2026 (when the forms started saying "plus
  # occasional tips and deals"): who he is, what they'll get (tips and deals included), and a few links. Rewritten 12/4
  # at Justin's ask to read as a welcome, with the opt-out in the footer. Sent once (HeadsUpEmail), from the admin
  # Subscribers page or `bin/rails email:heads_up CONFIRM=yes`, after Justin approves the wording.
  def heads_up(subscriber)
    @subscriber = subscriber
    unsubscribe_headers
    mail to: subscriber.email, subject: "Welcome to SnowWay, from Justin"
  end

  # alerts: [[resort, inches_next_3_days], ...] — first entry is the headline.
  def powder_alert(subscriber, alerts)
    @subscriber = subscriber
    @alerts = alerts
    resort, inches = alerts.first
    @utm = "utm_source=email&utm_medium=powder_alert&utm_campaign=storm_trip"
    @trip = StormTrip.new(resort, utm: @utm)
    unsubscribe_headers
    mail to: subscriber.email, subject: "❄️ Storm alert: #{resort.name} forecast #{inches.round}\" in the next 3 days"
  end

  # ranked: [[resort, inches_next_7_days], ...] North America's leaders; mine: the subscriber's own resorts.
  def weekly_report(subscriber, ranked, mine = [])
    @subscriber = subscriber
    @ranked = ranked
    @mine = mine
    @month = SkiMonth.current
    # Their own mountain if it's getting a storm, else the week's leader.
    @trip = StormTrip.pick(mine + ranked, utm: "utm_source=email&utm_medium=weekly_report&utm_campaign=storm_trip")
    resort, inches = ranked.first
    unsubscribe_headers
    subject = "Where it's snowing this week: #{resort.name} leads with #{inches.round}\""
    if AppLaunch.launch_week?
      subject = inches >= WeeklyReportJob::MIN_TOP_INCHES ? "The SnowWay app is out. Plus #{resort.name} leads with #{inches.round}\"" : "The SnowWay app is out (free)"
    end
    mail to: subscriber.email, subject:
  end

  # Thursday New England forecast for people who signed up on /new-england (Boston Globe readers).
  def new_england_report(subscriber)
    @subscriber = subscriber
    @report = report = NewEnglandReport.new
    lead = report.leader
    unsubscribe_headers
    subject = lead && lead.week > 0 ? "New England ski forecast: #{lead.resort.name} leads with #{lead.week.round(1)}\"" : "New England ski forecast for #{Date.current.strftime("%B %-d")}"
    mail to: subscriber.email, subject: subject
  end

  private

  def unsubscribe_headers
    @unsubscribe_url = unsubscribe_url(@subscriber.token)
    headers["List-Unsubscribe"] = "<#{@unsubscribe_url}>"
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"
  end

  def download_url(magnet, subscriber)
    magnet == "powder-calendar" ? powder_calendar_download_url(subscriber.token) : lead_magnet_download_url(magnet, subscriber.token)
  end
end
