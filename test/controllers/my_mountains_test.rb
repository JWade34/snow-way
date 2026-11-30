require "test_helper"

class MyMountainsTest < ActionDispatch::IntegrationTest
  APP_UA = "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)"

  test "mine returns starred resorts in the order given, skipping unknown slugs" do
    get api_app_mine_path(slugs: "vail,nope,breckenridge")
    assert_response :success
    slugs = JSON.parse(response.body)["resorts"].map { |r| r["slug"] }
    assert_equal %w[vail breckenridge], slugs
  end

  test "mine with no slugs is an empty list" do
    get api_app_mine_path
    assert_equal [], JSON.parse(response.body)["resorts"]
  end

  test "resort page shows the star and home buttons in the app only" do
    get resort_url(resorts(:vail)), headers: { "User-Agent" => APP_UA }
    assert_select "[data-controller=my-mountains][data-my-mountains-slug-value=vail]"
    get resort_url(resorts(:vail))
    assert_select "[data-controller=my-mountains]", 0
  end

  test "app home has the My mountains card" do
    get root_url, headers: { "User-Agent" => APP_UA }
    assert_select "section[data-my-mountains-mode-value=list]"
  end
end
