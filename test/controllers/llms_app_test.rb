require "test_helper"

class LlmsAppTest < ActionDispatch::IntegrationTest
  test "llms.txt names the Android app on Google Play next to the App Store" do
    get "/llms.txt"
    assert_response :success
    assert_includes response.body, "SnowWay app for iPhone and Android"
    assert_includes response.body, "https://play.google.com/store/apps/details?id=app.snowway&referrer=utm_source%3Dsnowway%26utm_campaign%3Dai-llms"
    assert_includes response.body, "apps.apple.com/app/apple-store/id6840412790"
  end
end
