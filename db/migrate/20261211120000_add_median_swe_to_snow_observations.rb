# NRCS's own median snow water for the station on that calendar date (their normals period), returned by the AWDB API
# next to each SNOTEL reading. Lets /ski-resort-snowpack say "percent of median" from data NRCS publishes.
class AddMedianSweToSnowObservations < ActiveRecord::Migration[8.1]
  def change
    add_column :snow_observations, :median_swe_in, :decimal, precision: 5, scale: 1
  end
end
