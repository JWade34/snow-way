# Once a day, after the trip alerts: invite nudges and storm pushes for small crews (CrewAlerts).
class CrewAlertJob < ApplicationJob
  queue_as :default

  def perform = CrewAlerts.run
end
