# The engine's own pins (Stimulus, @rails/request.js, signum, its controllers) come from its config/importmap.rb
pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
