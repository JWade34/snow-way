require "test_helper"

# Apple's subscription notices: only a signature that chains to the trusted root is believed, and each notice maps
# to one PostHog event on the buyer.
class AppStoreNoticeTest < ActiveSupport::TestCase
  def cert(name, key, issuer_cert = nil, issuer_key = nil, ca: false)
    c = OpenSSL::X509::Certificate.new
    c.version = 2
    c.serial = rand(1..1_000_000)
    c.subject = OpenSSL::X509::Name.parse("/CN=#{name}")
    c.issuer = issuer_cert ? issuer_cert.subject : c.subject
    c.public_key = key
    c.not_before = 1.day.ago
    c.not_after = 1.year.from_now
    ef = OpenSSL::X509::ExtensionFactory.new
    ef.subject_certificate = c
    ef.issuer_certificate = issuer_cert || c
    c.add_extension(ef.create_extension("basicConstraints", ca ? "CA:TRUE" : "CA:FALSE", true))
    c.sign(issuer_key || key, OpenSSL::Digest.new("SHA256"))
    c
  end

  setup do
    @root_key, @mid_key, @leaf_key = 3.times.map { OpenSSL::PKey::EC.generate("prime256v1") }
    @root = cert("Test Root", @root_key, ca: true)
    @mid = cert("Test Intermediate", @mid_key, @root, @root_key, ca: true)
    @leaf = cert("Test Leaf", @leaf_key, @mid, @mid_key)
    ENV["APPLE_ROOT_CA_SHA256"] = OpenSSL::Digest::SHA256.hexdigest(@root.to_der)
  end

  teardown { ENV.delete("APPLE_ROOT_CA_SHA256") }

  def jws(payload, key: @leaf_key, chain: [ @leaf, @mid, @root ])
    b64 = ->(s) { Base64.urlsafe_encode64(s, padding: false) }
    head = b64.({ alg: "ES256", x5c: chain.map { |c| Base64.strict_encode64(c.to_der) } }.to_json)
    body = b64.(payload.to_json)
    der = key.sign("SHA256", "#{head}.#{body}")
    r, s = OpenSSL::ASN1.decode(der).value.map { |i| i.value.to_s(2).rjust(32, "\x00") }
    "#{head}.#{body}.#{b64.(r + s)}"
  end

  test "a notice signed through the trusted root decodes, and becomes an event on the buyer" do
    install = "7c1a6c2e-9b9a-4a39-8d4a-2f0f5e8f1a11"
    txn = jws({ appAccountToken: install.upcase, productId: "app.snowway.plus.annual", offerType: 1, price: 14_990,
                currency: "USD", originalTransactionId: "2000000123" })
    payload = AppStoreNotice.decode(jws({ notificationType: "SUBSCRIBED", subtype: "INITIAL_BUY", data: { signedTransactionInfo: txn, environment: "Sandbox" } }))
    distinct, event, props = AppStoreNotice.event_for(payload)
    assert_equal install, distinct, "the same PostHog person as the app's events"
    assert_equal "appstore_subscribed", event
    assert_equal [ "app.snowway.plus.annual", 14.99, "INITIAL_BUY" ], props.values_at("plan", "price", "subtype")
    assert_equal true, props["$set"]["plus"]
  end

  test "a refund marks the person as no longer Plus" do
    txn = jws({ appAccountToken: "7c1a6c2e-9b9a-4a39-8d4a-2f0f5e8f1a11", productId: "app.snowway.plus.monthly" })
    _, event, props = AppStoreNotice.event_for(AppStoreNotice.decode(jws({ notificationType: "REFUND", data: { signedTransactionInfo: txn } })))
    assert_equal "appstore_refund", event
    assert_equal false, props["$set"]["plus"]
  end

  test "tampered, self-signed or wrongly signed notices are rejected" do
    good = jws({ notificationType: "DID_RENEW" })
    head, body, sig = good.split(".")
    forged_body = Base64.urlsafe_encode64({ notificationType: "REFUND" }.to_json, padding: false)
    assert_raises(AppStoreNotice::Invalid) { AppStoreNotice.decode("#{head}.#{forged_body}.#{sig}") }
    other = OpenSSL::PKey::EC.generate("prime256v1")
    assert_raises(AppStoreNotice::Invalid) { AppStoreNotice.decode(jws({ notificationType: "DID_RENEW" }, key: other)) }
    fake_root = cert("Fake Root", other, ca: true)
    assert_raises(AppStoreNotice::Invalid) { AppStoreNotice.decode(jws({ notificationType: "DID_RENEW" }, chain: [ @leaf, @mid, fake_root ])) }
    assert_raises(AppStoreNotice::Invalid) { AppStoreNotice.decode("not.a.jws") }
  end
end

class AppStoreNotificationsEndpointTest < ActionDispatch::IntegrationTest
  test "garbage gets a 400, nothing else happens" do
    post "/api/app_store/notifications", params: { signedPayload: "x.y.z" }, as: :json
    assert_response :bad_request
    post "/api/app_store/notifications", params: {}, as: :json
    assert_response :bad_request
  end
end
