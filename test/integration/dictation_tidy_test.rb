require "test_helper"
require "minitest/mock"

class DictationTidyTest < ActionDispatch::IntegrationTest
  setup do
    @previous = ENV.to_h.slice("ADMIN_PASSWORD", "ANTHROPIC_API_KEY")
    ENV["ADMIN_PASSWORD"] = "test-admin-password-123"
    @auth = { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("justin", "test-admin-password-123") }
    @slug = Resort.first.slug
  end

  teardown { %w[ADMIN_PASSWORD ANTHROPIC_API_KEY].each { |k| ENV[k] = @previous[k] } }

  test "edit page has the dictation box" do
    get "/admin/resorts/#{@slug}/edit", headers: @auth
    assert_response :success
    assert_includes response.body, "Clean it up"
  end

  test "tidy says how to turn it on when there is no key" do
    old = ENV.delete("OPENAI_API_KEY")
    ENV.delete("ANTHROPIC_API_KEY")
    post "/admin/resorts/#{@slug}/tidy", params: { notes: "rode it" }, headers: @auth, as: :json
    assert_response :service_unavailable
  ensure
    ENV["OPENAI_API_KEY"] = old if old
  end

  test "tidy returns a clean take and tips, and saves nothing" do
    ENV["ANTHROPIC_API_KEY"] = "test"
    fake = DictationTidy::Result.new(take: "I rode here in March — it was deep.", tips: [ "Park early", "Lift 4 first" ])
    DictationTidy.stub(:call, fake) do
      assert_no_difference -> { ResortVisit.count } do
        post "/admin/resorts/#{@slug}/tidy", params: { notes: "um so I rode here in march" }, headers: @auth, as: :json
      end
    end
    assert_response :success
    assert_equal "Park early\nLift 4 first", response.parsed_body["tips"]
  end

  test "tidy needs admin" do
    post "/admin/resorts/#{@slug}/tidy", params: { notes: "x" }, as: :json
    assert_response :unauthorized
  end

  test "service strips dashes and keeps only text blocks" do
    block = Struct.new(:type, :text).new(:text, { take: "Deep day — best ever.", tips: [ "Go early – really" ] }.to_json)
    message = Struct.new(:stop_reason, :content).new(:end_turn, [ block ])
    client = Object.new
    client.define_singleton_method(:beta) { Struct.new(:messages).new(Struct.new(:m) { def create(**) = m }.new(message)) }
    r = DictationTidy.call(resort_name: "Vail", notes: "notes", client: client)
    assert_equal "Deep day, best ever.", r.take
    assert_equal [ "Go early, really" ], r.tips
  end

  test "with only an OpenAI key it uses OpenAI's strict JSON output" do
    old_a = ENV.delete("ANTHROPIC_API_KEY")
    old_o = ENV["OPENAI_API_KEY"]
    ENV["OPENAI_API_KEY"] = "test"
    sent = nil
    body = { "status" => "completed", "output" => [ { "type" => "message", "content" => [ { "type" => "output_text", "text" => { take: "Deep day — best ever.", tips: [ "Park early" ] }.to_json } ] } ] }
    DictationTidy.stub(:openai_post, ->(payload) { sent = payload; body }) do
      r = DictationTidy.call(resort_name: "Vail", notes: "um deep day")
      assert_equal "Deep day, best ever.", r.take
      assert_equal [ "Park early" ], r.tips
    end
    assert_equal "json_schema", sent[:text][:format][:type]
    assert_includes sent[:input], "um deep day"
    assert DictationTidy.configured?
  ensure
    ENV["ANTHROPIC_API_KEY"] = old_a if old_a
    old_o ? ENV["OPENAI_API_KEY"] = old_o : ENV.delete("OPENAI_API_KEY")
  end
end
