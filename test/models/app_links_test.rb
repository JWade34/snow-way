require "test_helper"

class AppLinksTest < ActiveSupport::TestCase
  setup { @was = ENV["APP_STORE_ID"]; ENV["APP_STORE_ID"] = "6840412790" }
  teardown { ENV["APP_STORE_ID"] = @was }

  test "pass and crew pages open their custom product page, with the campaign token" do
    assert_equal :epic, AppLinks.product_page_for("/epic-pass-resorts")
    assert_equal :ikon, AppLinks.product_page_for("/ikon-pass-resorts")
    assert_equal :crews, AppLinks.product_page_for("/crew/abcd1234")
    assert_equal :crews, AppLinks.product_page_for("/plan")
    assert_nil AppLinks.product_page_for("/resorts/vail")
    assert_equal :colorado, AppLinks.product_page_for("/colorado-snow-totals")
    assert_equal :utah, AppLinks.product_page_for("/best-time-to-ski-in-utah")
    assert_equal :tahoe, AppLinks.product_page_for("/lake-tahoe-ski-forecast-this-weekend")
    url = AppLinks.app_store_url("web-header", page: :epic)
    assert_equal "https://apps.apple.com/app/apple-store/id6840412790?pt=128066961&ct=web-header&mt=8&ppid=aadcfa12-4621-4fdc-b5ce-ef192339dab6", url
    assert_equal "https://apps.apple.com/app/id6840412790", AppLinks.app_store_url
    assert_equal "https://apps.apple.com/app/id6840412790?ppid=3af9f830-93c6-448b-92b5-ad69f2dd8ee8", AppLinks.app_store_url(page: :crews)
  end
end
