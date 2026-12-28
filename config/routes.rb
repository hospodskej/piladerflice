Rails.application.routes.draw do
  # Active Storage's direct uploads would let anyone store files on the
  # server; this app uploads only through its own forms, so they're closed.
  # (Drawn first, so these win over Active Storage's own routes.)
  closed = ->(_env) { [404, { "content-type" => "text/plain" }, ["Not Found"]] }
  post "/rails/active_storage/direct_uploads", to: closed
  put "/rails/active_storage/disk/:encoded_token", to: closed

  # Redirects from the old WordPress site's addresses and from www.
  draw :legacy

  # The (Austrian) German site lives under /at (the Czech default has no prefix), so a
  # link always opens in the language it was shared in. Controllers add the
  # current locale to every generated URL (see default_url_options in
  # ApplicationController); routes outside this scope, like the admin area,
  # stay Czech and unprefixed.
  scope "(:locale)", locale: /at/ do
    root "home#index"
  end

  match "/404", to: "errors#not_found", via: :all

  get "robots.txt", to: "robots#show", defaults: { format: :text }
  get "sitemap.xml", to: "sitemaps#show", as: :sitemap, defaults: { format: :xml }
  get "llms.txt", to: "llms#show", as: :llms, defaults: { format: :text }
  get "naseptavac-adres", to: "address_suggestions#index", as: :address_suggestions, defaults: { format: :json }

  # The admin area is Czech only.
  # TODO: Internal team app - a separate tool for the team, connected to the live
  # orders, catalogue and stock (not a synced copy):
  #   - team communication + a task list
  #   - tablet-friendly quick order entry by product number, for orders in person
  #     or over the phone
  # Leaning towards Rails (same stack, shares the models and business logic
  # directly), as its own app or a subdomain of this one.
  namespace :admin do
    root to: "dashboard#index"
    resources :orders, only: [:index, :show, :destroy]
    resources :inquiries, only: [:index, :show, :destroy]
    resources :catalog_products, except: [:show] do
      patch :stock, on: :member
      patch :variant_images, on: :member
      delete :variant_images, on: :member, action: :reset_variant_images
      resources :catalog_variants, only: [:new, :create, :edit, :update, :destroy]
    end
    resources :inquiry_form_options, only: [:index, :create, :update, :destroy] do
      member do
        patch :move_up
        patch :move_down
      end
    end
    resources :promos, except: [:show]
    resources :faq_items, except: [:show], path: "zajimavosti" do
      member do
        patch :move_up
        patch :move_down
      end
    end
    get "obrazky", to: "site_images#index", as: :site_images
    patch "obrazky/:key", to: "site_images#update", as: :site_image, constraints: { key: /.+/ }, format: false
    delete "obrazky/:key", to: "site_images#destroy", constraints: { key: /.+/ }, format: false
    resources :faq_categories, except: [:show], path: "caste-dotazy" do
      member do
        patch :move_up
        patch :move_down
      end
    end
    resources :faq_questions, except: [:index, :show], path: "caste-dotazy/dotazy" do
      member do
        patch :move_up
        patch :move_down
      end
    end
    resource :delivery_settings, only: [:edit, :update], path: "doprava"
    resources :vat_rules, only: [:index, :update], path: "dph"
    resources :discount_codes, except: [:show], path: "slevove-kody"
    resources :pricelist_items, only: [:index, :create, :update, :destroy] do
      member do
        patch :move_up
        patch :move_down
      end
    end
  end

  scope "(:locale)", locale: /at/ do
    get "kontakt", to: "home#kontakt", as: :kontakt
    get "objednavka", to: "home#objednavka", as: :objednavka
    get "sluzby", to: "home#sluzby", as: :sluzby
    get "sortiment", to: "home#sortiment", as: :sortiment
    get "sortiment/palivove-drevo", to: "home#palivove_drevo", as: :palivove_drevo
    get 'sortiment/stavebni-rezivo', to: 'home#stavebni_rezivo', as: :stavebni_rezivo
    get 'sortiment/truhlarske-rezivo', to: 'home#truhlarske_rezivo', as: :truhlarske_rezivo
    get 'sortiment/okrasne-kamenivo', to: 'home#sortiment_okrasne_kamenivo', as: :okrasne_kamenivo
    get 'sortiment/vyrobni-zbytky', to: 'home#vyrobni_zbytky', as: :vyrobni_zbytky
    get 'eshop', to: "home#eshop", as: :eshop
    get "eshop/:key", to: "home#product", as: :eshop_product

    get "prihlaseni", to: "sessions#new", as: :login
    post "prihlaseni", to: "sessions#create", as: :session
    delete "odhlaseni", to: "sessions#destroy", as: :logout
    get "zapomenute-heslo", to: "passwords#new", as: :new_password
    post "zapomenute-heslo", to: "passwords#create", as: :passwords
    get "nove-heslo", to: "passwords#edit", as: :edit_password
    patch "nove-heslo", to: "passwords#update", as: :password
    get "registrace", to: "registrations#new", as: :new_registration
    post "registrace", to: "registrations#create", as: :registrations
    get "muj-ucet", to: "accounts#show", as: :account
    get "muj-ucet/upravit", to: "accounts#edit", as: :edit_account
    patch "muj-ucet/upravit", to: "accounts#update", as: :update_account
    patch "muj-ucet/vzhled", to: "accounts#update_theme", as: :account_theme
    resource :avatar, path: "muj-ucet/profilovy-obrazek", only: [:show, :update, :destroy]
    post "muj-ucet/objednavky/:id/znovu-objednat", to: "accounts#reorder", as: :reorder_order

    resources :cart_items, only: [:create, :update, :destroy]
    post "/kosik/rychla-objednavka", to: "cart_items#quick", as: :quick_order
    get '/kosik', to: 'carts#show', as: :cart
    post '/doprava-odhad', to: 'delivery_estimates#create', as: :delivery_estimate
    delete '/doprava-odhad', to: 'delivery_estimates#destroy'
    post '/kosik/slevovy-kod', to: 'discount_codes#create', as: :cart_discount
    delete '/kosik/slevovy-kod', to: 'discount_codes#destroy'
    resources :inquiries, only: [:create]
    get '/obchodni-podminky', to: 'pages#terms', as: :terms
    get '/zasady-cookies', to: 'pages#cookies_policy', as: :cookies_policy
    get '/zasady-ochrany-osobnich-udaju', to: 'pages#privacy_policy', as: :privacy_policy


    get '/kosik/doprava', to: 'checkout#shipping', as: :checkout_shipping
    patch '/kosik/doprava', to: 'checkout#update_shipping'
    get '/kosik/udaje', to: 'checkout#details', as: :checkout_details
    patch '/kosik/udaje', to: 'checkout#update_details'
    get '/kosik/souhrn', to: 'checkout#summary', as: :checkout_summary
    post '/kosik/souhrn', to: 'checkout#confirm', as: :checkout_confirm
    get '/kosik/dekujeme', to: 'checkout#confirmation', as: :checkout_confirmation
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check


  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
