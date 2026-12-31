# The day a page's own writing or facts last changed. Used for the visible "Updated" date, JSON-LD dateModified and the
# sitemap lastmod, so all three agree. Never use Date.current for an article: Google lists changing dates "to make them
# seem fresh" as a warning sign (developers.google.com/search/docs/fundamentals/creating-helpful-content).
# Live snow numbers carry their own "Forecast updated" time (shared/_byline, forecast: true).
# Changed the copy or facts on one of these pages? Bump its date here, or "updated:" on its PageNote.
module ContentDate
  module_function

  PAGES = {
    "/ikon-vs-epic" => Date.new(2026, 12, 11),
    "/best-ski-resorts-for-christmas" => Date.new(2026, 12, 5)
  }.freeze

  # First match wins. Dates are the last real content change to each group (git history, checked 2026-12-24).
  GROUPS = [
    [ %r{\A/compare/}, Date.new(2026, 12, 14) ],
    [ %r{\A/best-places-to-ski-in-}, Date.new(2026, 12, 22) ],
    [ %r{\A/resorts/[^/]+/(best-time-to-ski|where-to-stay)\z}, SitePages::RESORT_SUBPAGES_CHANGED_ON ],
    [ %r{\A/getting-there/}, Date.new(2026, 11, 8) ],
    [ %r{\A/things-to-do-in-}, Date.new(2026, 12, 16) ],
    [ %r{\A/(closest-ski-resorts?-to|ski-resorts-near)-}, Date.new(2026, 12, 13) ]
  ].freeze

  DEFAULT = Date.new(2026, 11, 8)

  def for(path)
    path = path.to_s.chomp("/")
    PageNote.lastmod(path, known(path)) || DEFAULT
  end

  # The recorded date without the default, for the sitemap: no known date means no lastmod.
  def known(path) = PAGES[path] || GROUPS.find { |pattern, _| pattern.match?(path) }&.last
end
