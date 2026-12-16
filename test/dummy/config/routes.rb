Rails.application.routes.draw do
  mount Signum::Engine => "/signum"

  # A demo page with progress balloons and the usual notifications, see "Development" in the README
  root "demo#show"
  post "demo/samples/:name", to: "demo#sample", as: :demo_sample
  post "demo/:scenario", to: "demo#create", as: :demo
end
