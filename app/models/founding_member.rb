# People who bought the founding membership (Stripe Payment Link, recorded by the Stripe webhook). What they get is
# in FoundingOffer::PERKS. When Pro launches, these emails get it for the seasons promised there.
class FoundingMember < ApplicationRecord
  validates :email, :stripe_session_id, :paid_at, presence: true
  validates :stripe_session_id, uniqueness: true
end
