# Receives navigator.sendBeacon pings for affiliate clicks. No cookies, no personal data: page, merchant, link label.
class TrackingController < ApplicationController
  skip_forgery_protection

  BOT = /bot|crawl|spider|slurp|headless|preview/i

  def affiliate
    page = params[:page].to_s
    href = params[:href].to_s
    if page.start_with?("/") && href.start_with?("http") && !request.user_agent.to_s.match?(BOT)
      AffiliateClick.create!(page_path: page.truncate(255, omission: ""), merchant: AffiliateClick.merchant_for(href), label: params[:label].to_s.squish.truncate(120).presence)
    end
    head :no_content
  end

  # Website taps on App Store links (the first step of the path into the app).
  def app_store
    page = params[:page].to_s
    AppStoreClick.create!(page_path: page.truncate(255, omission: "")) if page.start_with?("/") && !request.user_agent.to_s.match?(BOT)
    head :no_content
  end
end
