# Apple's App Store Server Notifications (version 2): a signed JWS for every subscription event (renewal, cancel,
# refund, trial converting). We check the signature chains to Apple's root certificate before trusting a word of it.
module AppStoreNotice
  # SHA-256 of Apple Root CA - G3 (apple.com/certificateauthority). Override with APPLE_ROOT_CA_SHA256 if Apple rotates.
  APPLE_ROOT_SHA256 = "63343ABFB89A6A03EBB57E9B3F5FA7BE7C4F5C756F3017B3A8C488C3653E9179".freeze

  class Invalid < StandardError; end

  # The verified payload as a Hash, or raises Invalid.
  def self.decode(jws)
    head_b64, body_b64, sig_b64 = jws.to_s.split(".")
    raise Invalid, "not a JWS" unless head_b64 && body_b64 && sig_b64
    header = JSON.parse(b64(head_b64))
    raise Invalid, "alg" unless header["alg"] == "ES256"
    certs = Array(header["x5c"]).map { |c| OpenSSL::X509::Certificate.new(Base64.decode64(c)) }
    raise Invalid, "chain" unless certs.size == 3
    root_sha = ENV.fetch("APPLE_ROOT_CA_SHA256", APPLE_ROOT_SHA256)
    raise Invalid, "root" unless OpenSSL::Digest::SHA256.hexdigest(certs.last.to_der).casecmp?(root_sha)
    raise Invalid, "chain signature" unless certs[0].verify(certs[1].public_key) && certs[1].verify(certs[2].public_key)
    now = Time.current
    raise Invalid, "expired" unless certs.all? { |c| c.not_before <= now && now <= c.not_after }
    raw = b64(sig_b64)
    raise Invalid, "signature size" unless raw.bytesize == 64
    der = OpenSSL::ASN1::Sequence.new([ OpenSSL::ASN1::Integer.new(OpenSSL::BN.new(raw[0, 32], 2)),
                                        OpenSSL::ASN1::Integer.new(OpenSSL::BN.new(raw[32, 32], 2)) ]).to_der
    raise Invalid, "signature" unless certs[0].public_key.verify("SHA256", der, "#{head_b64}.#{body_b64}")
    JSON.parse(b64(body_b64))
  rescue JSON::ParserError, OpenSSL::OpenSSLError, ArgumentError => e
    raise Invalid, e.message
  end

  def self.b64(s) = Base64.urlsafe_decode64(s + "=" * ((4 - s.length % 4) % 4))

  # Turns a verified notice into one PostHog event on the person who bought (the app passes its install id as the
  # purchase's appAccountToken). Returns [distinct_id, event, properties].
  def self.event_for(payload)
    data = payload["data"] || {}
    txn = data["signedTransactionInfo"].present? ? decode(data["signedTransactionInfo"]) : {}
    renewal = data["signedRenewalInfo"].present? ? decode(data["signedRenewalInfo"]) : {}
    distinct = txn["appAccountToken"].presence&.downcase || "appstore-#{txn["originalTransactionId"]}"
    props = {
      "notification" => payload["notificationType"], "subtype" => payload["subtype"],
      "plan" => txn["productId"], "environment" => data["environment"],
      "offer_type" => txn["offerType"], "price" => txn["price"] && txn["price"] / 1000.0, "currency" => txn["currency"],
      "auto_renew" => renewal["autoRenewStatus"], "expiration_intent" => renewal["expirationIntent"],
      "original_transaction_id" => txn["originalTransactionId"], "storefront" => txn["storefront"]
    }.compact
    plus_now = %w[SUBSCRIBED DID_RENEW OFFER_REDEEMED].include?(payload["notificationType"]) ||
               (payload["notificationType"] == "DID_CHANGE_RENEWAL_STATUS")
    props["$set"] = { "plus" => plus_now, "plus_plan" => txn["productId"] } if %w[SUBSCRIBED DID_RENEW EXPIRED REFUND REVOKE].include?(payload["notificationType"])
    props["$set"]["plus"] = false if %w[EXPIRED REFUND REVOKE].include?(payload["notificationType"])
    [ distinct, "appstore_#{payload["notificationType"].to_s.downcase}", props ]
  end
end
