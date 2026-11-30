require_dependency 'signum/application_controller'

module Signum
  class SignalController < ApplicationController
    def show
      signal.show! if signal.broadcasted?
      head :ok
    end

    def close
      signal.close!
      head :ok
    end

    def close_all
      signals = Signum.config.current_user.call.signals.where.not(state: "closed")
      signals.each(&:close!)
      head :ok
    end

    private

    # Only the current user's own, or one for a group or key
    def signal
      @signal ||= Signum::Signal.find(signal_params[:id]).tap do |signal|
        raise ActiveRecord::RecordNotFound unless signal.for?(Signum.config.current_user.call)
      end
    end

    def signal_params
      params.require(:signal).permit(:id)
    end
  end
end
