require "signum/engine"
require "signum/active_record_helpers"
require "signum/configuration"

module Signum
  class Error < StandardError
  end

  # The key of the signals for every page
  ALL = "all"

  class << self
    def config
      @config ||= Configuration.new
    end

    def setup
      @config = Configuration.new
      yield config
    end

    # def i18n_store
    #   @i18n_store ||= Nuntius::I18nStore.new
    # end

    # Generic notice, for:
    #
    # - a user: theirs alone
    # - another record (an account, say): the users whose pages have it among config.groups
    # - several of these (an array or a relation): each of them
    # - a key (a string or symbol): the pages that pass it to Signum::Notifications::Component (a session's id, say),
    #   or every page for :all
    def signal(signalable_receiver, options)
      return unless signalable_receiver

      if signalable_receiver.is_a?(Signum.config.user_model_name.constantize)
        signalable_receiver.signals.create!(options)
      elsif signalable_receiver.is_a?(ActiveRecord::Base)
        Signal.create!(options.merge(signalable: signalable_receiver))
      elsif signalable_receiver.respond_to?(:each)
        signalable_receiver.each { |signalable| signal(signalable, options) }
        nil
      else
        Signal.create!(options.merge(key: signalable_receiver.to_s))
      end
    end

    # The Turbo stream of a user, group (a record) or key, which its signals are broadcast to
    def stream_for(receiver)
      receiver.is_a?(ActiveRecord::Base) ? [receiver, :signals] : [:signals, receiver.to_s]
    end

    # The streams a page subscribes to: its user's, every page's (:all), its user's groups' (config.groups) and its
    # keys'. Without a user, no groups: they're for the users of a group, not whoever visits its pages.
    def streams_for(user, keys = [])
      ([user, ALL] + groups_for(user) + Array(keys)).compact_blank.uniq.map { |receiver| stream_for(receiver) }
    end

    # The groups whose signals the user gets (config.groups), none without one
    def groups_for(user) = user ? Array(config.groups.call).compact : []

    # Signal about something that happened
    def info(signalable, options)
      return unless signalable

      signal(signalable, options.merge(kind: "info", icon: Signum.config.icons[:info]))
    end

    # Signal about an error
    def error(signalable, options)
      return unless signalable

      signal(signalable, options.merge(kind: "error", icon: Signum.config.icons[:error]))
    end

    # Signal about something that went sucessfully
    def success(signalable, options)
      return unless signalable

      signal(signalable, options.merge(kind: "success", icon: Signum.config.icons[:success]))
    end

    # Signal about something that could go wrong
    def warning(signalable, options)
      return unless signalable

      signal(signalable, options.merge(kind: "warning", icon: Signum.config.icons[:warning]))
    end

    # The balloon a Signum::Signal or Signum::Progress stands for on screen (its wrapper's id), nil for nil or none
    def on_screen_balloon_id(balloon) = balloon&.on_screen_balloon_id

    # A new balloon takes the place of `balloon` (replaces:): returns the id of the balloon to remove, if any. A
    # progress is marked replaced, so it stands for nothing afterwards and is replaced only once.
    def replace(balloon) = balloon.is_a?(Progress) ? balloon.replace! : on_screen_balloon_id(balloon)

    # A progress balloon for a long operation (Signum::Progress): broadcast directly, without a record, so it shows
    # while a transaction is still open. Receiver as for signal, except several. Not shown before `after` seconds;
    # updated at most once per `every` seconds.
    def progress(receiver, text:, total:, title: nil, icon: nil, kind: "info", after: 0, every: 0.5, replaces: nil)
      return unless receiver

      Progress.new(receiver, text:, total:, title:, icon:, kind:, after:, every:, replaces:)
    end
  end

  # Include helpers
  ActiveSupport.on_load(:active_record) { include ActiveRecordHelpers }
end
