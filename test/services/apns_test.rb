require "test_helper"
require "minitest/mock"

class ApnsTest < ActiveSupport::TestCase
  Response = Struct.new(:status, :body) { def ok? = status == "200" }
  FakeConnection = Struct.new(:answer, :calls) do
    def push(*)
      self.calls += 1
      answer
    end
  end

  def with_connections(production:, development:)
    conns = { production: FakeConnection.new(production, 0), development: FakeConnection.new(development, 0) }
    Apns.stub(:connection, ->(env = Apns.primary_env) { conns[env] }) { yield conns }
  end

  def send_one = Apns.deliver(token: "a" * 64, title: "t", body: "b", url: "/", tag: "x")

  test "a sandbox token (Xcode build) that production rejects is retried on the sandbox server" do
    bad = Response.new("400", { "reason" => "BadDeviceToken" })
    with_connections(production: bad, development: Response.new("200", {})) do |c|
      result = send_one
      assert result.ok
      assert_not result.gone
      assert_equal [ 1, 1 ], [ c[:production].calls, c[:development].calls ]
    end
  end

  test "a production token is sent once, and a token both servers reject is gone" do
    with_connections(production: Response.new("200", {}), development: nil) do |c|
      assert send_one.ok
      assert_equal 0, c[:development].calls
    end
    bad = Response.new("400", { "reason" => "BadDeviceToken" })
    with_connections(production: bad, development: bad) { assert send_one.gone }
  end
end
