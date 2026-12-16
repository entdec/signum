# The demo page's user (DemoController): the first one, nobody signs in. Tests set their own.
if Rails.env.development?
  Signum.setup do |config|
    config.current_user = -> { User.order(:created_at).first }
  end
end
