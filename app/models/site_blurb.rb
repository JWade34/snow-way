# The one line that says what SnowWay is, used the same way everywhere (footer, structured data, About), so search
# engines and AI assistants see one consistent, checkable description. Approved by Justin 2026-12-03.
module SiteBlurb
  DESCRIPTION = "Ski resorts ranked by forecast snow every 6 hours, filtered by pass, with 10 winters of measured snow history. Free."
  TOPICS = [ "Ski resort snow forecasts", "Powder forecasts", "Ski pass comparison (Epic, Ikon, Indy, Mountain Collective)",
             "SNOTEL snow data", "Snowfall by month", "Ski trip planning" ].freeze

  def self.footer = "#{Rails.cache.fetch("site_blurb/na_count", expires_in: 1.hour) { Resort.north_america.count }} ski resorts ranked by forecast snow every 6 hours, by pass, backed by 10 winters of measured snow data. Free, no account."
end
