# /esquiar-desde-mexico: nonstop flights from Mexico to ski gateways (db/mexico_flights.yml) and the snow this week
# near each gateway (SkiHub drive times, live forecasts).
module MexicoSki
  FILE = Rails.root.join("db/mexico_flights.yml")
  # Gateway airport => [SkiHub slug, Spanish region name]
  GATEWAYS = {
    "DEN" => [ "denver", "Colorado" ],
    "SLC" => [ "salt-lake-city", "Utah" ],
    "RNO" => [ "reno-lake-tahoe", "Lake Tahoe" ],
    "YVR" => [ "vancouver", "Whistler (Canadá)" ],
    "YYC" => [ "calgary", "Banff (Canadá)" ]
  }.freeze
  ORIGINS = %w[MEX GDL MTY QRO CUU BJX CUN PVR].freeze

  module_function

  def data
    @data = nil if Rails.env.development?
    @data ||= YAML.load_file(FILE)
  end

  def checked_on = Date.parse(data["checked_on"].to_s)
  def routes = data["routes"]
  def airport(code) = data["airports"].fetch(code, code)
  def by_origin = routes.group_by { |r| r["from"] }.sort_by { |o, _| ORIGINS.index(o) || 99 }
  def to(gateway) = routes.select { |r| r["to"] == gateway }
  def hub(gateway) = SkiHub.all.find { |h| h.slug == GATEWAYS.dig(gateway, 0) }
  def region(gateway) = GATEWAYS.dig(gateway, 1)
  def source_name(url) = URI(url).host.delete_prefix("www.")
end
