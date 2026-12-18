# One-time cleanup, part 2 (Justin's OK, 12/17): the same 12/11 21:03 UTC burst was a security scanner. Besides the 15
# plain "Lost Valley" crews (removed by RemoveScriptedLostValleyCrews), it made 6 whose names it had tampered with
# ("Lost Valley')", "Lost Valleyxh3probe9"...). Same rules: that 10-second window, one member, no trips or ski days,
# and nothing runs if more than 6 match.
class RemoveScannerLostValleyCrews < ActiveRecord::Migration[8.1]
  WINDOW = Time.utc(2026, 12, 11, 21, 3, 10)..Time.utc(2026, 12, 11, 21, 3, 20)

  def up
    crews = Crew.where(created_at: WINDOW).where("name LIKE ?", "Lost Valley%").where.not(name: "Lost Valley")
                .includes(:members, :trips).select do |crew|
      crew.members.size == 1 && crew.trips.empty? && crew.members.first.ski_days.empty?
    end
    if crews.size > 6
      say "Expected at most 6 scanner crews, found #{crews.size}: skipped"
      return
    end
    crews.each(&:destroy!)
    say "Removed #{crews.size} scanner Lost Valley crews"
  end

  def down; end
end
