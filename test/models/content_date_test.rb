require "test_helper"

class ContentDateTest < ActiveSupport::TestCase
  test "a page's date comes from its write-up or its group and never moves with the calendar" do
    paths = %w[/compare/aspen-vs-vail /getting-there/bozeman-to-big-sky /ikon-vs-epic /resorts/vail/where-to-stay /no-such-page]
    before = paths.map { |p| ContentDate.for(p) }
    travel_to(Date.new(2027, 3, 1)) { assert_equal before, paths.map { |p| ContentDate.for(p) } }
    assert_equal PageNote.for("/compare/aspen-vs-vail").updated_on, ContentDate.for("/compare/aspen-vs-vail")
    assert_equal Date.new(2026, 12, 11), ContentDate.for("/ikon-vs-epic")
    assert_nil ContentDate.known("/no-such-page")
  end

  test "article templates don't stamp today's date on the byline or in JSON-LD" do
    live = %w[highways/show snow_places/index snow_places/show snow_places/city snow_places/cities powder_reports/show] # forecast is the content
    Dir[Rails.root.join("app/views/**/*.html.erb")].each do |file|
      name = file.delete_prefix("#{Rails.root}/app/views/").delete_suffix(".html.erb")
      next if live.include?(name)
      source = File.read(file)
      assert_no_match(/shared\/byline", date: Date\.current/, source, name)
      assert_no_match(/"dateModified" => Date\.current/, source, name)
    end
  end
end
