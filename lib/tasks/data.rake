namespace :data do
  desc "Delete one person's data for a /delete-my-data request (DataDeletion). Dry run unless CONFIRM=yes"
  task :delete, [ :email ] => :environment do |_, args|
    abort "usage: bin/rails \"data:delete[email@example.com]\"" if args[:email].blank?
    p = DataDeletion.plan(args[:email])
    puts "Email signups and alerts: #{p[:subscribers].count}"
    puts "Crew memberships: #{p[:crew_members].count}"
    puts "Email events: #{p[:email_events].count}"
    puts "Founding member payments (kept for accounting): #{p[:founding_members].count}"
    puts "PostHog person to delete by hand: #{p[:analytics_id]}"
    next puts("Dry run. Re-run with CONFIRM=yes to delete.") unless ENV["CONFIRM"] == "yes"
    DataDeletion.delete!(args[:email])
    puts "Deleted. Reply to the request to confirm."
  end
end
