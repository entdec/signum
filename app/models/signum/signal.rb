module Signum
  # A notification, broadcast to the stream of whom it is for, never to everyone's (Signum::Notifications::Component
  # subscribes a page to its streams):
  #
  # - a user's (signalable a user): [user, :signals], theirs alone
  # - a group's (signalable another record, e.g. an account): [record, :signals], of the users whose page has it among
  #   Signum.config.groups
  # - a key's: [:signals, key], of the pages that pass it (the component's keys), or every page's for "all"
  class Signal < ApplicationRecord
    belongs_to :signalable, polymorphic: true, optional: true
    belongs_to :subjectable, polymorphic: true, optional: true

    validates :signalable, presence: true, if: -> { key.blank? }

    has_many_attached :attachments

    # Names the balloon before the signal is saved (not persisted); the balloon id uses it in place of the id
    attr_accessor :balloon_token

    # The balloon this one takes the place of: a Signum::Signal, a Signum::Progress or nil (not persisted). Its balloon
    # is removed when this one is broadcast; drawer items stay.
    attr_accessor :replaces

    after_create_commit :broadcast_create
    after_update_commit :broadcast_update

    # The stream it is broadcast to
    def stream = Signum.stream_for(key.presence || signalable)

    # The id of the balloon's wrapper, to replace or remove the balloon as a whole
    def balloon_id = Signum.config.balloon_id.call(self)

    # The balloon it stands for when another replaces it: its own
    def on_screen_balloon_id = balloon_id

    # Whether it is the user's to show or close: their own, or one for a group or key, which isn't anyone's
    def for?(user)
      return signalable == user if signalable_type == Signum.config.user_model_name

      true
    end

    def broadcast_create
      broadcast! if can_broadcast?

      replaced_id = Progress.take_place_of(replaces)
      broadcast_remove_to(*stream, target: replaced_id) if replaced_id
      broadcast_prepend_to(*stream, target: Signum.config.balloon_notifications_container_id.call(key.presence || signalable),
        html: ActionController::Base.render(Signum::Notification::Component.new(self)))

      broadcast_prepend_to(*stream, target: Signum.config.drawer_notifications_container_id.call(key.presence || signalable),
        html: ActionController::Base.render(Signum::NotificationDrawerItem::Component.new(signal: self)))
    end

    def broadcast_update
      return if saved_change_to_state? && (broadcasted? || shown?)

      if saved_change_to_state? && closed?
        broadcast_remove_to(*stream, target: "notification_drawer_item_parent_#{signalable_id}_#{id}")
        return
      end

      broadcast_replace_to(*stream, target: Signum.config.notification_body_id.call(:balloon, self),
        html: ActionController::Base.render(Signum::NotificationBody::Component.new(self, {type: :balloon, timeout: 5})))
      broadcast_replace_to(*stream, target: Signum.config.notification_body_id.call(:drawer_item, self),
        html: ActionController::Base.render(Signum::NotificationBody::Component.new(self, {type: :drawer_item, timeout: 5})))
    end

    validates :text, presence: true

    scope :pending, -> { with_state(:pending) }
    scope :shown, -> { with_state(:shown) }
    scope :closed, -> { with_state(:closed) }
    scope :unclosed_sticky, ->(signalable) { without_state(:closed).where(signalable: signalable, sticky: true) }

    state_machine initial: :pending do
      state :pending
      state :broadcasted
      state :shown
      state :closed

      event :broadcast do
        transition any => :broadcasted
      end

      event :show do
        transition any => :shown
      end

      event :close do
        # We allow pending, sent and shown, because the user could close, before we process
        transition any => :closed
      end
    end
  end
end
