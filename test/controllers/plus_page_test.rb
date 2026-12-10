require "test_helper"

class PlusPageTest < ActionDispatch::IntegrationTest
  test "the Plus page shows the App Store prices and the free vs Plus table" do
    with_env("APP_STORE_ID" => "6840412790") do
      get plus_path
      assert_response :success
      assert_select "h1", /Plus goes deeper/
      %w[$14.99 $4.99 $39.99].each { |price| assert_includes response.body, price }
      assert_select "table th[scope=row]", 10
      assert_select "a[data-placement=plus_page_store][href*='apps.apple.com']", 1
      assert_select "a[data-placement=plus_page_play][href*='play.google.com']", 1
      assert_includes response.body, '"@type":"Product"'
    end
  end

  test "the Android app points to its own Plus screen, never the App Store or Stripe" do
    android = { "User-Agent" => "Mozilla/5.0 (Linux; Android 16; Pixel 9) Chrome/142.0 Mobile Safari/537.36 SnowWayApp/1.0 (Android)" }
    with_env("APP_STORE_ID" => "6840412790") do
      get plus_path, headers: android
      assert_response :success
      assert_select "a[href*='apps.apple.com']", 0
      assert_select "a[href*='buy.stripe.com']", 0
      assert_includes response.body, "Get Plus in this app"
    end
  end

  test "no page says SnowWay has no paid tier" do
    get best_ski_apps_path
    assert_not_includes response.body, "no paid tier"
    assert_includes response.body, "Plus $14.99/yr"
  end

  private

  def with_env(vars)
    old = vars.keys.to_h { |k| [ k, ENV[k] ] }
    vars.each { |k, v| ENV[k] = v }
    yield
  ensure
    old.each { |k, v| ENV[k] = v }
  end
end
