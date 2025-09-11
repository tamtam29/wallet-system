Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker


  namespace :api do
    namespace :v1 do
      resources :users
      resources :teams
      resources :stocks
      
      # Transactions
      resources :transactions, only: [:index, :show] do
        collection do
          get :summary
        end
      end
      
      # Stock prices endpoints
      get 'stock_prices/price', to: 'stock_prices#price'
      get 'stock_prices/prices', to: 'stock_prices#prices'
      get 'stock_prices/all', to: 'stock_prices#all'
      
      resource :wallet, only: [] do
        # All balances
        get :my_all_balances
        
        # My wallet (user) operations
        get :my_wallet_balance
        post :my_wallet_deposit
        post :my_wallet_withdraw
        
        # Team wallet operations
        get 'teams/:team_id/balance', to: 'wallets#my_teams_wallet_balance', as: :my_teams_wallet_balance
        post 'teams/:team_id/deposit', to: 'wallets#my_teams_wallet_deposit', as: :my_teams_wallet_deposit
        post 'teams/:team_id/withdraw', to: 'wallets#my_teams_wallet_withdraw', as: :my_teams_wallet_withdraw
        
        # Stock wallet operations
        get 'stocks/:stock_id/balance', to: 'wallets#my_stocks_wallet_balance', as: :my_stocks_wallet_balance
        post 'stocks/:stock_id/deposit', to: 'wallets#my_stocks_wallet_deposit', as: :my_stocks_wallet_deposit
        post 'stocks/:stock_id/withdraw', to: 'wallets#my_stocks_wallet_withdraw', as: :my_stocks_wallet_withdraw
        
        # Transfer between wallets
        post :transfer
      end
      
      # Authentication
      resource :session, only: [:create, :destroy]
    end
  end
end
