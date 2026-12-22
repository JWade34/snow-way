class OgImagesController < ApplicationController
  def resort
    resort = Resort.includes(:snow_forecasts).find_by!(slug: params[:id])
    expires_in 6.hours, public: true
    send_data OgImage.new(ResortSummary.new(resort)).to_png, type: "image/png", disposition: "inline"
  end

  # Share card for a known non-resort page, e.g. /og/page.png?path=/getting-there/denver-to-vail
  def page
    png = OgCard.for_path(params[:path].to_s).to_png
    expires_in 12.hours, public: true
    send_data png, type: "image/png", disposition: "inline"
  end

  # Instagram graphics. /social/report.png is this week's snowiest resorts (live); add ?size=story for 1080x1920.
  def social
    format = SocialCard::FORMATS.key?(params[:size]&.to_sym) ? params[:size] : "post"
    expires_in 1.hour, public: true
    send_data SocialCard.new(params[:kind], format: format, tip: params[:slug], pass: params[:pass]).to_png, type: "image/png", disposition: "inline",
      filename: "snowway-#{[params[:kind], params[:slug], params[:pass].presence_in(SocialCard::PASSES.keys)].compact.join("-")}-#{format}.png"
  end

  # Link preview for /app: the pitch plus this week's live top three, so a texted link always shows real snow.
  def app
    png = Rails.cache.fetch([ "app_card", 3, Date.current ], expires_in: 1.day) { AppCard.new.to_png }
    expires_in 6.hours, public: true
    send_data png, type: "image/png", disposition: "inline"
  end

  # Fun images to send friends. /share/resorts/vail.png?size=story|square&d=20261129 (d keys the day's forecast, so
  # shared links show that day's number and caches turn over daily). Rendered once per resort, size and day.
  def share_resort
    resort = Resort.find_by!(slug: params[:id])
    size = share_size
    # Keyed on the forecast number too: forecasts update every 6 hours, so a day-only key froze the morning's number.
    inches = resort.projected_snowfall_7_day.round
    png = Rails.cache.fetch([ "share_card", "resort", resort.id, size, Date.current, inches ], expires_in: 1.day) { ShareCard.storm(resort, format: size).to_png }
    send_share(png, "snowway-#{resort.slug}-#{size}.png")
  end

  # The crew's powder pick this week. Anyone with the crew link can see the crew page, so the card is no more private.
  def share_crew
    crew = Crew.find_by!(token: params[:token])
    size = share_size
    png = Rails.cache.fetch([ "share_card", "crew", crew.id, crew.updated_at.to_i, crew.members.maximum(:updated_at).to_i, size, Date.current ], expires_in: 1.day) do
      ShareCard.crew(crew, crew.lead, format: size).to_png
    end
    send_share(png, "snowway-crew-#{size}.png")
  end

  # A trip's link preview (square, like crews). Keyed on who's in and the forecast, so a re-sent link shows today's news.
  def trip
    trip = Trip.includes(:resort, :rsvps, crew: :members).find_by!(token: params[:token])
    key = [ "share_card", "trip", 1, trip.id, trip.rsvps.maximum(:updated_at).to_i, trip.crew.members.maximum(:updated_at).to_i,
            (trip.forecast? ? trip.forecast_inches : nil), Date.current ]
    png = Rails.cache.fetch(key, expires_in: 1.day) { ShareCard.trip(trip).to_png }
    send_share(png, "snowway-trip.png")
  end

  private

  def share_size = ShareCard::FORMATS.key?(params[:size]&.to_sym) ? params[:size].to_sym : :story

  def send_share(png, filename)
    expires_in 1.hour, public: true
    send_data png, type: "image/png", disposition: "inline", filename: filename
  end
end
