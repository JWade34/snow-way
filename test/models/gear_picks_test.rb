require "test_helper"

class GearPicksTest < ActiveSupport::TestCase
  test "every guide mapped to a gear row exists, and so does every guide the rows link to" do
    GearPicks::GUIDES.each_key { |slug| assert Guide.find(slug), "missing guide #{slug}" }
    GearPicks::GUIDES.values.uniq.each { |pick| assert Guide.find(pick.guide[1]), "missing linked guide #{pick.guide[1]}" }
  end

  test "gear guides with their own product links get no extra row" do
    assert_nil GearPicks.for_guide("best-heated-socks")
    assert_equal GearPicks::LEARN, GearPicks.for_guide("how-to-ski")
  end
end
