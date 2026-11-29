# "Who's in?" for the crew's top resort this week, and who invited whom (a simple credit, no points).
class AddRsvpAndInvitesToCrewMembers < ActiveRecord::Migration[8.1]
  def change
    add_column :crew_members, :rsvp, :string
    add_column :crew_members, :rsvp_resort_id, :integer
    add_column :crew_members, :rsvp_at, :datetime
    add_column :crew_members, :invited_by_id, :integer
    add_index :crew_members, :invited_by_id
  end
end
