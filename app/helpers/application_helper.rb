module ApplicationHelper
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
      "itemListElement" => ([ [ "Snow Way", "/" ] ] + crumbs).each_with_index.map do |(name, path), i|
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
end
