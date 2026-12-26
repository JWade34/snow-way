module ResortsHelper
  # Official live road maps by state, for the "before you drive" line in the big storm box. Each was opened 12/26/2026.
  STORM_ROAD_MAPS = {
    "California" => [ "Caltrans QuickMap", "https://quickmap.dot.ca.gov/" ],
    "Nevada" => [ "NDOT road conditions", "https://www.nvroads.com/" ],
    "Colorado" => [ "COtrip", "https://www.cotrip.org/" ],
    "Utah" => [ "UDOT Traffic", "https://udottraffic.utah.gov/" ],
    "Oregon" => [ "TripCheck", "https://tripcheck.com/" ],
    "Washington" => [ "the WSDOT travel map", "https://wsdot.com/travel/real-time/map/" ]
  }.freeze

  # The National Weather Service point forecast for the resort's own spot: it lists any active winter storm warning
  # at the top. US resorts only.
  def nws_point_forecast_url(resort)
    return unless resort.country == "USA" && resort.latitude && resort.longitude

    "https://forecast.weather.gov/MapClick.php?lat=#{resort.latitude.to_f.round(4)}&lon=#{resort.longitude.to_f.round(4)}"
  end

  def storm_road_map(resort)
    STORM_ROAD_MAPS[resort.state_province] if resort.country == "USA"
  end
end
