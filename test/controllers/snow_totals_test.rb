require "test_helper"

class SnowTotalsTest < ActionDispatch::IntegrationTest
  test "ranks resorts by measured new snow and leaves stale readings out" do
    resorts(:vail).update_columns(measured_12h_in: 6, measured_24h_in: 7, measured_48h_in: 9, measured_at: 1.hour.ago)
    get "/snow-totals"
    assert_response :success
    assert_includes response.body, "Vail has the most new snow"
    assert_select "table tbody tr", 1

    resorts(:vail).update_columns(measured_at: 9.hours.ago)
    get "/colorado-snow-totals"
    assert_response :success
    assert_select "table", 0
  end

  test "unknown regions 404" do
    get "/nowhere-snow-totals"
    assert_response :not_found
  end
end
