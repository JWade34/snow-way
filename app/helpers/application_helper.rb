module ApplicationHelper
  # The app's sky for a week of snow: a storm, snowing, or a bluebird week.
  def sky_mood(week_inches)
    week = week_inches.to_f
    week >= 12 ? "storm" : week >= 1 ? "snowing" : "bluebird"
  end
# A resort name with the app's favorite star glued to its last word, so the star never wraps onto a line of its own.
# On the website it's just the name.
def name_with_star(resort)
  return resort.name unless native_app?
  *head, last = resort.name.split(" ")
  safe_join([ (head.join(" ") + " " if head.any?), tag.span(safe_join([ last, render("shared/fav_star", resort: resort) ]), class: "whitespace-nowrap") ].compact)
end

  SITE_URL = "https://snowway.app".freeze

  def absolute_url(path)
    "#{SITE_URL}#{path}"
  end

  # Renders a JSON-LD script tag. to_json escapes <, >, & so data can't break out of the tag.
  def json_ld(data)
    tag.script(data.to_json.html_safe, type: "application/ld+json")
  end

  def faq_schema(faqs)
    return if faqs.blank?

    {
      "@type" => "FAQPage",
      "mainEntity" => faqs.map do |faq|
        { "@type" => "Question", "name" => faq[:question], "acceptedAnswer" => { "@type" => "Answer", "text" => faq[:answer] } }
      end
    }
  end

  # [["Ski Resorts", "/ski-resorts"], ["Colorado", nil]] — last item is the current page.
  def breadcrumb_schema(crumbs)
    {
      "@type" => "BreadcrumbList",
      "itemListElement" => ([ [ "SnowWay", "/" ] ] + crumbs).each_with_index.map do |(name, path), i|
        { "@type" => "ListItem", "position" => i + 1, "name" => name, "item" => (absolute_url(path) if path) }.compact
      end
    }
  end

  # First candidate that fits Google's ~70-character title display; the last one is used regardless.
  AUTHOR_URL = "https://snowway.app/authors/justin-mckelvey".freeze
  AUTHOR_SAME_AS = [ "https://justinmckelvey.com", "https://www.linkedin.com/in/justinmckelvey", "https://x.com/justinmckelvey",
                     "https://instagram.com/justinmckelvey", "https://youtube.com/@justinmckelvey" ].freeze

  # The one Person object every article, guide, and report points to.
  def author_schema
    { "@type" => "Person", "@id" => "https://justinmckelvey.com/#person", "name" => "Justin McKelvey", "url" => AUTHOR_URL }
  end

  def fit_title(*candidates)
    candidates.find { |t| t.length <= 70 } || candidates.last
  end

  def squish_text(text)
    text.squish
  end

  def inches(value)
    "#{value.to_f.round(1)}\""
  end

  # A "48h" table cell from Resort.recent_totals: a dash for resorts with no snow station, which get no number there.
  def recent_cell(recent, resort)
    recent.key?(resort.id) ? inches(recent[resort.id]) : "–"
  end

  def updated_label(time)
    return unless time
    tag.time(time.in_time_zone("America/Denver").strftime("%b %-d, %Y at %-l:%M %p MT"), datetime: time.iso8601)
  end

  # Bike guides link to the /bike-parks section. Plain text if that route isn't there, so they never link to a 404.
  def bike_parks_live?
    return @bike_parks_live unless @bike_parks_live.nil?
    @bike_parks_live = begin
      Rails.application.routes.recognize_path("/bike-parks").present?
    rescue ActionController::RoutingError
      false
    end
  end

  def bike_parks_link(text, **opts)
    bike_parks_live? ? link_to(text, "/bike-parks", **opts) : text
  end

  # Opens the iPhone app on your own crew spot (CrewsController#claim via the app's snowway:// link). Good for 1 hour.
  def crew_claim_link(crew, member)
    key = Rails.application.message_verifier(:crew_claim).generate(member.id, purpose: crew.token, expires_in: 1.hour)
    "snowway://crew/#{crew.token}/claim?key=#{CGI.escape(key)}" # the app's own link: iOS won't leave Safari for a same-site link
  end
end
