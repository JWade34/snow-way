# Turns Justin's voice-to-text ramble about a resort into a clean take and tips, in his own voice.
# Never adds facts: only what he said, tidied. Needs ANTHROPIC_API_KEY (Railway). Justin reviews before saving.
class DictationTidy
  MODEL = "claude-opus-5-5"
  Result = Data.define(:take, :tips)

  SYSTEM = <<~PROMPT.freeze
    You edit dictated notes from Justin McKelvey, a snowboarder and former Vail and Salt Lake City local, about a ski resort he has ridden.
    The notes came from voice-to-text, so expect filler words, repeats, run-on sentences and misheard words.

    Rewrite them into:
    - take: his story and opinion of the resort, 60 to 180 words, first person, in his voice. Keep his specific details
      (dates, runs, lifts, snow amounts, who he was with, what surprised him). Keep his opinions, even blunt ones.
    - tips: 0 to 5 short practical tips he actually gave (parking, timing, where to eat, which lift first). One sentence each.

    Rules:
    - Use only what he said. Never add a fact, number, name, run or claim that is not in the notes. If a word looks
      misheard and you cannot tell what he meant, leave that detail out.
    - Short plain sentences. No em dashes or en dashes. No marketing words (nestled, boasts, world-class, paradise, epic
      only if he said it). Sound like a person talking to a friend, not a brochure.
    - Do not put tips inside the take.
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

  def self.configured? = ENV["ANTHROPIC_API_KEY"].present?

  def self.call(resort_name:, notes:, client: Anthropic::Client.new)
    message = client.beta.messages.create(
      model: MODEL,
      max_tokens: 4000,
      system_: SYSTEM,
      output_config: { effort: "low", format: { type: "json_schema", schema: SCHEMA } },
      messages: [ { role: "user", content: "Resort: #{resort_name}\n\nDictated notes:\n#{notes}" } ],
      fallbacks: "default",
      betas: [ "server-side-fallback-2026-07-01" ]
    )
    raise "Claude declined to rewrite this (#{message.stop_reason})" unless message.stop_reason.to_s == "end_turn"

    text = message.content.select { |b| b.type == :text }.map(&:text).join
    data = JSON.parse(text)
    clean = ->(s) { s.to_s.gsub(/\s*[—–]\s*/, ", ").strip }
    Result.new(take: clean.(data["take"]), tips: Array(data["tips"]).map(&clean).reject(&:blank?).first(5))
  end
end
