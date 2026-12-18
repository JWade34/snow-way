require "test_helper"

class CrewCreateGuardsTest < ActionDispatch::IntegrationTest
  test "a second crew with a name you already have asks first, and can still be made" do
    post "/crew", params: { name: "Lost Valley", member_name: "Jo", pass: "epic" }
    first = Crew.last
    travel 3.minutes do
      assert_no_difference -> { Crew.count } do
        post "/crew", params: { name: "lost valley", member_name: "Jo", pass: "epic" }
      end
      assert_response :success
      assert_match "already in", response.body
      assert_match "/crew/#{first.token}", response.body
      assert_difference -> { Crew.count }, 1 do
        post "/crew", params: { name: "lost valley", member_name: "Jo", pass: "epic", same_name: "1" }
      end
    end
  end

  test "someone else's crew with the same name is never shown" do
    post "/crew", params: { name: "Lost Valley", member_name: "Jo", pass: "epic" }
    reset!
    assert_difference -> { Crew.count }, 1 do
      post "/crew", params: { name: "Lost Valley", member_name: "Sam", pass: "ikon" }
    end
  end

  test "rack attack stops a script making crews: 2 in 2 seconds, 10 an hour, per real IP" do
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    ip = { "X-Forwarded-For" => "7.7.7.7, 9.9.9.9" }
    travel_to Time.zone.parse("2026-12-18 10:00:00") do
      2.times { |i| post "/crew", params: { name: "Bot #{i}", member_name: "B" }, headers: ip }
      post "/crew", params: { name: "Bot 2", member_name: "B" }, headers: ip
      assert_response :too_many_requests
      post "/crew", params: { name: "Friend", member_name: "F" }, headers: { "X-Forwarded-For" => "8.8.8.8, 9.9.9.9" }
      assert_response :redirect
    end
  ensure
    Rack::Attack.cache.store = Rails.cache
  end
end
