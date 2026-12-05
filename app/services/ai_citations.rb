require "net/http"

# Asks AI answer engines the questions in config/ai_queries.yml and records whether they cite snowway.app.
# Every engine returns source URLs, so the check is objective: our domain is in the sources or it isn't.
# Engines without credentials are skipped.
#   perplexity          PERPLEXITY_API_KEY
#   chatgpt-search      DATAFORSEO_LOGIN/PASSWORD (ChatGPT with web search, via DataForSEO); OPENAI_API_KEY only when
#                       DataForSEO isn't set (the OpenAI project's spend cap failed every 11/29 check)
#   claude              DATAFORSEO_LOGIN/PASSWORD (Claude with web search, via DataForSEO)
#   gemini              DATAFORSEO_LOGIN/PASSWORD (Gemini with Google Search grounding, via DataForSEO)
#   google-ai-overview  DATAFORSEO_LOGIN/PASSWORD (the AI Overview on a live US Google results page)
#   google-ai-mode      DATAFORSEO_LOGIN/PASSWORD (Google AI Mode, US English)
#   grok                XAI_API_KEY (xAI Responses API + web search); skipped until the key is set
# Copilot has no API; it answers from Bing's index, which BING_WEBMASTER_API_KEY and IndexNow already cover.
# Meta AI and DeepSeek have no API that searches the web, so they can't be checked here; visits from them
# are still counted in AiReferral (meta-ai, deepseek).
module AiCitations
  QUERIES_FILE = Rails.root.join("config/ai_queries.yml")
  DOMAIN = "snowway.app".freeze

  module_function

  def queries
    YAML.load_file(QUERIES_FILE)
  end

  def engines
    {
      "perplexity" => (ENV["PERPLEXITY_API_KEY"].presence && method(:ask_perplexity)),
      "chatgpt-search" => (dataforseo? ? method(:ask_chatgpt) : (ENV["OPENAI_API_KEY"].presence && method(:ask_openai))),
      "claude" => (dataforseo? && method(:ask_claude)),
      "gemini" => (dataforseo? && method(:ask_gemini)),
      "google-ai-overview" => (dataforseo? && method(:ask_ai_overview)),
      "google-ai-mode" => (dataforseo? && method(:ask_ai_mode)),
      "grok" => (ENV["XAI_API_KEY"].presence && method(:ask_grok))
    }.select { |_, ask| ask }
  end

  def configured?
    engines.any?
  end

  def run!(on: Date.current)
    engines.each do |engine, ask|
      queries.each do |query|
        record(engine, query, on) { ask.call(query) }
      end
    end
  end

  def record(engine, query, on)
    check = AiCitationCheck.find_or_initialize_by(checked_on: on, engine: engine, query: query)
    result = yield
    ours = result[:sources].select { |u| u.to_s.include?(DOMAIN) }
    ours |= Array(result[:source_names]).select { |n| n.to_s.include?(DOMAIN) }
    check.update!(cited: ours.any?, mentioned: result[:text].to_s.match?(/snow ?way/i), snowway_urls: ours,
                  sources: result[:sources].first(20), answer_excerpt: result[:text].to_s.first(600), error: nil)
  rescue StandardError => e
    check.update!(cited: false, mentioned: false, error: e.message.first(250))
  end

  def ask_perplexity(query)
    body = post("https://api.perplexity.ai/chat/completions", ENV["PERPLEXITY_API_KEY"],
                model: ENV.fetch("PERPLEXITY_MODEL", "sonar"), max_tokens: 600,
                messages: [ { role: "user", content: query } ])
    { text: body.dig("choices", 0, "message", "content"),
      sources: Array(body["citations"]).presence || Array(body["search_results"]).map { |r| r["url"] } }
  end

  def ask_openai(query)
    responses_api("https://api.openai.com/v1/responses", ENV["OPENAI_API_KEY"], ENV.fetch("OPENAI_SEARCH_MODEL", "gpt-4.1-mini"), query)
  end

  # Grok with web search. Same Responses format as OpenAI. Only links in the answer count (its separate
  # citations list includes every page it read, cited or not).
  def ask_grok(query)
    responses_api("https://api.x.ai/v1/responses", ENV["XAI_API_KEY"], ENV.fetch("XAI_MODEL", "grok-4.7"), query)
  end

  def responses_api(url, key, model, query)
    body = post(url, key, model: model, tools: [ { type: "web_search" } ], input: query)
    message = Array(body["output"]).find { |o| o["type"] == "message" } || {}
    parts = Array(message["content"])
    { text: parts.map { |p| p["text"] }.join("\n"),
      sources: parts.flat_map { |p| Array(p["annotations"]) }.filter_map { |a| a["url"] }.uniq }
  end

  # Claude and Gemini with web search, through DataForSEO's LLM responses API (one login for every engine).
  # Model names match the hub's AI Search Program (ai-search-clients/*/client.yml) so scores are comparable.
  def ask_claude(query) = ask_llm("claude", ENV.fetch("CLAUDE_MODEL", "claude-sonnet-5-5"), query)
  def ask_gemini(query) = ask_llm("gemini", ENV.fetch("GEMINI_MODEL", "gemini-3.8-flash"), query)
  def ask_chatgpt(query) = ask_llm("chat_gpt", ENV.fetch("OPENAI_SEARCH_MODEL", "gpt-4.1-mini"), query)

  # Gemini's grounding links are Google redirects; the real site is in direct_url or the title (usually the domain).
  def ask_llm(engine, model, query)
    task = dataforseo("ai_optimization/#{engine}/llm_responses/live", user_prompt: query, model_name: model, web_search: true)
    sections = Array(task.dig("result", 0, "items")).flat_map { |i| Array(i["sections"]) }
    notes = sections.flat_map { |sec| Array(sec["annotations"]) }
    { text: sections.map { |sec| sec["text"] }.join("\n"), sources: notes.filter_map { |a| a["direct_url"].presence || a["url"] }.uniq,
      source_names: notes.filter_map { |a| a["title"] }.uniq }
  end

  # Google's AI Overview for the query (US, English). No overview on the page means not cited.
  def ask_ai_overview(query)
    task = dataforseo("serp/google/organic/live/advanced",
                      keyword: query, location_code: 2840, language_code: "en", load_async_ai_overview: true)
    items = Array(task.dig("result", 0, "items"))
    overview = items.find { |i| i["type"] == "ai_overview" }
    raise "no AI Overview shown for this query" unless overview
    { text: Array(overview["items"]).map { |i| i["text"] }.compact.join("\n").presence || overview["text"].to_s,
      sources: Array(overview["references"]).filter_map { |r| r["url"] }.uniq }
  end

  # Google AI Mode (US, English). Sources are the answer's references; links in the text count too.
  def ask_ai_mode(query)
    task = dataforseo("serp/google/ai_mode/live/advanced", keyword: query, location_code: 2840, language_code: "en")
    items = Array(task.dig("result", 0, "items")).select { |i| i["type"] == "ai_overview" }
    raise "no AI Mode answer returned" if items.empty?
    text = items.map { |i| i["markdown"].to_s }.join("\n")
    refs = items.flat_map { |i| Array(i["references"]) }
    { text: text, sources: (refs.filter_map { |r| r["url"] } + text.scan(%r{\((https?://[^)\s]+)\)}).flatten).uniq,
      source_names: refs.filter_map { |r| r["domain"] }.uniq }
  end

  def dataforseo?
    ENV["DATAFORSEO_LOGIN"].present? && ENV["DATAFORSEO_PASSWORD"].present?
  end

  def dataforseo(path, task)
    uri = URI("https://api.dataforseo.com/v3/#{path}")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.read_timeout = 120
    request = Net::HTTP::Post.new(uri, "Content-Type" => "application/json")
    request.basic_auth(ENV["DATAFORSEO_LOGIN"], ENV["DATAFORSEO_PASSWORD"])
    request.body = [ task ].to_json
    response = http.request(request)
    raise "HTTP #{response.code}" unless response.code.to_i == 200
    result = JSON.parse(response.body).dig("tasks", 0) || {}
    raise "DataForSEO #{result["status_code"]}: #{result["status_message"]}" unless result["status_code"] == 20000
    result
  end

  def post(url, key, payload)
    uri = URI(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.read_timeout = 90
    request = Net::HTTP::Post.new(uri, "Authorization" => "Bearer #{key}", "Content-Type" => "application/json")
    request.body = payload.to_json
    response = http.request(request)
    raise "HTTP #{response.code}: #{response.body.to_s.first(200)}" unless response.code.to_i == 200
    JSON.parse(response.body)
  end
end
