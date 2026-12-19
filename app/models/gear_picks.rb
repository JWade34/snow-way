# Short lists of Amazon searches for the gear strip, matched to the page. Every click starts Amazon's 24-hour
# window, so anything the reader buys that day earns a commission, not just the item we showed.
module GearPicks
  Pick = Struct.new(:heading, :items, :guide, :browse, keyword_init: true) # items: [[label, query]], guide: [label, slug], browse: [label, query]

  WINTER = Pick.new(heading: "Ski day essentials",
                    items: [ [ "Hand warmers", "hand warmers" ], [ "Ski socks", "ski socks" ], [ "Ski goggles", "ski goggles" ], [ "Merino base layers", "merino base layer" ] ],
                    guide: [ "What to wear skiing", "what-to-wear-skiing" ])
  LEARN = Pick.new(heading: "Beginner kit that helps",
                   items: [ [ "Ski goggles", "ski goggles" ], [ "Ski helmets", "ski helmet mips" ], [ "Ski socks", "ski socks" ], [ "Waterproof gloves", "waterproof ski gloves" ] ],
                   guide: [ "What to wear skiing", "what-to-wear-skiing" ])
  KIDS = Pick.new(heading: "Kids' ski gear",
                  items: [ [ "Kids' ski gloves", "kids ski gloves" ], [ "Kids' goggles", "kids ski goggles" ], [ "Kids' helmets", "kids ski helmet" ], [ "Hand warmers", "hand warmers" ] ],
                  guide: [ "Kids' ski gear guide", "kids-ski-gear" ])
  TRAVEL = Pick.new(heading: "Pack for the trip",
                    items: [ [ "Ski boot bags", "ski boot bag" ], [ "Ski travel bags", "ski travel bag" ], [ "Hand warmers", "hand warmers" ], [ "Ski socks", "ski socks" ] ],
                    guide: [ "Ski trip packing list", "ski-trip-packing-list" ])
  POWDER = Pick.new(heading: "Gear for powder days",
                    items: [ [ "Powder skis", "powder skis" ], [ "Low-light goggle lenses", "low light ski goggles" ], [ "Neck gaiters", "ski neck gaiter" ], [ "Waterproof jackets", "waterproof ski jacket" ] ],
                    guide: [ "How to ski powder", "how-to-ski-powder" ])
  BACKCOUNTRY = Pick.new(heading: "Backcountry basics",
                         items: [ [ "Avalanche beacons", "avalanche beacon" ], [ "Avalanche shovels", "avalanche shovel" ], [ "Avalanche probes", "avalanche probe" ], [ "Climbing skins", "ski climbing skins" ] ],
                         guide: [ "Avalanche safety gear", "avalanche-safety-gear" ])
  SNOWMOBILE = Pick.new(heading: "Stay warm on a sled",
                        items: [ [ "Heated gloves", "heated gloves" ], [ "Balaclavas", "balaclava" ], [ "Snow goggles", "snowmobile goggles" ], [ "Hand warmers", "hand warmers" ] ],
                        guide: [ "Best heated gloves", "best-heated-gloves" ])
  NORDIC = Pick.new(heading: "Cross-country ski kit",
                    items: [ [ "Cross-country ski gloves", "cross country ski gloves" ], [ "Merino base layers", "merino base layer" ], [ "Wool hats", "wool beanie" ], [ "Hand warmers", "hand warmers" ] ],
                    guide: [ "Best base layers", "best-base-layer-for-skiing" ])

  # Through Dec 21 (about the last day Amazon ships in time for Christmas) the general rows sell gifts instead.
  GIFTS = Pick.new(heading: "Last-minute ski gifts",
                   items: [ [ "Heated socks", "heated socks" ], [ "Rechargeable hand warmers", "rechargeable hand warmers" ], [ "Ski goggles", "ski goggles" ], [ "Ski stocking stuffers", "ski stocking stuffers" ] ],
                   guide: [ "Gifts for skiers", "gifts-for-skiers" ])
  GIFT_SEASON = [ 11, 20 ]..[ 12, 21 ] # [month, day], inclusive

  # Named reviewer picks: the format that earns. Search-term rows got 0 clicks from 12/10 to 12/19 on home, months,
  # powder report and where-is-it-snowing, while the heated socks guide (named picks with a reason) got 34 from 70 views.
  # Each "why" comes from the cited guide: best-heated-socks (Outdoor Life) and best-hand-warmers (GearJunkie).
  WARM_ITEMS = [
    [ "ActionHeat AA heated socks", "actionheat aa heated socks", "Outdoor Life's best-value heated sock, about $50" ],
    [ "Ignik hand warmers", "ignik hand warmers", "GearJunkie's top hand warmer, 10+ hours of heat" ],
    [ "OCOOPA UT3 PRO", "ocoopa ut3 pro hand warmer", "GearJunkie's rechargeable pick, up to 15 hours" ]
  ].freeze
  # A quiet "see more" link: says plainly it goes to Amazon (Justin 12/19: subtle, never tricky).
  BROWSE = [ "See more ski gear on Amazon", "ski accessories" ].freeze
  WARM = Pick.new(heading: "Cold on the lift? Reviewers' picks", items: WARM_ITEMS, guide: [ "All heated sock picks", "best-heated-socks" ], browse: BROWSE)
  WARM_GIFTS = Pick.new(heading: "Last-minute gifts reviewers like", items: WARM_ITEMS, guide: [ "More gifts for skiers", "gifts-for-skiers" ], browse: BROWSE)

  GUIDES = {
    LEARN => %w[how-to-ski how-to-snowboard how-to-ski-moguls how-to-stop-on-skis how-to-carve-on-a-snowboard ski-lessons-for-adults
                ski-trail-ratings ski-terms goofy-vs-regular freestyle-vs-freeride-snowboarding camber-vs-rocker skiing-vs-snowboarding rent-or-buy-ski-gear],
    KIDS => %w[family-ski-trip skiing-with-kids best-family-ski-resorts colorado-ski-resorts-for-families utah-ski-resorts-for-families
               california-ski-resorts-for-families vermont-ski-resorts-for-families snow-tubing],
    TRAVEL => %w[how-to-plan-a-ski-trip cheap-ski-trip ski-trip-cost holiday-ski-trips all-inclusive-ski-resorts ski-in-ski-out ski-trip-drive-or-fly
                 best-time-to-book-a-ski-trip skiing-in-japan skiing-in-the-alps skiing-in-south-america ski-trip-packing-list],
    POWDER => %w[how-to-chase-powder el-nino-winter-forecast],
    BACKCOUNTRY => %w[backcountry-skiing],
    SNOWMOBILE => %w[snowmobiling],
    NORDIC => %w[cross-country-skiing],
    WINTER => %w[what-to-wear-skiing]
  }.flat_map { |pick, slugs| slugs.map { |s| [ s, pick ] } }.to_h.freeze

  module_function

  def for_guide(slug) = GUIDES[slug]

  # The week's forecast at a resort: storm, cold or dry, from ConditionsGear (same picks as the resort gear box).
  def for_summary(summary)
    set = ConditionsGear.new(summary).sets.first
    Pick.new(heading: set.title, items: set.items, guide: [ set.guide_label, set.guide_slug ])
  end

  def winter(today = Date.current) = gift_season?(today) ? GIFTS : WINTER
  def gift_season?(today = Date.current) = GIFT_SEASON.cover?([ today.month, today.day ])
  def warm(today = Date.current) = gift_season?(today) ? WARM_GIFTS : WARM
  def travel = TRAVEL
  def powder = POWDER
  def snowmobile = SNOWMOBILE
end
