require "test_helper"

class AppStoreConnectTest < ActiveSupport::TestCase
  DOWNLOADS = "Date\tApp Name\tDownload Type\tSource Type\tCampaign\tTerritory\tCounts\n" \
              "2026-12-01\tSnowWay\tFirst-time download\tApp Store search\t-\tUS\t3\n" \
              "2026-12-01\tSnowWay\tFirst-time download\tWeb referrer\tikon\tUS\t2\n" \
              "2026-12-01\tSnowWay\tRedownload\tApp Store browse\t-\tCA\t1\n" \
              "2026-12-01\tSnowWay\tAuto-update\tApp Store browse\t-\tUS\t7\n" \
              "2026-12-01\tSnowWay\tManual update\tApp Store browse\t-\tUS\t2\n" \
              "2026-12-01\tSnowWay\tRestore\tApp Store browse\t-\tUS\t1\n"
  ENGAGEMENT = "Date\tApp Name\tEvent\tSource Type\tCounts\tUnique Counts\n" \
               "2026-12-01\tSnowWay\tImpression\tApp Store search\t40\t30\n" \
               "2026-12-01\tSnowWay\tPage view\tWeb referrer\t9\t8\n" \
               "2026-12-01\tSnowWay\tTap\tApp Store search\t5\t5\n"

  test "Apple's report files become daily totals split by source and campaign" do
    rows = Hash.new(0)
    AppStoreConnect.tally_downloads(DOWNLOADS, rows)
    AppStoreConnect.tally_engagement(ENGAGEMENT, rows)
    day = Date.new(2026, 12, 1)
    assert_equal 5, rows[[ day, "first_downloads", "" ]]
    assert_equal 1, rows[[ day, "redownloads", "" ]]
    assert_equal 2, rows[[ day, "first_downloads", "campaign:ikon" ]]
    assert_equal 40, rows[[ day, "impressions", "" ]]
    assert_equal 9, rows[[ day, "page_views", "source:Web referrer" ]]
    assert_not rows.key?([ day, "first_downloads", "campaign:-" ])

    AppStoreStat.store!(rows.map { |(date, metric, dimension), value| { date:, metric:, dimension:, value: } })
    assert_equal({ "first_downloads" => 5, "redownloads" => 1, "impressions" => 40, "page_views" => 9 }, AppStoreStat.sums(day..day))
    assert_equal [ [ "App Store search", 3 ], [ "Web referrer", 2 ] ], AppStoreStat.breakdown(day..day, "first_downloads", "source")
  end

  test "overlapping daily files: each date comes from the newest file, never summed" do
    d1, d2 = Date.new(2026, 12, 8), Date.new(2026, 12, 9)
    older = { [ d1, "first_downloads", "" ] => 14 }
    newer = { [ d1, "first_downloads", "" ] => 15, [ d2, "first_downloads", "" ] => 14 }
    rows = AppStoreConnect.newest_per_date([ [ "2026-12-10", newer ], [ "2026-12-09", older ] ])
    assert_equal 15, rows[[ d1, "first_downloads", "" ]]
    assert_equal 14, rows[[ d2, "first_downloads", "" ]]
    assert_equal 2, rows.size
  end

  test "the sync does nothing until the key is set" do
    %w[ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY].each { |k| ENV.delete(k) }
    assert_not AppStoreConnect.configured?
    assert_nothing_raised { AppStoreSyncJob.perform_now }
  end

  test "the key reads however Railway kept its line breaks" do
    pem = OpenSSL::PKey::EC.generate("prime256v1").private_to_pem
    [ pem, pem.gsub("\n", " "), pem.gsub("\n", "\\n"), pem.lines[1..-2].join ].each do |pasted|
      assert_equal "prime256v1", AppStoreConnect.private_key(pasted).group.curve_name
    end
  end

  test "the sign-in token's times are numbers, as Apple requires" do
    key = OpenSSL::PKey::EC.generate("prime256v1")
    ENV["ASC_PRIVATE_KEY"], ENV["ASC_KEY_ID"], ENV["ASC_ISSUER_ID"] = key.private_to_pem, "KEY123", "issuer-uuid"
    claims, header = JWT.decode(AppStoreConnect.new.send(:token), OpenSSL::PKey::EC.new(key.public_to_pem), true, algorithm: "ES256")
    assert_kind_of Integer, claims["exp"]
    assert_kind_of Integer, claims["iat"]
    assert_operator claims["exp"] - claims["iat"], :<=, 20.minutes.to_i
    assert_equal "issuer-uuid", claims["iss"]
    assert_equal "KEY123", header["kid"]
  ensure
    %w[ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY].each { |k| ENV.delete(k) }
  end
end
