# One-time cleanup (Justin's OK, 12/17): a script made 21 one-person "Lost Valley" crews in about 2 seconds on
# 2026-12-11 at 21:03 UTC. Only crews matching all of that are removed, and nothing runs if more than 21 match.
class RemoveScriptedLostValleyCrews < ActiveRecord::Migration[8.1]
  WINDOW = Time.utc(2026, 12, 11, 21, 3, 10)..Time.utc(2026, 12, 11, 21, 3, 20)

  def up
    crews = Crew.where(name: "Lost Valley", created_at: WINDOW).includes(:members, :trips).select do |crew|
      crew.members.size == 1 && crew.trips.empty? && crew.members.first.ski_days.empty?
    end
    if crews.size > 21
      say "Expected at most 21 scripted crews, found #{crews.size}: skipped"
      return
    end
    crews.each(&:destroy!)
    say "Removed #{crews.size} scripted Lost Valley crews"
  end

  def down
    # The crews were empty test traffic: nothing to put back.
  end
end
