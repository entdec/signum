require "test_helper"

module Signum
  class NotificationComponentTest < ActiveSupport::TestCase
    include ViewComponent::TestHelpers

    test "the balloon wrapper carries the signal's balloon id" do
      signal = Signum.info(users(:one), text: "Hi")
      fragment = render_inline(Signum::Notification::Component.new(signal))
      assert fragment.at_css(".signum-notification##{signal.balloon_id}")
      assert_equal "signum_balloon_#{signal.id}", signal.balloon_id
    end

    test "an unsaved signal uses its balloon token" do
      signal = Signum::Signal.new(text: "Hi", balloon_token: "abc")
      assert_equal "signum_balloon_abc", signal.balloon_id
    end
  end
end
