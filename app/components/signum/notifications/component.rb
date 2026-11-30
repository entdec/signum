module Signum
  module Notifications
    class Component < ViewComponent::Base
      attr_reader :keys

      # keys: those whose signals the page gets besides its user's, every page's and its groups' (Signum.streams_for),
      # e.g. [request.session.id] where nobody is signed in
      def initialize(keys = nil)
        @keys = Array(keys).compact_blank.map(&:to_s)
      end

      def user = Signum.config.current_user.call

      def streams = Signum.streams_for(user, keys)

      # A container per receiver, which its signals are prepended to
      def containers
        receivers = [Signum::ALL, *Signum.groups_for(user), *keys]
        ids = receivers.map { |receiver| Signum.config.balloon_notifications_container_id.call(receiver) }
        ids.unshift(Signum.config.balloon_notifications_container_id.call(user)) if user
        ids.uniq
      end
    end
  end
end
