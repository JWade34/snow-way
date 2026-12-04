require "test_helper"

class GooglePlayReportsTest < ActiveSupport::TestCase
  # Play writes UTF-16 files with a byte order mark.
  def utf16(text) = "\xFF\xFE".b + text.encode("UTF-16LE").b

  STORE = <<~CSV
    Date,Package name,Traffic source,Search term,UTM source,UTM campaign,Store listing acquisitions,Store listing visitors,Store listing conversion rate
    2026-12-10,app.snowway,Google Play search,ski forecast,,,4,20,20%
    2026-12-10,app.snowway,Third-party referrers,,snowway,ikon,3,5,60%
    2026-12-11,app.snowway,Google Play explore,,,,1,1,100%
  CSV

  INSTALLS = <<~CSV
    Date,Package Name,Country,Daily Device Installs,Daily User Installs,Daily User Uninstalls
    2026-12-10,app.snowway,US,9,8,1
    2026-12-10,app.snowway,CA,2,2,0
  CSV

  test "store performance and installs files become daily rows with source, campaign and country splits" do
    rows = Hash.new(0)
    GooglePlayReports.tally_store(GooglePlayReports.decode(utf16(STORE)), rows)
    GooglePlayReports.tally_installs(GooglePlayReports.decode(utf16(INSTALLS)), rows)
    day = Date.new(2026, 12, 10)
    assert_equal 25, rows[[ day, "visitors", "" ]]
    assert_equal 7, rows[[ day, "acquisitions", "" ]]
    assert_equal 4, rows[[ day, "acquisitions", "source:Google Play search" ]]
    assert_equal 3, rows[[ day, "acquisitions", "campaign:ikon" ]]
    assert_equal 10, rows[[ day, "installs", "" ]]
    assert_equal 8, rows[[ day, "installs", "country:US" ]]
    assert_equal 1, rows[[ day, "uninstalls", "" ]]
    assert_equal 1, rows[[ Date.new(2026, 12, 11), "acquisitions", "" ]]
  end

  test "UTF-8 files and missing files are fine, and stats sum by range" do
    rows = Hash.new(0)
    GooglePlayReports.tally_store(GooglePlayReports.decode(STORE), rows)
    GooglePlayReports.tally_store(nil, rows)
    PlayStoreStat.store!(rows.map { |(date, metric, dimension), value| { date:, metric:, dimension:, value: } })
    range = Date.new(2026, 12, 1)..Date.new(2026, 12, 31)
    assert_equal 8, PlayStoreStat.sums(range)["acquisitions"]
    assert_equal [ "Google Play search", 4 ], PlayStoreStat.breakdown(range, "acquisitions", "source").first
  end

  test "not configured without a bucket" do
    assert_not GooglePlayReports.configured?
  end
end
