require "test_helper"
require "turbo/broadcastable/test_helper"

module Signum
  # Each signal goes to the stream of whom it is for (a user, a group, a key), never one every page has
  class StreamsTest < ActiveSupport::TestCase
    include ActionCable::TestHelper
    include Turbo::Broadcastable::TestHelper

    teardown { Signum.config.groups = -> { [] } }

    test "a user's signal is broadcast to their own stream only" do
      assert_no_turbo_stream_broadcasts(:signals) do
        assert_no_turbo_stream_broadcasts([users(:two), :signals]) do
          assert_turbo_stream_broadcasts([users(:one), :signals], count: 2) do
            Signum.info(users(:one), text: "Yours")
          end
        end
      end
    end

    test "a group's signal is broadcast to the group's stream, a key's to the key's, :all to every page's" do
      assert_turbo_stream_broadcasts([teams(:red), :signals], count: 2) { Signum.info(teams(:red), text: "The team's") }
      assert_equal teams(:red), Signum::Signal.last.signalable

      assert_turbo_stream_broadcasts([:signals, "session-1"], count: 2) { Signum.info("session-1", text: "This browser's") }
      assert_turbo_stream_broadcasts([:signals, "all"], count: 2) { Signum.info(:all, text: "Everyone's") }
      assert_no_turbo_stream_broadcasts(:signals) { Signum.info([users(:one), teams(:blue)], text: "Several") }
    end

    test "a page subscribes to its user's, every page's, its groups' and its keys' streams" do
      Signum.config.groups = -> { [teams(:red)] }

      assert_equal [[users(:one), :signals], [:signals, "all"], [teams(:red), :signals], [:signals, "session-1"]],
        Signum.streams_for(users(:one), ["session-1"])
      # A group's are for its users, not whoever visits its pages
      assert_equal [[:signals, "all"], [:signals, "session-1"]], Signum.streams_for(nil, ["session-1"])
    end

    test "a signal is its user's to show or close, one for a group or key anyone's" do
      assert Signum.info(users(:one), text: "Yours").for?(users(:one))
      assert_not users(:one).signals.last.for?(users(:two))
      assert Signum.info(teams(:red), text: "The team's").for?(users(:two))
    end
  end
end
