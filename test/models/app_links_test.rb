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
    url = AppLinks.app_store_url("web-header", page: :epic)
    assert_equal "https://apps.apple.com/app/apple-store/id6840412790?pt=128066961&ct=web-header&mt=8&ppid=c0cb2018-edcd-4513-8c46-24d46ce826ad", url
    assert_equal "https://apps.apple.com/app/id6840412790", AppLinks.app_store_url
    assert_equal "https://apps.apple.com/app/id6840412790?ppid=b9122c01-f859-48aa-aedf-54c246d2ffb4", AppLinks.app_store_url(page: :crews)
  end
end
