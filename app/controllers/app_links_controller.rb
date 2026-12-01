# Digital Asset Links for the Google Play app (a Trusted Web Activity wrapping snowway.app). Android checks this
# file to open the site full screen with no browser bar. The SHA-256 comes from Play Console > App signing.
class AppLinksController < ApplicationController
  ANDROID_PACKAGE = "app.snowway"

  def assetlinks
    fingerprints = ENV["ANDROID_CERT_SHA256"].to_s.split(",").map(&:strip).reject(&:blank?)
    statements = fingerprints.any? ? [ { relation: [ "delegate_permission/common.handle_all_urls" ],
                                         target: { namespace: "android_app", package_name: ANDROID_PACKAGE, sha256_cert_fingerprints: fingerprints } } ] : []
    expires_in 1.hour, public: true
    render json: statements
  end

  # Universal links for the iPhone app: any snowway.app page opens in the app when it's installed (the app shows the
  # site), so crew links, In-App Event links and custom product page links all land in the app. Needs build 1.0.2+.
  # Files, feeds, admin, the app API and email links (unsubscribe, weekly settings) stay in the browser.
  IOS_APP_ID = "K36P898K34.app.snowway"
  WEB_ONLY = %w[/admin* /api/* /og/* /share/* /.well-known/* /unsubscribe/* /weekly/* /push_subscriptions* /sitemap.xml /feed.xml /llms.txt /robots.txt *.png *.pdf *.xml *.txt].freeze

  def apple_app_site_association
    components = WEB_ONLY.map { |path| { "/" => path, "exclude" => true } } + [ { "/" => "/*" } ]
    expires_in 1.hour, public: true
    render json: { applinks: { details: [ { appIDs: [ IOS_APP_ID ], components: components } ] } }
  end
end
