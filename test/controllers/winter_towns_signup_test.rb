require "test_helper"

class WinterTownsSignupTest < ActionDispatch::IntegrationTest
  test "winter town pages put the calendar email box right after the short answer" do
    %w[breckenridge vail].each do |slug|
      get winter_town_path(slug)
      assert_response :success
      assert_select "aside[data-placement=calendar_cta] input[type=email]", 1
      body = response.body
      assert body.index('class="tldr') < body.index("calendar-cta-heading"), "short answer must stay first (#{slug})"
      assert body.index("calendar-cta-heading") < body.index("<h2"), "box should sit above the first section (#{slug})"
    end
  end
end
