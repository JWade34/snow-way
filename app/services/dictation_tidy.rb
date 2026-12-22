# Turns Justin's voice-to-text ramble about a resort into a clean take and tips, in his own voice.
# Never adds facts: only what he said, tidied. Justin reviews before saving.
# Uses Claude when ANTHROPIC_API_KEY is set, otherwise OpenAI with the OPENAI_API_KEY already on Railway (12/22).
class DictationTidy
  MODEL = "claude-opus-5-5"
  OPENAI_MODEL = ENV.fetch("OPENAI_TIDY_MODEL", "gpt-4.1")
  Result = Data.define(:take, :tips)

  SYSTEM = <<~PROMPT.freeze
    You edit dictated notes from Justin McKelvey, a snowboarder and former Vail and Salt Lake City local, about a ski resort he has ridden.
    The notes came from voice-to-text, so expect filler words, repeats, run-on sentences and misheard words.

    Rewrite them into:
    - take: his story and opinion of the resort, at most 180 words, first person, in his voice. Short is fine:
      if he said little, the take is short. Never pad. Keep his specific details
      (dates, runs, lifts, snow amounts, who he was with, what surprised him). Keep his opinions, even blunt ones.
    - tips: 0 to 5 short practical tips he actually gave (parking, timing, where to eat, which lift first). One sentence each.

    Rules:
    - Use only what he said. Never add a fact, number, name, run or claim that is not in the notes. If a word looks
      misheard and you cannot tell what he meant, leave that detail out.
    - Short plain sentences. No em dashes or en dashes. No marketing words (nestled, boasts, world-class, paradise, epic
      only if he said it). Sound like a person talking to a friend, not a brochure.
    - Do not put tips inside the take. Anything practical (parking, which lift first, timing) goes in tips only.
    - Every sentence in the take must trace back to something he said. No added feelings, summaries or wrap-up
      lines he didn't say (no "it set up the whole day", "makes a huge difference", "that's what X is all about").
  PROMPT

  SCHEMA = {
    type: "object",
    properties: {
      take: { type: "string" },
      tips: { type: "array", items: { type: "string" } }
    },
    required: %w[take tips],
    additionalProperties: false
  }.freeze

  def self.configured? = ENV["ANTHROPIC_API_KEY"].present? || ENV["OPENAI_API_KEY"].present?

  def self.call(resort_name:, notes:, client: nil)
    prompt = "Resort: #{resort_name}\n\nDictated notes:\n#{notes}"
    text = client || ENV["ANTHROPIC_API_KEY"].present? ? claude_text(prompt, client || Anthropic::Client.new) : openai_text(prompt)
    data = JSON.parse(text)
    clean = ->(s) { s.to_s.gsub(/\s*[—–]\s*/, ", ").strip }
    Result.new(take: clean.(data["take"]), tips: Array(data["tips"]).map(&clean).reject(&:blank?).first(5))
  end

  def self.claude_text(prompt, client)
    message = client.beta.messages.create(
      model: MODEL,
      max_tokens: 4000,
      system_: SYSTEM,
      output_config: { effort: "low", format: { type: "json_schema", schema: SCHEMA } },
      messages: [ { role: "user", content: prompt } ],
      fallbacks: "default",
      betas: [ "server-side-fallback-2026-07-01" ]
    )
    raise "Claude declined to rewrite this (#{message.stop_reason})" unless message.stop_reason.to_s == "end_turn"

    message.content.select { |b| b.type == :text }.map(&:text).join
  end

  # OpenAI Responses API with a strict JSON schema, so the answer always has take and tips.
  def self.openai_text(prompt)
    body = openai_post(model: OPENAI_MODEL, instructions: SYSTEM, input: prompt,
                       text: { format: { type: "json_schema", name: "tidy", schema: SCHEMA, strict: true } })
    raise "OpenAI did not finish (#{body["status"]})" unless body["status"] == "completed"
    parts = Array(body["output"]).select { |o| o["type"] == "message" }.flat_map { |o| Array(o["content"]) }
    raise "OpenAI declined to rewrite this" if parts.any? { |c| c["type"] == "refusal" }
    parts.select { |c| c["type"] == "output_text" }.map { |c| c["text"] }.join
  end

  def self.openai_post(payload)
    uri = URI("https://api.openai.com/v1/responses")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.read_timeout = 90
    request = Net::HTTP::Post.new(uri, "Authorization" => "Bearer #{ENV["OPENAI_API_KEY"]}", "Content-Type" => "application/json")
    request.body = payload.to_json
    response = http.request(request)
    raise "OpenAI HTTP #{response.code}" unless response.code.to_i == 200
    JSON.parse(response.body)
  end
end
