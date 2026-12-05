namespace :search do
  desc "Queue a 30-day Google/Bing backfill when a connected source has no data yet (runs on deploy)"
  task backfill_if_empty: :environment do
    missing = []
    missing << "google" if SearchConsole.configured? && !SearchStat.exists?(source: "google")
    missing << "bing" if BingWebmaster.configured? && !SearchStat.exists?(source: "bing")
    if missing.any?
      SearchStatsSyncJob.perform_later(days: 30)
      puts "queued 30-day search backfill (missing: #{missing.join(", ")})"
    end
  end
end

namespace :seo do
  desc "Apply new entries from db/seo_proposals.yml through ChangeGuard (runs on deploy)"
  task apply_proposals: :environment do
    proposals = YAML.load_file(Rails.root.join("db/seo_proposals.yml")) || []
    proposals.each do |p|
      p = p.transform_keys(&:to_s)
      opts = { approved: p["approved"] == true, goal: p["goal"], questions: p["questions"], shipped_on: p["shipped_on"] }
      existing = SiteChange.find_by(path: p["path"], kind: p["kind"], after_value: p["value"])
      # An entry skipped before it was marked as an AI-citation change gets a second look under the citation rule.
      if existing
        next unless existing.status == "skipped" && p["goal"] == "citation" && !existing.citation?
        change = existing.decide!(**opts)
      else
        # approved: true only for changes Justin OKd in chat (e.g. a merged proposal branch for a protected page).
        change = SiteChange.propose!(path: p["path"], kind: p["kind"], value: p["value"], reason: p["reason"], origin: p["origin"] || "claude", **opts)
      end
      puts "#{change.status}: #{change.kind} #{change.path} (#{change.result["guard"]})"
    end
  end
end
