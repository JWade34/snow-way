require "test_helper"

class OgImageTest < ActiveSupport::TestCase
  test "the resort link preview is a 1200x630 color image" do
    resort = resorts(:vail)
    resort.snow_forecasts.create!(forecast_date: Date.current + 1, snowfall_inches: 6.6)
    png = OgImage.new(ResortSummary.new(resort)).to_png
    image = Vips::Image.new_from_buffer(png, "")
    assert_equal [ 1200, 630, 3 ], [ image.width, image.height, image.bands ]
    assert_equal :srgb, image.interpretation
  end
end
