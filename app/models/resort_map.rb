# Each resort's lifts and named runs from OpenStreetMap, one JSON file per resort in db/resort_maps
# (built by script/resort_maps.py from OpenSkiMap's export; see db/resort_maps/_matches.txt for how each was matched).
module ResortMap
  DIR = Rails.root.join("db/resort_maps")

  def self.file(slug)
    return unless slug.to_s.match?(/\A[a-z0-9-]+\z/)
    path = DIR.join("#{slug}.json")
    path if path.file?
  end
end
