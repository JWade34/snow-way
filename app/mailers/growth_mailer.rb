class GrowthMailer < ApplicationMailer
  # Affiliate programs Justin has applied to. Each drops off the Monday reminder once its
  # env var is set on Railway (i.e. approved and wired in). Add new applications here.
  PENDING_AFFILIATES = [
    { name: "REI (Impact)", env: "REI_IMPACT_LINK", url: "https://app.impact.com" },
    { name: "AvantLink (evo, Backcountry, other shops)", env: "AVANTLINK_WEBSITE_ID", url: "https://classic.avantlink.com" }
  ].freeze

  def self.pending_affiliates
    PENDING_AFFILIATES.reject { |a| ENV[a[:env]].present? }
  end

  # From the /sponsor form. Reply goes straight to the person asking.
  def sponsor_inquiry(inquiry)
    @inquiry = inquiry
    mail to: ENV.fetch("REPORT_EMAIL", "justin@superdupr.com"), reply_to: inquiry["email"],
         subject: "SnowWay sponsor inquiry: #{[ inquiry["company"].presence, inquiry["name"] ].compact.join(", ")}"
  end

  def weekly(report = GrowthReport.last_week)
    @report = report
    @totals = report.totals
    @prev = report.previous_totals
    @pages = report.pages
    mail to: ENV.fetch("REPORT_EMAIL", "justin@superdupr.com"),
         subject: "SnowWay week of #{report.range.first.strftime("%b %-d")}: #{@totals[:clicks]} search clicks, #{@totals[:signups]} signups, #{@totals[:affiliate_clicks]} affiliate clicks"
  end

  # Thursday: a ready-to-paste Reddit post built from this week's powder report. Justin posts it by hand
  # (automated promo posting breaks Reddit's rules and can get snowway.app banned sitewide).
  def thursday_post(data = PowderReport.build_data)
    @data = data
    @top = data["top"].first(5)
    leaders = data["top"].group_by { |r| r["region"] }.max_by { |_, rs| rs.size }
    @region, @region_rows = leaders&.first, leaders&.last.to_a
    lead = @top.first
    mail to: ENV.fetch("REPORT_EMAIL", "justin@superdupr.com"),
         subject: lead && lead["inches"].to_f > 0 ? "Reddit post ready: #{lead["name"]} leads with #{lead["inches"].round}\"" : "Reddit post: quiet snow week"
  end

  # The moment bots pile up or the welcome cap trips (SignupWatch), so Justin hears it from SnowWay first.
  def signup_alert(kind, number)
    @kind, @number = kind, number
    mail to: ENV.fetch("REPORT_EMAIL", "justin@superdupr.com"),
         subject: kind == "bots" ? "SnowWay: #{number}+ bot signups blocked this hour" : "SnowWay: welcome email cap hit (#{number} this hour)"
  end

  # Morning signup summary (SignupDigestJob). Only sent when there's something in it.
  def signup_digest(digest = SignupDigest.new)
    @digest = digest
    mail to: ENV.fetch("REPORT_EMAIL", "justin@superdupr.com"),
         subject: "SnowWay signups: #{digest.new_signups} new#{", #{digest.bots_blocked} bots blocked" if digest.bots_blocked.positive?}#{" (needs a look)" if digest.warnings.any?}"
  end
end
