# Ski and snow apps compared on /best-ski-apps and /snowway-vs-<app>, from db/ski_apps.yml. Every fact about another
# app comes from its own site or App Store listing (sources per app); research_notes is never shown.
class SkiApp
  FILE = Rails.root.join("db/ski_apps.yml")
  COMPARE = %w[opensnow onthesnow].freeze # apps with their own "SnowWay vs" page

  attr_reader :slug, :data

  def self.data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? (YAML.load_file(FILE, permitted_classes: [ Date ]) || {}) : {}
  end

  def self.all = (data["apps"] || {}).map { |slug, d| new(slug, d) }
  def self.find(slug) = all.find { |a| a.slug == slug } || raise(ActiveRecord::RecordNotFound)
  def self.snowway = all.find { |a| a.slug == "snowway" }
  def self.others = all.reject { |a| a.slug == "snowway" }
  def self.comparable = all.select { |a| COMPARE.include?(a.slug) }
  def self.checked_on = (d = data["checked_on"]).present? ? Date.parse(d.to_s) : Date.current

  def initialize(slug, data)
    @slug, @data = slug, data
  end

  %w[name url best_at best_for price_short free_tier paid_plan alerts coverage].each { |k| define_method(k) { data[k].presence } }
  def sources = Array(data["sources"]).compact_blank.uniq
  def store = data["app_store"] || {}
  def rating = store["rating"].presence&.to_f
  def ratings_count = store["ratings_count"].presence&.to_i
  def store_url = store["url"].presence
  def compare_path = "/snowway-vs-#{slug}"
  def snowway? = slug == "snowway"

  def rating_text
    return nil unless rating && ratings_count.to_i.positive?
    "#{format("%.1f", rating)} stars from #{ActiveSupport::NumberHelper.number_to_delimited(ratings_count)} ratings"
  end
end
