# Buttons that start a DemoJob, whose notifications and progress balloons show on the page
class DemoController < ApplicationController
  before_action :user

  def show
  end

  def create
    scenario = params[:scenario]
    DemoJob.perform_later(user, scenario) if DemoJob::SCENARIOS.include?(scenario)
    redirect_to root_path
  end

  private

  # Nobody signs in: the first user, also Signum's current user (config/initializers/signum.rb)
  def user
    @user ||= User.order(:created_at).first || User.create!(name: "Demo", email: "demo@example.com")
  end
end
