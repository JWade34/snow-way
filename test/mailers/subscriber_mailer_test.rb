require "test_helper"

class SubscriberMailerTest < ActionMailer::TestCase
  setup do
    @subscriber = Subscriber.create!(email: "mail@example.com", resort: resorts(:vail), threshold_inches: 6)
  end

  test "welcome email includes the download link and one-click unsubscribe headers" do
    mail = SubscriberMailer.welcome(@subscriber, "powder-calendar")
    assert_equal [ "mail@example.com" ], mail.to
    assert_match "Powder Calendar", mail.subject
    assert_match "/powder-calendar/download/#{@subscriber.token}", mail.html_part.body.to_s
    assert_match "/unsubscribe/#{@subscriber.token}", mail.header["List-Unsubscribe"].to_s
    assert_equal "List-Unsubscribe=One-Click", mail.header["List-Unsubscribe-Post"].to_s
  end

  test "powder alert names the resort and amount" do
    mail = SubscriberMailer.powder_alert(@subscriber, [ [ resorts(:vail), 14.2 ], [ resorts(:breckenridge), 9.0 ] ])
    assert_match "Vail forecast 14\"", mail.subject
    assert_match "Breckenridge", mail.html_part.body.to_s
  end

  test "storm emails link to our own trip pages, never straight to a merchant" do
    alert = SubscriberMailer.powder_alert(@subscriber, [ [ resorts(:vail), 14.2 ] ])
    weekly = SubscriberMailer.weekly_report(@subscriber, [ [ resorts(:vail), 14.2 ] ])
    [ alert, weekly ].each do |mail|
      [ mail.html_part.decoded, mail.text_part.decoded ].each do |body|
        assert_match "/resorts/vail/stay?checkin=", body
        assert_match "utm_campaign=storm_trip", body
        assert_match "may earn a commission", body
        assert_no_match(/amazon\.com|booking\.com|kayak\.com/, body)
      end
    end
  end

  test "no booking links for a resort closed today for weather" do
    vail = resorts(:vail)
    closed = { "vail" => [ { date: Date.current, note: "closed", source: "https://example.com" } ] }
    Resort.stub(:weather_closures, closed) do
      body = SubscriberMailer.powder_alert(@subscriber, [ [ vail, 14.2 ] ]).html_part.decoded
      assert_match "closed today for the storm", body
      assert_no_match "Find a room", body
      assert_nil StormTrip.pick([ [ vail, 14.2 ] ], utm: "x")
    end
  end

  test "a quiet week has no trip box" do
    assert_no_match "Make the trip", SubscriberMailer.weekly_report(@subscriber, [ [ resorts(:vail), 5.0 ] ]).html_part.decoded
  end

  test "weekly report lists the leaders, the subscriber's mountain and both opt-out links" do
    @subscriber.update!(weekly_report: true)
    mail = SubscriberMailer.weekly_report(@subscriber, [ [ resorts(:vail), 14.2 ], [ resorts(:breckenridge), 9.0 ] ], [ [ resorts(:vail), 14.2 ] ])
    assert_match "Vail leads with 14\"", mail.subject
    body = mail.html_part.body.to_s
    assert_match "Breckenridge", body
    assert_match "Your mountain", body
    assert_match "/weekly/#{@subscriber.token}", body
    assert_match "/unsubscribe/#{@subscriber.token}", mail.header["List-Unsubscribe"].to_s
  end
end
