Rails.application.routes.draw do
  resource :session
  resources :registrations, only: %i[ new create ]
  resources :invitations, param: :token, only: %i[ index create show update destroy ]
  resources :users, only: %i[ index destroy ] do
    member do
      patch :deactivate
      patch :reactivate
    end
  end

  # Nav placeholders — replaced with real controllers in U10 (Phase 2).
  get "today",    to: "home#index", as: :today
  get "upcoming", to: "home#index", as: :upcoming
  get "someday",  to: "home#index", as: :someday
  get "logbook",  to: "home#index", as: :logbook
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # Placeholder; replaced in U10 with `root "todays#index"`
  root "home#index"
end
