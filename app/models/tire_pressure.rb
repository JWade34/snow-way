# Mountain bike tire pressure starting points, for /mountain-bike-tire-pressure.
# The page's calculator (tire_pressure_controller.js) gets these tables as JSON, so the numbers live only here.
#
# Sources (read 2026-11-29):
# - ENDURO Mountainbike Magazine, "What MTB tire pressure?": tubeless chart by rider weight and casing, based on
#   Schwalbe's Pressure Prof for 2.4-2.5" tires on a 30 mm internal rim. Tubes: add 3-5 psi.
#   Front can usually run about 3 psi less than the rear. Test in 2 psi steps.
# - Michelin bike tire pressure guide: XC racing tires (Force XC2, Jet XC2, Wild XC), 2.1-2.35", one number per weight band.
# - Canyon, "Mountain bike tire pressure": wet or loose trails, run 2-3 psi lower. Tubes run about 5 psi higher.
module TirePressure
  SOURCES = [
    [ "ENDURO Mountainbike Magazine: What MTB tire pressure? (chart based on Schwalbe Pressure Prof)", "https://enduro-mtb.com/en/what-mtb-tire-pressure/" ],
    [ "Michelin: The Michelin bike tire pressure guide", "https://www.michelinman.com/bicycle/bicycle-tips-and-advice/bike-tire-pressure-guide/the-michelin-bike-tire-pressure-guide" ],
    [ "Canyon: Mountain bike tire pressure", "https://www.canyon.com/en-us/blog-content/mountain-bike-news/mountain-bike-tire-pressure/b16012023.html" ],
    [ "Schwalbe: Tire pressure FAQ", "https://www.schwalbe.com/en/technology-faq/tire-pressure/" ],
    [ "BikeRadar: Mountain bike tire pressure, all you need to know", "https://www.bikeradar.com/features/trail-tech-mountain-bike-tire-pressure-all-you-need-to-know" ]
  ].freeze
  READ_ON = Date.new(2026, 11, 29)

  # ENDURO / Schwalbe Pressure Prof, tubeless, 2.4-2.5" tires on a 30 mm rim. [front, rear] psi by rider weight band.
  KG_BANDS = [ [ 0, 60 ], [ 60, 70 ], [ 70, 80 ], [ 80, 90 ], [ 90, nil ] ].freeze
  STYLES = {
    "trail" => { label: "Trail", casing: "light casing (EXO, SnakeSkin)", psi: [ [ 18, 20 ], [ 19, 22 ], [ 20, 23 ], [ 22, 25 ], [ 24, 27 ] ] },
    "enduro" => { label: "Enduro or bike park", casing: "heavy casing (DoubleDown, Super Gravity)", psi: [ [ 16, 19 ], [ 17, 20 ], [ 18, 21 ], [ 21, 24 ], [ 22, 25 ] ] },
    "dh" => { label: "Downhill", casing: "downhill casing", psi: [ [ 14, 17 ], [ 16, 19 ], [ 17, 20 ], [ 18, 21 ], [ 20, 23 ] ] }
  }.freeze

  # Michelin XC racing tires, 2.1-2.35". One number for the tire, by rider weight band.
  XC_KG_BANDS = [ [ 0, 50 ], [ 50, 60 ], [ 60, 70 ], [ 70, 80 ], [ 80, 90 ], [ 90, 100 ], [ 100, nil ] ].freeze
  XC_PSI = [ 26.1, 26.84, 27.6, 28.29, 29.0, 29.75, 30.5 ].freeze

  TUBES_ADD = 4     # ENDURO: 3-5 psi more with tubes (Canyon: about 5)
  WET_SUBTRACT = 2  # Canyon: 2-3 psi lower on wet or loose trails
  STEP = 2          # ENDURO: test in 2 psi steps

  module_function

  def kg(lb) = lb.to_f * 0.4536

  def band_index(bands, weight_kg)
    bands.index { |lo, hi| hi.nil? || weight_kg < hi } || bands.size - 1
  end

  # Starting point in psi: { front:, rear: }. style is trail, enduro, dh or xc.
  def starting_point(weight_lb:, style: "trail", tubes: false, wet: false)
    w = kg(weight_lb)
    front, rear =
      if style == "xc"
        psi = XC_PSI[band_index(XC_KG_BANDS, w)].round
        [ psi, psi ]
      else
        STYLES.fetch(style)[:psi][band_index(KG_BANDS, w)]
      end
    adjust = (tubes ? TUBES_ADD : 0) - (wet ? WET_SUBTRACT : 0)
    { front: front + adjust, rear: rear + adjust }
  end

  def lb_label(lo_kg, hi_kg)
    lo = (lo_kg * 2.2046).round
    hi = hi_kg && (hi_kg * 2.2046).round
    return "Under #{hi} lb" if lo_kg.zero?
    return "#{lo} lb and up" unless hi
    "#{lo} to #{hi} lb"
  end

  def kg_label(lo_kg, hi_kg)
    return "under #{hi_kg} kg" if lo_kg.zero?
    return "#{lo_kg}+ kg" unless hi_kg
    "#{lo_kg} to #{hi_kg} kg"
  end

  # For the Stimulus controller.
  def to_json_data
    { kgBands: KG_BANDS, styles: STYLES.transform_values { |s| s[:psi] }, xcKgBands: XC_KG_BANDS, xcPsi: XC_PSI,
      tubesAdd: TUBES_ADD, wetSubtract: WET_SUBTRACT, step: STEP }.to_json
  end
end
