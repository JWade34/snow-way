# Justin's test crews (he listed them in chat on 2026-12-04 and asked to delete them). Matched by name and made before
# Dec 2, so a real crew with the same name later is never touched. Destroying a crew also removes its members and
# trips; its push subscriptions just lose the crew link.
class DeleteJustinTestCrews < ActiveRecord::Migration[8.1]
  NAMES = [ "Ventura shredders", "Jonny ski", "Powder Hounds", "Red shred", "Mountain dreamers", "West Coast Best Coast",
            "Brighton trip", "Vail 2005" ].freeze

  def up
    scope = Crew.where(created_at: ...Time.utc(2026, 12, 2)).where("name IN (?) OR name LIKE ?", NAMES, "Beard Bros%")
    names = scope.pluck(:name)
    scope.find_each(&:destroy)
    say "Deleted #{names.size} test crews: #{names.join(", ")}"
  end

  def down = raise(ActiveRecord::IrreversibleMigration)
end
