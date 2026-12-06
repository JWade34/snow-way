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

  test "pass cards show the best 3 resorts on each pass with tagged links" do
    SocialCard::PASSES.each_key do |pass|
      data = SocialCard.pass_data(pass)
      assert_operator data["top"].size, :<=, 3
      assert data["top"].all? { |r| Resort.find_by(slug: r["slug"]).on_pass?(pass) }
      assert_includes SocialPost.pass_caption(data), "utm_campaign=#{pass}_card"
      get "/social/pass.png", params: { pass: pass, size: "story" }
      assert_response :success
      assert_equal "image/png", response.media_type
    end
  end

  test "storm call and weekend region cards render with live data, captions and tagged links" do
    vail = resorts(:vail)
    vail.snow_forecasts.where(forecast_date: Resort.forecast_window).delete_all
    vail.snow_forecasts.create!(forecast_date: Date.current + 1, snowfall_inches: 11)

    data = SocialCard.storm_data
    assert_equal "Vail", data["top"].first["name"]
    caption = SocialPost.storm_caption(data)
    assert_includes caption, "1. Vail (Colorado) 11\""
    assert_includes caption, "utm_source=share&utm_medium=social&utm_campaign=storm_card"

    regions = SocialCard.regions_data
    assert_equal [ "Colorado", "Utah", "Lake Tahoe", "New England", "Pacific Northwest" ], regions["top"].map { |r| r["region"] }
    assert_includes SocialPost.regions_caption(regions), "utm_campaign=regions_card"

    %w[storm regions].each do |kind|
      get "/social/#{kind}.png", params: { size: "story" }
      assert_response :success
      img = Vips::Image.new_from_buffer(response.body, "")
      assert_equal [ 1080, 1920 ], [ img.width, img.height ]
    end
    assert_equal "No big storms in the next 3 days. We'll call the next one as soon as it lines up.\n\n#{SocialPost.share_link(:storm)}",
      SocialPost.storm_caption({ "top" => [] })
  end
end
