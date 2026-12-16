require "test_helper"
require "turbo/broadcastable/test_helper"

module Signum
  class ProgressTest < ActiveSupport::TestCase
    include ActionCable::TestHelper
    include Turbo::Broadcastable::TestHelper
    include ActiveSupport::Testing::TimeHelpers

    setup { freeze_time } # travel drops fractions of a second, which would blur `every`

    # assert_no_turbo_stream_broadcasts counts every broadcast of the test so far, not only the block's
    def assert_no_new_broadcasts(stream, &) = assert_empty capture_turbo_stream_broadcasts(stream, &)

    test "not shown before after" do
      progress = Signum.progress(users(:one), text: "Shipping", total: 10, after: 5)
      assert_no_new_broadcasts([users(:one), :signals]) { progress.advance(3) }
      refute progress.shown?
    end

    test "first change after the delay prepends the balloon, later ones replace it, throttled" do
      progress = Signum.progress(users(:one), text: "Shipping", total: 10, after: 5)
      travel 6.seconds
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.advance(3) }
      assert_equal [["prepend", Signum.config.balloon_notifications_container_id.call(users(:one))]],
        streams.map { |stream| [stream["action"], stream["target"]] }
      assert_includes streams.first.to_html, %(id="#{progress.balloon_id}")
      assert_includes streams.first.to_html, 'data-signum-notification-body-sticky-value="true"'
      assert progress.shown?

      assert_no_new_broadcasts([users(:one), :signals]) { progress.advance(1) } # within 0.5s
      travel 1.second
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.advance(1) }
      assert_equal [["replace", progress.balloon_id]], streams.map { |stream| [stream["action"], stream["target"]] }
      assert_includes streams.first.to_html, 'aria-valuenow="50"' # 5 of 10, the skipped advance carried
    end

    test "count, text and title changes are shown" do
      progress = Signum.progress(users(:one), text: "Shipping", total: 10, title: "Order 1", kind: "warning")
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.count = 2 }
      html = streams.first.to_html
      assert_includes html, 'aria-valuenow="20"'
      assert_includes html, "Shipping"
      assert_includes html, "Order 1"
      assert_includes html, "warning #{Signum.config.icons[:warning]}"

      travel 1.second
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.text = "Labels" }
      assert_includes streams.first.to_html, "Labels"
      travel 1.second
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.title = "Order 2" }
      assert_includes streams.first.to_html, "Order 2"
      assert_equal 2, progress.count
      assert_equal 10, progress.total
    end

    test "no records are written" do
      assert_no_difference("Signum::Signal.count") do
        progress = Signum.progress(users(:one), text: "Shipping", total: 2)
        progress.advance
        progress.finish
      end
    end

    test "finish shows 100% and lets the balloon close; close removes it; neither broadcasts if never shown" do
      progress = Signum.progress(users(:one), text: "Shipping", total: 10)
      progress.advance
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.finish } # ignores every
      assert_equal [["replace", progress.balloon_id]], streams.map { |stream| [stream["action"], stream["target"]] }
      assert_includes streams.first.to_html, 'aria-valuenow="100"'
      assert_includes streams.first.to_html, 'data-signum-notification-body-sticky-value="false"'

      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.close }
      assert_equal [["remove", progress.balloon_id]], streams.map { |stream| [stream["action"], stream["target"]] }

      unshown = Signum.progress(users(:one), text: "Shipping", total: 10, after: 5)
      unshown.advance
      assert_no_new_broadcasts([users(:one), :signals]) do
        unshown.finish
        unshown.close
      end
    end

    test "a key receiver broadcasts to the key's stream" do
      progress = Signum.progress("session-1", text: "x", total: 1)
      assert_turbo_stream_broadcasts([:signals, "session-1"], count: 1) { progress.advance }
      assert_equal [:signals, "session-1"], progress.stream
    end

    test "a group receiver broadcasts to the group's stream" do
      progress = Signum.progress(teams(:red), text: "x", total: 1)
      assert_turbo_stream_broadcasts([teams(:red), :signals], count: 1) { progress.advance }
    end

    test "each progress has its own balloon; replaces is kept; no receiver gives nil" do
      one = Signum.progress(users(:one), text: "x", total: 1)
      two = Signum.progress(users(:one), text: "x", total: 1, replaces: one)
      assert_not_equal one.balloon_id, two.balloon_id
      assert_equal one, two.replaces
      assert_nil Signum.progress(nil, text: "x", total: 1)
    end
  end
end
