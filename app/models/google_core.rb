# The pages Google may index (db/google_core_pages.yml). Everything else gets a googlebot-only noindex, so Bing and
# the AI engines keep the whole site while Google judges us on our best ~300 pages. docs/growth/google-recovery-2026-12.md
module GoogleCore
  def self.paths
    @paths ||= Array(YAML.load_file(Rails.root.join("db/google_core_pages.yml"))["paths"]).to_set
  end

  def self.include?(path) = paths.include?(path)
end
