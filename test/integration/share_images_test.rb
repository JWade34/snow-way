require "test_helper"
require "minitest/mock"

# Fun share images: storm cards for resorts and the crew's powder pick, shared as pictures from the share button.
class ShareImagesTest < ActionDispatch::IntegrationTest
  test "storm card renders as a story and a square PNG" do
    get "/share/resorts/vail.png", params: { size: "story" }
    assert_response :success
    assert_equal "image/png", response.media_type
    img = Vips::Image.new_from_buffer(response.body, "")
    assert_equal [ 1080, 1920 ], [ img.width, img.height ]

    get "/share/resorts/vail.png", params: { size: "square" }
    img = Vips::Image.new_from_buffer(response.body, "")
    assert_equal [ 1080, 1080 ], [ img.width, img.height ]
    assert_match "public", response.headers["Cache-Control"]
  end

  test "the fun line scales with the storm" do
    assert_equal "Call in sick?", ShareCard.vibe(30)
    assert_equal "Powder day incoming", ShareCard.vibe(14)
    assert_equal "Fresh snow on the way", ShareCard.vibe(8)
    assert_equal "A little fresh snow", ShareCard.vibe(2)
    assert_equal "Bluebird week ahead", ShareCard.vibe(0)
  end

  test "resort pages offer the storm picture when real snow is coming, and only then" do
    vail = resorts(:vail)
    vail.snow_forecasts.where(forecast_date: Resort.forecast_window).delete_all
    vail.snow_forecasts.create!(forecast_date: Date.current, snowfall_inches: 14)
    get "/resorts/vail"
    assert_select "[data-controller=share][data-share-image-value^='/share/resorts/vail.png?']"
    assert_select "[data-controller=share] a[data-method=save_image]"

    vail.snow_forecasts.where(forecast_date: Resort.forecast_window).update_all(snowfall_inches: 1)
    get "/resorts/vail"
    assert_select "[data-controller=share]"
    assert_select "[data-share-image-value]", count: 0
  end

  test "crew card renders, and the crew page shares it when the crew has a powder pick" do
    post "/crew", params: { name: "Shredders", member_name: "Jo", pass: "epic" }
    crew = Crew.last
    get "/share/crew/#{crew.token}.png", params: { size: "square" }
    assert_response :success
    img = Vips::Image.new_from_buffer(response.body, "")
    assert_equal [ 1080, 1080 ], [ img.width, img.height ]
    get "/share/crew/zzzzzzzz.png"
    assert_response :not_found

    resorts(:vail).update!(pass: "epic", other_passes: [])
    resorts(:vail).snow_forecasts.create!(forecast_date: Date.current, snowfall_inches: 12)
    get "/crew/#{crew.token}"
    assert_select "[data-share-image-value^='/share/crew/#{crew.token}.png?']"
  end
end
