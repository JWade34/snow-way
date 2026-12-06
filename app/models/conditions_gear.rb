# Gear matched to this week's forecast at a resort: a storm, a cold week, or a bright dry one. One source for the
# resort page's gear section and the app's gear sheet, so both always suggest the same things.
class ConditionsGear
  Set = Struct.new(:title, :items, :guide_label, :guide_slug, keyword_init: true) # items: [[label, search query], ...]

  attr_reader :summary

  def initialize(summary)
    @summary = summary
  end

  def resort = summary.resort
  def lows = @lows ||= summary.forecasts.filter_map(&:temp_low_f)
  def coldest = lows.min
  def cold? = (coldest && coldest <= 10) || (summary.conditions? && resort.current_temp_f.to_i <= 15)
  def storm? = summary.total >= 6

  def sets
    list = []
    if storm?
      list << Set.new(title: "Storm coming: gear for a powder week",
                      items: [ [ "powder skis", "powder skis" ], [ "low-light goggle lenses", "low light ski goggles" ], [ "waterproof ski jackets", "waterproof ski jacket" ] ],
                      guide_label: "How to ski powder", guide_slug: "how-to-ski-powder")
    end
    if cold?
      list << Set.new(title: "Cold week: stay warm",
                      items: [ [ "heated gloves", "heated ski gloves" ], [ "hand warmers", "hand warmers" ], [ "balaclavas", "ski balaclava" ], [ "merino base layers", "merino base layer" ] ],
                      guide_label: "What to wear skiing", guide_slug: "what-to-wear-skiing")
    end
    if list.empty?
      list << Set.new(title: "Dry, bright week: dial in your kit",
                      items: [ [ "goggles for bright days", "ski goggles" ], [ "lightweight shell jackets", "ski shell jacket" ], [ "ski socks", "ski socks" ] ],
                      guide_label: "How to choose ski goggles", guide_slug: "best-ski-goggles")
    end
    list
  end
end
