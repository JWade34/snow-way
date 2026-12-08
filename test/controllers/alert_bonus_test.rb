require "test_helper"

# The storm alert box on the snow pages also sends the free Powder Calendar PDF (the best-converting offer).
class AlertBonusTest < ActionDispatch::IntegrationTest
  test "the snow pages' alert box offers the PDF and the guarded resort page keeps the plain box" do
    get where_is_it_snowing_path
    assert_select "#alert-form input[name='subscriber[magnet]'][value=powder-calendar]", 1
    assert_select "#alert-form input[type=submit][value='Get alerts + free PDF']", 1

    get resort_path(resorts(:vail))
    assert_select "#alert-form input[name='subscriber[magnet]']", 0
  end

  test "signing up in the alert box shows the PDF download in that box" do
    post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "bonus@snowfan.net", magnet: "powder-calendar", form_target: "alert-form" } }, headers: { "Accept" => "text/vnd.turbo-stream.html" }
    assert_response :success
    assert_match 'target="alert-form"', response.body
    assert_match "Download the PDF", response.body
    assert Subscriber.exists?(email: "bonus@snowfan.net", source: "powder-calendar")

    post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "bonus2@snowfan.net", magnet: "powder-calendar", form_target: "elsewhere" } }, headers: { "Accept" => "text/vnd.turbo-stream.html" }
    assert_match 'target="powder-calendar-form"', response.body, "only the alert box can be the target"
  end
end
