Rails.application.routes.draw do
  resource :session
  resources :registrations, only: %i[ new create ]
  resources :invitations, param: :token, only: %i[ show update ]
  resources :users, only: :index do
    member do
      patch :deactivate
    end
  end
  resources :tasks do
    member do
      patch :complete
      patch :reopen
    end
  end

  resource  :today,    only: :show, controller: "todays"
  resource  :upcoming, only: :show, controller: "upcomings"
  resource  :someday,  only: :show, controller: "somedays"
  resource  :logbook,  only: :show, controller: "logbooks"

  namespace :admin do
    root to: "dashboards#show"
    resource :dashboard, only: :show
    resources :users, only: %i[ index destroy ] do
      member do
        patch :deactivate
        patch :reactivate
      end
    end
    resources :invitations, param: :token, only: %i[ index create destroy ]
    resources :audit_logs, only: :index
    resources :deleted_tasks, only: :index do
      member do
        post :restore
      end
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  root "todays#show"
end
