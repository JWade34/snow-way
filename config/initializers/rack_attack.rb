# Abuse protection at the middleware, matching the JM site (mckelvey-hub) after its 10/14 bot scan, and written here
# after the 12/2 signup bombing (~80 strangers' addresses fed into the email form).
#
# Everything keys on the REAL visitor IP. On Railway, request.remote_ip is one of ~20 rotating internal proxies
# (100.64.x.x), so Rails' own `rate_limit` lets one bot through at ~20x the intended rate.
#
# Counters live in Rails.cache (Solid Cache in production). Tests use :null_store, which turns every throttle off;
# tests that exercise limits swap in a MemoryStore.
class Rack::Attack
  class Request < ::Rack::Request
    # Obvious vulnerability-scanner probes. Nothing on this site lives here.
    SCANNER_PATH = %r{\.(php|asp|aspx|jsp|cgi|env)\b|/\.(git|env|aws|ssh)|/wp-(admin|login|content|includes)|/phpmyadmin|/cgi-bin}i

    # Railway: X-Forwarded-For is "<visitor>, <railway-edge>", so the visitor is the FIRST entry.
    def client_ip
      @client_ip ||= get_header("HTTP_X_FORWARDED_FOR").to_s.split(",").first.to_s.strip.presence || ip
    end

    def normalized_path
      @normalized_path ||= path.to_s.downcase.sub(%r{/+\z}, "").sub(/\.(html|json|turbo_stream)\z/, "").presence || "/"
    end

    def write? = !(get? || head? || options?)
    # Forms that email someone: the signup form emails the address it's given, the sponsor form emails Justin.
    def email_form_post? = post? && %w[/subscribers /sponsor].include?(normalized_path)
    # Crew, trip and plan writes (several taps a minute is normal). Background app calls (alerts inbox, push setup)
    # and click tracking are left out so people sharing a phone carrier's IP never trip it.
    BACKGROUND_PREFIXES = %w[/admin /unsubscribe/ /weekly/ /app_notifications /push_subscriptions /t/].freeze
    def app_write? = write? && !email_form_post? && BACKGROUND_PREFIXES.none? { |p| normalized_path.start_with?(p) }
    def admin_request? = normalized_path.start_with?("/admin")
    # Both ways a crew gets made: "Start a crew" (/crew) and "Send to the crew" on a trip plan (/plan).
    def crew_create? = post? && %w[/crew /plan].include?(normalized_path)
    def scanner_probe? = SCANNER_PATH.match?(path.to_s)

    def submitted_email
      return @submitted_email if defined?(@submitted_email)
      scope = params["subscriber"] || params["inquiry"]
      raw = scope["email"] if scope.is_a?(Hash)
      @submitted_email = raw.is_a?(String) ? raw.strip.downcase.presence : nil
    rescue StandardError # unparseable body: no email to key on
      @submitted_email = nil
    end
  end

  BLOCKED_IPS = ENV.fetch("BLOCKED_IPS", "").split(",").map(&:strip).reject(&:empty?).to_set.freeze
  blocklist("blocked ips") { |req| BLOCKED_IPS.include?(req.client_ip) }

  # Three scanner-path probes in 10 minutes bans the IP from the whole site for an hour.
  blocklist("scanner ban") do |req|
    Fail2Ban.filter("scanner:#{req.client_ip}", maxretry: 3, findtime: 10.minutes, bantime: 1.hour) { req.scanner_probe? }
  end

  # Email forms: ~5 per 10 minutes per visitor, and per address so a bot can't flood one person's inbox.
  throttle("forms/ip",        limit: 5,  period: 10.minutes) { |r| r.client_ip       if r.email_form_post? }
  throttle("forms/email",     limit: 3,  period: 1.hour)     { |r| r.submitted_email if r.email_form_post? }
  throttle("forms/email/day", limit: 8,  period: 1.day)      { |r| r.submitted_email if r.email_form_post? }

  # Everything else that writes: generous for real people, stops a script hammering crews and trips.
  throttle("writes/ip",       limit: 120, period: 10.minutes) { |r| r.client_ip if r.app_write? }
  # Making crews: 21 were made in 2 seconds by a script on 12/11. Two in 2 seconds still lets a double tap through
  # (create answers it with the same crew); 10 an hour is far more than any real person makes.
  throttle("crews/create/burst", limit: 2,  period: 2)       { |r| r.client_ip if r.crew_create? }
  throttle("crews/create/hour",  limit: 10, period: 1.hour)  { |r| r.client_ip if r.crew_create? }
  # Background app calls and click tracking: very loose (a carrier IP can hold many phones), just a ceiling.
  throttle("background/ip",   limit: 600, period: 10.minutes) { |r| r.client_ip if r.write? && !r.app_write? && !r.email_form_post? && !r.admin_request? }

  # Admin is behind a password: 60 requests a minute, and 10 wrong passwords in 10 minutes bans the IP for an hour
  # (failures are counted by Admin::BaseController via record_failed_admin_login).
  throttle("admin/ip",        limit: 60, period: 1.minute)   { |r| r.client_ip if r.admin_request? }
  blocklist("admin password ban") { |req| req.admin_request? && Fail2Ban.banned?("admin:#{req.client_ip}") }

  def self.record_failed_admin_login(request)
    ip = Request.new(request.env).client_ip
    Fail2Ban.filter("admin:#{ip}", maxretry: 10, findtime: 10.minutes, bantime: 1.hour) { true }
  end

  self.blocklisted_responder = ->(_request) { [ 403, { "content-type" => "text/plain" }, [ "Forbidden\n" ] ] }
  self.throttled_responder = lambda do |request|
    retry_after = (request.env["rack.attack.match_data"] || {})[:period].to_i
    [ 429, { "content-type" => "text/plain", "retry-after" => retry_after.to_s }, [ "Too many requests. Try again later.\n" ] ]
  end
end

ActiveSupport::Notifications.subscribe(/\A(throttle|blocklist)\.rack_attack\z/) do |_name, _start, _finish, _id, payload|
  request = payload[:request]
  attack = Rack::Attack::Request.new(request.env)
  Rails.logger.warn "[Rack::Attack] #{request.env['rack.attack.match_type']} #{request.env['rack.attack.matched']} " \
                    "ip=#{attack.client_ip} #{request.request_method} #{request.path}"
end
