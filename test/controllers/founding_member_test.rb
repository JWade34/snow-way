require "test_helper"

class FoundingMemberTest < ActionDispatch::IntegrationTest
  SECRET = "whsec_test_founding"

  def signed_post(body, secret: SECRET, at: Time.current.to_i)
    json = body.to_json
    sig = OpenSSL::HMAC.hexdigest("SHA256", secret, "#{at}.#{json}")
    post stripe_webhook_path, params: json, headers: { "Content-Type" => "application/json", "Stripe-Signature" => "t=#{at},v1=#{sig}" }
  end

  def session(ref:, status: "paid", id: "cs_test_1")
    { type: "checkout.session.completed", created: Time.current.to_i,
      data: { object: { id: id, client_reference_id: ref, payment_status: status, amount_total: 1900, currency: "usd",
                        customer_details: { email: "Rider@Snowmail.co" } } } }
  end

  test "page explains the offer; the buy button appears only once the Payment Link is set" do
    get founding_member_path
    assert_response :success
    assert_select "h1", /founding|Pro/i
    assert_select "a[data-tip=founding]", 0
    with_env("FOUNDING_MEMBER_URL" => "https://buy.stripe.com/test_abc", "FOUNDING_MEMBER_PRICE" => "$19") do
      get founding_member_path(from: "footer")
      assert_select "[data-tip-jar] a[data-tip=founding][href=?]", "https://buy.stripe.com/test_abc?client_reference_id=founding-footer"
      assert_select "a[data-tip=founding]", /\$19/
    end
    get founding_member_thanks_path
    assert_response :success
  end

  test "the Android app never shows a payment link (Google Play billing rules)" do
    android = { "User-Agent" => "Mozilla/5.0 (Linux; Android 16; Pixel 9) Chrome/142.0 Mobile Safari/537.36 SnowWayApp/1.0 (Android)" }
    with_env("FOUNDING_MEMBER_URL" => "https://buy.stripe.com/test_abc", "TIP_JAR_URL" => "https://buy.stripe.com/test_tip") do
      get founding_member_path, headers: android
      assert_response :success
      assert_select "a[href*='buy.stripe.com']", 0
      assert_select "p", /not available in the Android app/
      get about_path, headers: android
      assert_select "a[href*='buy.stripe.com']", 0
      assert_select "a[href*='founding-member']", 0
      iphone = { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" } # Plus is sold through Apple there
      get founding_member_path, headers: iphone
      assert_select "a[href*='buy.stripe.com']", 0
      assert_select "p", /SnowWay Plus is in your profile/
      get about_path, headers: iphone
      assert_select "a[href*='buy.stripe.com']", 0
      assert_select "a[href*='founding-member']", 0
      get founding_member_path # the website still sells it
      assert_select "a[href*='buy.stripe.com']"
    end
  end

  test "webhook records a paid founding checkout once, ignores tips, and rejects bad signatures" do
    with_env("STRIPE_WEBHOOK_SECRET" => SECRET) do
      assert_difference -> { FoundingMember.count }, 1 do
        signed_post(session(ref: "founding-footer"))
        signed_post(session(ref: "founding-footer")) # Stripe retries: still one row
      end
      assert_response :ok
      assert_equal "rider@snowmail.co", FoundingMember.last.email
      assert_equal 1900, FoundingMember.last.amount_cents

      assert_no_difference -> { FoundingMember.count } do
        signed_post(session(ref: nil, id: "cs_tip")) # a tip
        signed_post(session(ref: "founding", status: "unpaid", id: "cs_unpaid"))
        signed_post(session(ref: "founding", id: "cs_forged"), secret: "wrong")
        assert_response :unauthorized
        signed_post(session(ref: "founding", id: "cs_old"), at: 1.hour.ago.to_i)
        assert_response :unauthorized
      end
    end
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
