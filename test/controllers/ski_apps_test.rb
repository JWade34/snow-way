require "test_helper"
require "minitest/mock"

class SkiAppsTest < ActionDispatch::IntegrationTest
  test "best ski apps page answers first and lists every app with sources" do
    get "/best-ski-apps"
    assert_response :success
    assert_select "h1", /Best ski apps/
    assert_select ".tldr", /OpenSnow/
    assert_select "section[id]", minimum: SkiApp.all.size
    assert_select "script[type='application/ld+json']", /FAQPage/
    assert_select "a[href='/snowway-vs-opensnow']"
  end

  test "comparison pages exist only for listed apps" do
    get "/snowway-vs-opensnow"
    assert_response :success
    assert_select "h1", "SnowWay vs OpenSnow: which ski app is better for you?"
    assert_select "table th", "Price"
    assert_match "How much does OpenSnow cost?", response.body
    assert_match "Is OpenSnow worth it?", response.body
    get "/snowway-vs-onthesnow"
    assert_response :success
    assert_no_match "Is OpenSnow worth it?", response.body
    get "/snowway-vs-slopes"
    assert_response :not_found
  end

  test "the app page points to the App Store when the app is listed" do
    AppLinks.stub(:app_store_url, "https://apps.apple.com/app/id6840412790") do
      get "/app"
      assert_select "script[type='application/ld+json']", /MobileApplication/
      assert_select "a[data-placement=app_page_store][href^='https://apps.apple.com']"
      assert_select "img[src='/app/phone-powder.webp']"
    end
  end
end
