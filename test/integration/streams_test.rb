require "test_helper"

# A page's notifications subscribe to its own streams only, and only a user's own signal is theirs to show or close
class StreamsIntegrationTest < ActionDispatch::IntegrationTest
  setup { Signum.config.current_user = -> { Current.user } }

  teardown do
    Signum.config.current_user = -> {}
    Signum.config.groups = -> { [] }
  end

  class Current < ActiveSupport::CurrentAttributes
    attribute :user
  end

  test "the notifications component subscribes to the user's, every page's, the groups' and the keys' streams" do
    Current.user = users(:one)
    Signum.config.groups = -> { [teams(:red)] }
    html = ApplicationController.render(Signum::Notifications::Component.new(["session-1"]), layout: false)
    names = html.scan(/signed-stream-name="([^"]+)"/).flatten.map { |signed| Turbo::StreamsChannel.verified_stream_name(CGI.unescapeHTML(signed)) }

    expected = [[users(:one), :signals], [:signals, "all"], [teams(:red), :signals], [:signals, "session-1"]]
    assert_equal expected.map { |stream| Turbo::StreamsChannel.send(:stream_name_from, stream) }, names
    assert_not_includes names, "signals"
    assert_includes html, %(id="#{Signum.config.balloon_notifications_container_id.call("all")}")
  end

  test "another user's signal can't be shown or closed" do
    signal = Signum.info(users(:two), text: "Theirs")
    state = signal.reload.state
    Signum.config.current_user = -> { users(:one) }

    post "/signum/signal/close", params: {signal: {id: signal.id}}
    assert_response :not_found
    assert_equal state, signal.reload.state

    Signum.config.current_user = -> { users(:two) }
    post "/signum/signal/close", params: {signal: {id: signal.id}}
    assert_response :ok
    assert_equal "closed", signal.reload.state
  end
end
