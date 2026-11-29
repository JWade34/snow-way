require "test_helper"
require "minitest/mock"

# Hub pages link the pages Google was slowest to find: resort weather pages, comparisons, data and pass pages.
class InternalLinksIntegrationTest < ActionDispatch::IntegrationTest
  test "state pages link each resort's weather page" do
    get "/ski-resorts/colorado"
    assert_response :success
    assert_select "a[href='/resorts/vail/weather']"
  end

  test "the weather hub links every resort's weather page" do
    WeatherData.stub(:fetch_for_resorts, []) do
      get "/weather"
    end
    assert_response :success
    Resort.find_each { |r| assert_select "a[href='/resorts/#{r.slug}/weather']" }
  end

  test "the guides hub links data studies and pass deadline pages" do
    get "/guides"
    assert_select "a[href='/when-do-ski-pass-prices-go-up']"
    assert_select "a[href='/ski-pass-blackout-dates']"
    assert_select "a[href='/powder-day-odds']"
  end

  test "the home page links the powder report and pass price dates" do
    get "/"
    assert_select "a[href='/powder-report']"
    assert_select "a[href='/when-do-ski-pass-prices-go-up']"
  end

  test "best-time pages link the resort's weather page" do
    get "/resorts/vail/best-time-to-ski"
    assert_select "a[href='/resorts/vail/weather']"
  end
end
