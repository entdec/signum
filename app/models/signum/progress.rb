module Signum
  # A progress balloon, broadcast directly to the receiver's stream without a record, so it shows while the caller's
  # transaction is still open (Signum.progress). Nothing is shown until `after` seconds have passed; then the first
  # change shows it and later changes update it at most once per `every` seconds, each carrying the latest state.
  class Progress
    attr_reader :receiver, :total, :replaces

    # Internal (Signal and Progress, for replaces:): a new balloon takes the place of `balloon`; returns the id of the
    # balloon to remove, if any. A progress is marked replaced, so it stands for nothing afterwards and is replaced
    # only once.
    def self.take_place_of(balloon) # :nodoc:
      balloon.is_a?(Progress) ? balloon.replace! : Signum.on_screen_balloon_id(balloon)
    end

    def initialize(receiver, text:, total:, title: nil, icon: nil, kind: "info", after: 0, every: 0.5, replaces: nil)
      if !receiver.is_a?(ActiveRecord::Base) && receiver.respond_to?(:each)
        raise ArgumentError, "Signum.progress takes one receiver (a record or a key), not several: #{receiver.class}"
      end

      @receiver = receiver.is_a?(ActiveRecord::Base) ? receiver : receiver.to_s
      @total = total
      @after = after
      @every = every
      @replaces = replaces
      @started_at = Time.current
      @signal = Signal.new(text:, title:, kind:, icon: icon || Signum.config.icons[kind.to_sym], sticky: true,
        count: 0, total:, balloon_token: SecureRandom.hex(8), **receiver_attributes)
      @signal.readonly!
    end

    def advance(n = 1)
      self.count = count + n
    end

    def count=(count)
      return if ended?

      @signal.count = count
      changed
    end

    def text=(text)
      return if ended?

      @signal.text = text
      changed
    end

    def title=(title)
      return if ended?

      @signal.title = title
      changed
    end

    # Shows it at 100% and lets it close like any balloon (only if it was shown); ends it
    def finish
      return if ended?

      @ended = true
      return unless shown?

      @signal.count = total
      @signal.sticky = false
      broadcast
    end

    # Removes it now (only if it was shown); ends it
    def close
      return if ended?

      @ended = @closed = true
      return unless shown?

      Turbo::StreamsChannel.broadcast_remove_to(*stream, target: balloon_id)
    end

    # Whether it was ever broadcast
    def shown? = @broadcast_at.present?

    # Whether it was finished, closed or replaced: later changes, finish and close do nothing
    def ended? = @ended.present?

    # Whether another balloon took its place (replaces:); then it stands for nothing
    def replaced? = @replaced.present?

    def count = @signal.count

    def balloon_id = @signal.balloon_id

    def stream = @signal.stream

    # The balloon it stands for on screen: its own while shown (finished too: that stays until it times out), unless
    # replaced or closed; before it was shown, what it replaces (recursively); otherwise nil
    def on_screen_balloon_id
      return if replaced?
      return (balloon_id unless @closed) if shown?

      Signum.on_screen_balloon_id(replaces)
    end

    # Another balloon takes its place (Progress.take_place_of): marks it replaced, and ended, and returns the id of the balloon
    # to remove, the one it stands for, marking what it replaces replaced in turn
    def replace! # :nodoc:
      return if replaced?

      id = shown? ? on_screen_balloon_id : Progress.take_place_of(replaces)
      @replaced = @ended = true
      id
    end

    private

    def receiver_attributes = receiver.is_a?(ActiveRecord::Base) ? {signalable: receiver} : {key: receiver}

    def changed
      return if Time.current < @started_at + @after
      return if shown? && Time.current < @broadcast_at + @every

      broadcast
    end

    def broadcast
      html = ActionController::Base.render(Signum::Notification::Component.new(@signal))
      if shown?
        Turbo::StreamsChannel.broadcast_replace_to(*stream, target: balloon_id, html:)
      else
        replaced_id = Progress.take_place_of(replaces)
        Turbo::StreamsChannel.broadcast_remove_to(*stream, target: replaced_id) if replaced_id
        Turbo::StreamsChannel.broadcast_prepend_to(*stream,
          target: Signum.config.balloon_notifications_container_id.call(receiver), html:)
      end
      @broadcast_at = Time.current
    end
  end
end
