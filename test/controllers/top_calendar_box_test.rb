require "test_helper"

# Focus 12/10: the calendar box sits right after the short answer on the Christmas pages and two guides
# that ChatGPT and Christmas searchers land on.
class TopCalendarBoxTest < ActionDispatch::IntegrationTest
  def assert_box_after_answer(answer_marker)
    assert_response :success
    assert_select "aside[data-placement=calendar_cta] input[type=email]", 1
    assert_select "#calendar_cta_email", 1
    body = response.body
    assert body.index(answer_marker) < body.index("calendar-cta-heading"), "short answer must stay first (#{request.path})"
    assert body.index("calendar-cta-heading") < body.index("<h2"), "box should sit above the first section (#{request.path})"
  end

  test "christmas pages put the calendar box right after the short answer" do
    get christmas_skiing_path
    assert_box_after_answer('class="tldr')
    ChristmasTown.slugs.each do |slug|
      get christmas_town_path(slug)
      assert_box_after_answer('class="tldr')
    end
  end

  test "holiday and colorado family guides put the box after the short answer and keep the planner box" do
    %w[holiday-ski-trips colorado-ski-resorts-for-families].each do |slug|
      get guide_path(slug)
      assert_box_after_answer('class="tldr')
      assert_select "#ski-trip-planner-form", 1
    end
    get guide_path("holiday-ski-trips")
    assert_select "#guide-inline_signup_email", 1
  end
end
