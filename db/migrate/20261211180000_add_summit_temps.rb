class AddSummitTemps < ActiveRecord::Migration[8.1]
  # The forecast request already returns the summit point; keep its temperatures for the weather pages.
  def change
    add_column :snow_forecasts, :summit_temp_high_f, :integer
    add_column :snow_forecasts, :summit_temp_low_f, :integer
    add_column :resorts, :summit_temp_f, :integer
  end
end
