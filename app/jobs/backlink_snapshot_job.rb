# Weekly: how many quality sites link to snowway.app (Monday email and loop.json). No-op without DataForSEO.
class BacklinkSnapshotJob < ApplicationJob
  queue_as :default

  def perform = BacklinkSnapshot.record!
end
