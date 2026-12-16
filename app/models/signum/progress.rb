module Signum
  # A progress balloon, broadcast directly to the receiver's stream without a record, so it shows while the caller's
  # transaction is still open (Signum.progress). Nothing is shown until `after` seconds have passed; then the first
  # change shows it and later changes update it at most once per `every` seconds, each carrying the latest state.
  class Progress
    attr_reader :receiver, :count, :total, :replaces

    def initialize(receiver, text:, total:, title: nil, icon: nil, kind: "info", after: 0, every: 0.5, replaces: nil)
      @receiver = receiver.is_a?(ActiveRecord::Base) ? receiver : receiver.to_s
      @total = total
      @count = 0
      @after = after
      @every = every
      @replaces = replaces
      @started_at = Time.current
      @signal = Signal.new(text:, title:, kind:, icon: icon || Signum.config.icons[kind.to_sym], sticky: true,
        count: @count, total:, balloon_token: SecureRandom.hex(8), **receiver_attributes)
      @signal.readonly!
    end

    def advance(n = 1)
      self.count = count + n
    end

    def count=(count)
      return if ended?

      @count = @signal.count = count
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

      @count = @signal.count = total
      @signal.sticky = false
      broadcast
    end

    # Removes it now (only if it was shown); ends it
    def close
      return if ended?

      @ended = true
      return unless shown?

      Turbo::StreamsChannel.broadcast_remove_to(*stream, target: balloon_id)
    end

    # Whether it was ever broadcast
    def shown? = @broadcast_at.present?

    # Whether it was finished or closed: later changes, finish and close do nothing
    def ended? = @ended.present?

    def balloon_id = @signal.balloon_id

    def stream = Signum.stream_for(receiver)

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
        Turbo::StreamsChannel.broadcast_prepend_to(*stream,
          target: Signum.config.balloon_notifications_container_id.call(receiver), html:)
      end
      @broadcast_at = Time.current
    end
  end
end
