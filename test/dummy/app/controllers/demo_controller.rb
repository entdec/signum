# Buttons that start a DemoJob, whose notifications and progress balloons show on the page, and buttons that send the
# usual notifications (DemoSample)
class DemoController < ApplicationController
  before_action :user
  helper_method :session_key

  def show
  end

  def create
    scenario = params[:scenario]
    DemoJob.perform_later(user, scenario) if DemoJob::SCENARIOS.include?(scenario)
    redirect_to root_path
  end

  # Runs a sample's code; no content, so the page stays (and keeps its subscription) and the notification shows
  def sample
    sample = DemoSample.find(params[:name]) or return head(:not_found)
    DemoSample.run(sample, user:, key: session_key)
    head :no_content
  end

  private

  # This browser's session id, a key for the "To a key" sample (the layout passes it to the Notifications component).
  # A new session has no id until something is stored in it.
  def session_key
    session[:demo] = true unless session.id
    session.id.to_s
  end

  # Nobody signs in: the first user, also Signum's current user (config/initializers/signum.rb)
  def user
    @user ||= User.order(:created_at).first || User.create!(name: "Demo", email: "demo@example.com")
  end
end
