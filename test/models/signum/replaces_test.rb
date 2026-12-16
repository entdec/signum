require "test_helper"
require "turbo/broadcastable/test_helper"

module Signum
  class ReplacesTest < ActiveSupport::TestCase
    include ActionCable::TestHelper
    include Turbo::Broadcastable::TestHelper
    include ActiveSupport::Testing::TimeHelpers

    setup { freeze_time }

    # assert_no_turbo_stream_broadcasts counts every broadcast of the test so far, not only the block's
    def assert_no_new_broadcasts(stream, &)
      streams = capture_turbo_stream_broadcasts(stream, &)
      assert_empty streams.map { |turbo_stream| [turbo_stream["action"], turbo_stream["target"]] }
    end

    test "a signal replaces a shown progress" do
      progress = Signum.progress(users(:one), text: "Shipping", total: 1)
      progress.advance
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) do
        Signum.success(users(:one), text: "Shipped", replaces: progress)
      end
      assert_equal ["remove", progress.balloon_id], [streams.first["action"], streams.first["target"]]
      assert_equal %w[remove prepend prepend], streams.map { |stream| stream["action"] } # balloon + drawer item
    end

    test "replacing an unshown progress replaces what it replaces" do
      started = Signum.info(users(:one), text: "Started")
      progress = Signum.progress(users(:one), text: "Releasing", total: 1, after: 5, replaces: started)
      progress.advance # not shown yet
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) do
        Signum.success(users(:one), text: "Released", replaces: progress)
      end
      assert_equal started.balloon_id, streams.first["target"]
    end

    test "a progress replaces a signal when first shown" do
      started = Signum.info(users(:one), text: "Started")
      progress = Signum.progress(users(:one), text: "Releasing", total: 2, replaces: started)
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.advance }
      assert_equal [["remove", started.balloon_id], ["prepend", nil]], streams.map { |stream| [stream["action"], (stream["action"] == "remove") ? stream["target"] : nil] }

      travel 1.second
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { progress.advance }
      assert_equal %w[replace], streams.map { |stream| stream["action"] } # removed only when first shown
    end

    test "a progress closed before it was shown still stands for what it replaces" do
      started = Signum.info(users(:one), text: "Started")
      progress = Signum.progress(users(:one), text: "Releasing", total: 1, after: 5, replaces: started)
      progress.advance
      progress.close # never shown
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) do
        Signum.success(users(:one), text: "Released", replaces: progress)
      end
      assert_equal ["remove", started.balloon_id], [streams.first["action"], streams.first["target"]]
    end

    test "a progress is replaced only once" do
      progress = Signum.progress(users(:one), text: "Packing", total: 1)
      progress.advance
      Signum.success(users(:one), text: "Done", replaces: progress)
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) do
        Signum.info(users(:one), text: "Another", replaces: progress)
      end
      assert_equal %w[prepend prepend], streams.map { |stream| stream["action"] }
      assert_no_new_broadcasts([users(:one), :signals]) do
        progress.finish
        progress.close
      end
    end

    test "a progress replaced while running changes nothing more" do
      progress = Signum.progress(users(:one), text: "Packing", total: 3)
      progress.advance
      Signum.error(users(:one), text: "Failed", replaces: progress)
      travel 1.second
      assert_no_new_broadcasts([users(:one), :signals]) { progress.advance }
      assert_nil progress.on_screen_balloon_id
    end

    test "a finished progress still stands for its balloon; a closed one for nothing" do
      finished = Signum.progress(users(:one), text: "Packing", total: 1)
      finished.advance
      finished.finish
      assert_equal finished.balloon_id, finished.on_screen_balloon_id
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) do
        Signum.success(users(:one), text: "Packed", replaces: finished)
      end
      assert_equal ["remove", finished.balloon_id], [streams.first["action"], streams.first["target"]]

      closed = Signum.progress(users(:one), text: "Packing", total: 1)
      closed.advance
      closed.close
      assert_nil closed.on_screen_balloon_id
    end

    test "a progress replaces a progress, and a signal an unshown chain of them" do
      started = Signum.info(users(:one), text: "Started")
      first = Signum.progress(users(:one), text: "One", total: 1, after: 5, replaces: started)
      second = Signum.progress(users(:one), text: "Two", total: 1, after: 5, replaces: first)
      assert_equal started.balloon_id, second.on_screen_balloon_id
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) do
        Signum.success(users(:one), text: "Done", replaces: second)
      end
      assert_equal ["remove", started.balloon_id], [streams.first["action"], streams.first["target"]]
      assert_nil first.on_screen_balloon_id
      assert_nil second.on_screen_balloon_id

      shown = Signum.progress(users(:one), text: "Shown", total: 2)
      shown.advance
      after = Signum.progress(users(:one), text: "After", total: 2, replaces: shown)
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { after.advance }
      assert_equal [["remove", shown.balloon_id], ["prepend", nil]], streams.map { |stream| [stream["action"], (stream["action"] == "remove") ? stream["target"] : nil] }
      assert_nil shown.on_screen_balloon_id
    end

    test "a signal stands for its balloon" do
      signal = Signum.info(users(:one), text: "x")
      assert_equal signal.balloon_id, signal.on_screen_balloon_id
      assert_equal signal.balloon_id, Signum.on_screen_balloon_id(signal)
      assert_nil Signum.on_screen_balloon_id(nil)
    end

    test "without replaces nothing is removed" do
      streams = capture_turbo_stream_broadcasts([users(:one), :signals]) { Signum.info(users(:one), text: "x") }
      assert_equal %w[prepend prepend], streams.map { |stream| stream["action"] }
    end
  end
end
