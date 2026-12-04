# Simple daily counters for the Monday scoreboard, kept in our own database (no personal data):
#   share_visit      visits that arrive on a utm_source=share link (key: utm_campaign, e.g. storm_card)
#   share_click      taps on a share or crew invite button (key: where, e.g. crew_invite or resort)
#   forecaster_click clicks through to a partner forecaster's site (key: forecaster's site name)
class DailyTally < ApplicationRecord
  KINDS = %w[share_visit share_click forecaster_click].freeze
  BOT = /bot|crawl|spider|slurp|headless|preview|facebookexternalhit|whatsapp|telegram|discord|slack/i

  validates :kind, inclusion: { in: KINDS }

  def self.bump(kind, key, on: Date.current)
    return unless KINDS.include?(kind)
    key = key.to_s.squish.downcase.gsub(/[^a-z0-9 _'.-]/, "").first(60)
    upsert({ counted_on: on, kind: kind, key: key, count: 1, created_at: Time.current, updated_at: Time.current },
           unique_by: %i[counted_on kind key], on_duplicate: Arel.sql("count = daily_tallies.count + 1, updated_at = excluded.updated_at"))
  end

  # { "storm_card" => 12, ... } for one kind over a date range, biggest first.
  def self.by_key(kind, range) = where(kind: kind, counted_on: range).group(:key).sum(:count).sort_by { |_, v| -v }.to_h

  def self.total(kind, range) = where(kind: kind, counted_on: range).sum(:count)
end
