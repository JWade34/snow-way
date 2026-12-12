require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get root_url
    assert_response :success
  end

  test "lists the most measured new snow in the last 24 hours, fresh readings only" do
    resorts(:vail).update_columns(measured_24h_in: 7, measured_at: 1.hour.ago)
    resorts(:alyeska).update_columns(measured_24h_in: 12, measured_at: 8.hours.ago) # stale: left out
    get root_url
    assert_select "#fresh-five"
    assert_select "section[aria-labelledby=fresh-five] li", 1
    assert_includes response.body, "got the most new snow in the last 24 hours"
  end

  test "no fresh-snow list when nothing measurable fell" do
    get root_url
    assert_select "#fresh-five", 0
  end
end
