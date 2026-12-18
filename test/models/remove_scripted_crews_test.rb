require "test_helper"
require Rails.root.join("db/migrate/20261218010000_remove_scripted_lost_valley_crews")
require Rails.root.join("db/migrate/20261218020000_remove_scanner_lost_valley_crews")

class RemoveScriptedCrewsTest < ActiveSupport::TestCase
  def crew(at:, members: 1, name: "Lost Valley")
    c = Crew.new(name: name, created_at: at)
    members.times { |i| c.members.build(member_token: SecureRandom.hex(16), name: "M#{i}") }
    c.save!
    c
  end

  test "removes only the one-person Lost Valley crews from the 12/11 burst" do
    burst = Time.utc(2026, 12, 11, 21, 3, 15)
    bots = 3.times.map { crew(at: burst) }
    real_pair = crew(at: burst, members: 2)
    later = crew(at: burst + 1.hour)
    other = crew(at: burst, name: "Ski")
    ActiveRecord::Migration.suppress_messages { RemoveScriptedLostValleyCrews.new.up }
    bots.each { |c| assert_not Crew.exists?(c.id) }
    [ real_pair, later, other ].each { |c| assert Crew.exists?(c.id) }
  end

  test "part 2 removes the scanner's tampered Lost Valley names from the same burst only" do
    burst = Time.utc(2026, 12, 11, 21, 3, 15)
    probes = [ "Lost Valley')", "Lost Valleyxh3probe9", "Lost Valley\"'),(ab.cd" ].map { |n| crew(at: burst, name: n) }
    plain = crew(at: burst + 1.hour, name: "Lost Valley)")
    pair = crew(at: burst, members: 2, name: "Lost Valley 2")
    ActiveRecord::Migration.suppress_messages { RemoveScannerLostValleyCrews.new.up }
    probes.each { |c| assert_not Crew.exists?(c.id) }
    [ plain, pair ].each { |c| assert Crew.exists?(c.id) }
  end
end
