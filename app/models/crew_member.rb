class CrewMember < ApplicationRecord
  belongs_to :crew
  belongs_to :invited_by, class_name: "CrewMember", optional: true
  has_many :invitees, class_name: "CrewMember", foreign_key: :invited_by_id, inverse_of: :invited_by, dependent: :nullify

  RSVPS = { "in" => "I'm in", "maybe" => "Maybe", "out" => "Can't make it" }.freeze
  RSVP_DAYS = 7 # an answer counts for the resort it was given for, for a week

  validates :member_token, presence: true, uniqueness: { scope: :crew_id }
  validates :name, length: { maximum: 30 }
  validates :pass, inclusion: { in: Resort::PICKABLE_PASSES.keys + [ "none" ] }, allow_nil: true
  validates :rsvp, inclusion: { in: RSVPS.keys }, allow_nil: true
  validates :home_airport, format: { with: /\A[A-Z]{3}\z/ }, allow_nil: true
  has_many :trip_rsvps, dependent: :destroy
  has_many :ski_days, class_name: "CrewSkiDay", dependent: :destroy
  has_many :ride_tags, foreign_key: :inviter_id, inverse_of: :inviter, dependent: :destroy
  has_many :claimed_ride_tags, class_name: "RideTag", foreign_key: :claimed_by_id, inverse_of: :claimed_by, dependent: :nullify
  has_many :created_trips, class_name: "Trip", foreign_key: :created_by_id, inverse_of: :created_by, dependent: :nullify

  # Optional email for trip and crew updates (asked after joining, never required). Unsubscribe is per member.
  validates :email, length: { maximum: 254 }, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_nil: true
  def emailable? = email.present? && email_unsubscribed_at.nil?
  def self.emailable = where.not(email: nil).where(email_unsubscribed_at: nil)

  def pass_label = Resort::PICKABLE_PASSES[pass] || "No pass"
  def display_name = name.presence || "A friend"
  # Joined automatically from an invite and hasn't added a name or pass yet.
  def guest? = name.blank? && pass.nil? && rsvp.nil? && trip_rsvps.none? && created_trips.none?

  # This member's answer to "Who's in?" for that resort, if it's from the last week.
  def rsvp_for(resort)
    rsvp if resort && rsvp_resort_id == resort.id && rsvp_at && rsvp_at > RSVP_DAYS.days.ago
  end
end
