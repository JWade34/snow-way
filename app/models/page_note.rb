# A unique, hand-written and sourced section for one page (db/page_notes/*.yml, keyed by path).
# Shown near the top of template pages so each one says something only it says. See docs/growth/google-recovery-2026-12.md.
class PageNote
  DIR = Rails.root.join("db/page_notes")
  Source = Data.define(:name, :url)
  WRITTEN_ON = Date.new(2026, 12, 22) # first batch; an entry's own "updated: YYYY-MM-DD" wins

  attr_reader :path, :heading, :paragraphs, :sources, :updated_on

  def initialize(path, h)
    @path = path
    @heading = h["heading"].to_s.strip
    @updated_on = (Date.parse(h["updated"].to_s) rescue nil) || WRITTEN_ON
    @paragraphs = h["body"].to_s.split(/\n\s*\n/).map(&:squish).reject(&:blank?)
    @sources = Array(h["sources"]).filter_map { |s| Source.new(name: s["name"].to_s, url: s["url"].to_s) if s["url"].to_s.start_with?("https://", "http://") }
  end

  def self.all
    @all = nil if Rails.env.development?
    @all ||= Dir[DIR.join("*.yml")].sort.each_with_object({}) do |file, h|
      (YAML.load_file(file) || {}).each { |path, data| h[path] = new(path, data) if data.is_a?(Hash) && data["body"].present? }
    end
  end

  def self.for(path) = all[path.to_s.chomp("/").presence || "/"]

  # The note's date, for a sitemap lastmod: the later of it and the page's own change date.
  def self.lastmod(path, other = nil) = [ self.for(path)&.updated_on, other ].compact.max

  def words = paragraphs.sum { |p| p.split.size }
end
