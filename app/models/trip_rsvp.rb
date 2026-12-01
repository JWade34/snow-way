class TripRsvp < ApplicationRecord
  STATUSES = { "in" => "I'm in", "maybe" => "Maybe", "out" => "Can't make it" }.freeze

  belongs_to :trip
  belongs_to :crew_member

  validates :status, inclusion: { in: STATUSES.keys }
  validates :crew_member_id, uniqueness: { scope: :trip_id }
end
