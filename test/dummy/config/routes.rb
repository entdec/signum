Rails.application.routes.draw do
  mount Signum::Engine => "/signum"

  # A demo page with progress balloons, see "Development" in the README
  root "demo#show"
  post "demo/:scenario", to: "demo#create", as: :demo
end
