Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  # --- Public/auth routes (primary schema) ---
  get  "sign_up",  to: "registrations#new",    as: :sign_up
  post "sign_up",  to: "registrations#create"

  get  "sign_in",  to: "sessions#new",          as: :sign_in
  post "sign_in",  to: "sessions#create"
  delete "sign_out", to: "sessions#destroy",    as: :sign_out

  # --- Tenant-scoped routes ---
  # Everything under here will run inside the tenant's schema
  # Dynamic tenant API — token identifies tenant, slug identifies resource
  scope "/api" do
    match "/:resource",     to: "tenant_gateway#route", via: [ :get, :post ]
    match "/:resource/:id", to: "tenant_gateway#route", via: [ :get, :patch, :delete ]
  end

  # Public root
  root "pages#home"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
