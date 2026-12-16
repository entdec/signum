# The engine's own pins (Stimulus, signum, its controllers) come from its config/importmap.rb
pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
# Signum's notification body controller imports it; the host app pins it
pin "@rails/request.js", to: "@rails--request.js.js" # @0.0.13
