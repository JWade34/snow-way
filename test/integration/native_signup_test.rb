require "test_helper"

# Email signup from the iPhone app's native screens: the same bot guard and checks as the website's forms.
class NativeSignupTest < ActionDispatch::IntegrationTest
  APP = { "User-Agent" => "SnowWay/2 CFNetwork SnowWayApp/1.0 (iOS) SnowWayTabs/1", "X-SnowWay-Native" => "1", "Accept" => "application/json" }

  test "the app gets a key, waits like a person, and signs up for the Thursday report" do
    get "/api/app/signup_key"
    key = response.parsed_body["key"]
    assert key.present?
    assert_includes response.headers["Cache-Control"].to_s, "no-cache"

    travel 5.seconds do
      post "/subscribers", params: { subscriber: { email: "Rider@Snowfan.net ", key: key, magnet: nil, first_touch: { utm_source: "ios_app", utm_medium: "app" } } }, headers: APP
    end
    assert_response :success
    assert_equal true, response.parsed_body["saved"]
    sub = Subscriber.find_by(email: "rider@snowfan.net")
    assert sub.weekly_report
    assert_equal "iPhone app", sub.platform
  end

  test "a resort alert by email from the app" do
    key = Subscriber.form_key(10.seconds.ago)
    post "/subscribers", params: { subscriber: { email: "pow@snowfan.net", key: key, resort_id: resorts(:vail).id } }, headers: APP
    assert_equal resorts(:vail), Subscriber.find_by(email: "pow@snowfan.net").resort
  end

  test "no key, or a bad address, is not saved" do
    post "/subscribers", params: { subscriber: { email: "bot@example.com" } }, headers: APP
    assert_nil Subscriber.find_by(email: "bot@example.com")
    post "/subscribers", params: { subscriber: { email: "nope", key: Subscriber.form_key(10.seconds.ago) } }, headers: APP
    assert_response :unprocessable_entity
    assert_equal false, response.parsed_body["saved"]
  end

  test "without the app header, the website's CSRF check still applies" do
    ActionController::Base.allow_forgery_protection = true
    post "/subscribers", params: { subscriber: { email: "x@example.com", key: Subscriber.form_key(10.seconds.ago) } }, headers: APP.except("X-SnowWay-Native")
    assert_nil Subscriber.find_by(email: "x@example.com")
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "an expired or too-fast key from the app asks it to retry instead of pretending it saved" do
    post "/subscribers", params: { subscriber: { email: "late@snowfan.net", key: Subscriber.form_key } }, headers: APP
    assert_response :conflict
    assert_equal true, response.parsed_body["retry"]
    assert_nil Subscriber.find_by(email: "late@snowfan.net")
  end
end
