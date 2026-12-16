# Work for the demo page, in a transaction like real work, with a progress balloon while it runs and a notification
# when it's done. The progress shows only after 5 seconds, so fast work shows just the final notification.
class DemoJob < ApplicationJob
  SCENARIOS = %w[fast slow replacing failing separate].freeze

  class Failure < StandardError; end

  def perform(user, scenario)
    started = Signum.info(user, text: "Started…") if scenario == "replacing"
    steps, seconds = (scenario == "fast") ? [4, 2] : [30, 15]
    progress = Signum.progress(user, text: "Working on #{steps} steps", total: steps, after: 5, replaces: started)

    work(user, progress, steps, seconds, fail_halfway: scenario == "failing")

    # After the transaction committed: a signal is broadcast once it's saved
    if scenario == "separate"
      progress.finish
      Signum.success(user, text: "Done, in a balloon of its own")
    else
      Signum.success(user, text: "Done", replaces: progress)
    end
  rescue Failure => e
    Signum.error(user, text: e.message, replaces: progress)
  end

  private

  # The progress shows while the transaction is still open: it's broadcast directly, it isn't a record
  def work(user, progress, steps, seconds, fail_halfway:)
    ActiveRecord::Base.transaction do
      steps.times do |step|
        raise Failure, "Failed at step #{step + 1} of #{steps}" if fail_halfway && step == steps / 2

        sleep seconds.fdiv(steps)
        user.touch
        progress.advance
      end
    end
  end
end
