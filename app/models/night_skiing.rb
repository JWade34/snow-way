# Which resorts run night skiing (db/night_skiing.yml): nights, hours, lit terrain and night ticket prices from each
# resort's own site. true/false/nil per resort; only true shows on the pages. research_notes is never shown.
class NightSkiing
  FILE = Rails.root.join("db/night_skiing.yml")
  STATE_PAGE_MIN = 1
  Entry = Data.define(:resort, :info)

  def self.data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? (YAML.load_file(FILE)["resorts"] || {}) : {}
  end

  def self.slugs = data.select { |_, d| d["night_skiing"] == true }.keys
  def self.info(resort) = (d = data[resort.slug]) && d["night_skiing"] == true ? d : nil
  def self.checked_on = data.values.filter_map { |d| d["checked_on"].presence && Date.parse(d["checked_on"].to_s) }.max || Date.current

  def self.all
    resorts = Resort.where(slug: slugs).order(:name)
    resorts.map { |r| Entry.new(r, data[r.slug]) }
  end

  def self.states = all.group_by { |e| e.resort.state_province }.select { |_, l| l.size >= STATE_PAGE_MIN }.sort_by { |s, l| [ -l.size, s ] }.to_h
  def self.state_slug(state) = state.parameterize
  def self.find_state(slug) = states.find { |s, _| state_slug(s) == slug } || raise(ActiveRecord::RecordNotFound)
  # Resorts in a state whose 2026-27 night hours we couldn't confirm (blocked site or hours not posted).
  def self.unconfirmed_in(state) = Resort.where(state_province: state, slug: data.select { |_, d| d["night_skiing"].nil? }.keys).order(:name).to_a

  def self.checked_count = data.count { |_, d| !d["night_skiing"].nil? }

  def self.line(info)
    [ info["nights"], info["hours"] ].compact.join(", ").presence
  end
end
