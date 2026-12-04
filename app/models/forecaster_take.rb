# A local forecaster's short take, shown on resort pages and regional weekend pages (partner program, 12/2026).
# Justin pastes each one in /admin/forecasters with the forecaster's OK. Region keys match WeekendForecast::REGIONS;
# resort_slugs covers places outside those regions (Mammoth, Jackson Hole). Takes older than FRESH_DAYS stop showing.
class ForecasterTake < ApplicationRecord
  FRESH_DAYS = 10
  MAX_BODY = 500

  validates :forecaster_name, :url, :body, :posted_on, presence: true
  validates :body, length: { maximum: MAX_BODY }
  validates :url, format: { with: %r{\Ahttps?://\S+\z}, message: "must start with http:// or https://" }
  validates :region, inclusion: { in: WeekendForecast::REGIONS.keys }, allow_blank: true
  validate :has_a_place

  scope :current, ->(today = Date.current) { where(published: true, posted_on: (today - FRESH_DAYS)..today).order(posted_on: :desc, id: :desc) }

  def self.region_options = WeekendForecast::REGIONS.map { |key, (name, _, _)| [ name.delete_prefix("the "), key ] }

  def slugs = resort_slugs.to_s.split(/[\s,]+/).map(&:strip).compact_blank

  def covers?(resort)
    slugs.include?(resort.slug) || (region.present? && WeekendForecast::REGIONS.fetch(region)[2].call(resort))
  end

  # The newest current take for a resort page, if any.
  def self.for_resort(resort) = current.find { |t| t.covers?(resort) }

  # The newest current take for a regional weekend page.
  def self.for_region(key) = key.present? ? current.find_by(region: key) : nil

  # "Mad River Glen Weather" if there's an outlet, else the forecaster's name.
  def source = outlet_name.presence || forecaster_name

  private

  def has_a_place
    errors.add(:base, "Pick a region or list at least one resort") if region.blank? && slugs.empty?
  end
end
