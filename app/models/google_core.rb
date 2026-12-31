# The pages Google may index (db/google_core_pages.yml). Everything else gets a googlebot-only noindex, so Bing and
# the AI engines keep the whole site while Google judges us on our best ~300 pages. docs/growth/google-recovery-2026-12.md
module GoogleCore
  def self.paths
    @paths ||= Array(YAML.load_file(Rails.root.join("db/google_core_pages.yml"))["paths"]).to_set
  end

  def self.include?(path) = paths.include?(path)

  # Every page in the full sitemap (/sitemap-all.xml), so this list can't drift from what we publish.
  def self.all_paths
    xml = ApplicationController.render(template: "sitemaps/index", formats: [ :xml ], layout: false, assigns: SitemapsController.data)
    xml.scan(%r{<loc>https://snowway\.app([^<]*)</loc>}).map { |(path)| path.presence || "/" }.uniq
  end

  # The pages Google is asked to drop.
  def self.hidden_paths = all_paths.reject { |path| include?(path) }
end
