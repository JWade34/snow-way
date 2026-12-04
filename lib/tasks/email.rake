namespace :email do
  desc "Heads-up email about occasional tips and deals (HeadsUpEmail). Dry run unless CONFIRM=yes"
  task heads_up: :environment do
    puts "#{HeadsUpEmail.people.size} people signed up before the consent change; #{HeadsUpEmail.pending.size} haven't had the heads-up."
    next puts("Dry run. Re-run with CONFIRM=yes to send.") unless ENV["CONFIRM"] == "yes"
    puts "Queued #{HeadsUpEmail.deliver!} heads-up emails."
  end
end
