require "test_helper"
require "minitest/mock"

class EmailHealthTest < ActiveSupport::TestCase
  test "tallies Resend's last events for SnowWay emails only, and counts dropped emails" do
    ENV["RESEND_API_KEY"] = "re_test"
    Rails.cache.delete("email_health:resend_events")
    rows = [ { "from" => "SnowWay <hello@snowway.app>", "last_event" => "delivered", "created_at" => "2026-12-03" },
             { "from" => "SnowWay <hello@snowway.app>", "last_event" => "bounced", "created_at" => "2026-12-02" },
             { "from" => "Other <hi@superdupr.com>", "last_event" => "delivered", "created_at" => "2026-12-03" } ]
    Resend::Emails.stub(:list, { object: "list", data: rows }) do
      result = EmailHealth.new.resend_events
      assert_equal 2, result[:count]
      assert_equal({ "delivered" => 1, "bounced" => 1 }, result[:events].to_h)
      assert_equal 1, EmailHealth.new.problems(result[:events].to_h)
    end
  ensure
    ENV.delete("RESEND_API_KEY")
    Rails.cache.delete("email_health:resend_events")
  end
end
