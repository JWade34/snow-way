require "test_helper"

class WeekendPageTest < ActionDispatch::IntegrationTest
  test "weekend forecast page renders with a dated answer, table and FAQ schema" do
    get "/ski-forecast-this-weekend"
    assert_response :success
    assert_includes response.body, "Ski forecast this weekend: #{WeekendForecast.new.label}"
    assert_includes response.body, "As of #{Date.current.strftime("%B %-d, %Y")}"
    assert_includes response.body, "FAQPage"
    get "/where-is-it-snowing"
    assert_includes response.body, "/ski-forecast-this-weekend"
  end

  test "regional weekend pages scope to their resorts" do
    get "/colorado-ski-forecast-this-weekend"
    assert_response :success
    assert_includes response.body, "Colorado ski forecast this weekend"
    assert_not_includes response.body, ">Alyeska<"
    get "/utah-ski-forecast-this-weekend"
    assert_response :success
    get "/nowhere-ski-forecast-this-weekend"
    assert_response :not_found
  end
end
