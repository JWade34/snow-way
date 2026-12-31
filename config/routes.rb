Rails.application.routes.draw do
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest, defaults: { format: :json }
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker, defaults: { format: :js }
  get "app" => "pages#get_app", as: :get_app
  get "plus" => "pages#plus", as: :plus
  post "api/app_store/notifications" => "api/app_store#notifications"
  scope "api/app", controller: "api/app", defaults: { format: :json }, format: false do
    get "powder", action: :powder, as: :api_app_powder
    get "signup_key", action: :signup_key, as: :api_app_signup_key
    get "resorts", action: :resorts, as: :api_app_resorts
    get "mine", action: :mine, as: :api_app_mine
    get "resorts/:slug", action: :resort, as: :api_app_resort
    get "resorts/:slug/forecast", action: :forecast, as: :api_app_resort_forecast
    get "resorts/:slug/map", action: :map, as: :api_app_resort_map
    get "crews", action: :crews, as: :api_app_crews
    get "plan", action: :plan, as: :api_app_plan
    get "trips", action: :trips, as: :api_app_trips
    get "guides", action: :guides, as: :api_app_guides
  end
  get ".well-known/assetlinks.json" => "app_links#assetlinks", format: false, defaults: { format: :json }
  get ".well-known/apple-app-site-association" => "app_links#apple_app_site_association", format: false, defaults: { format: :json }
  root "home#index"

  resources :resorts, only: [ :index, :show ] do
    get "best-time-to-ski", on: :member, to: "resorts#best_time", as: :best_time
    get "where-to-stay", on: :member, to: "resorts#where_to_stay", as: :where_to_stay
    get "stay", on: :member, to: "resorts#stay", as: :stay # dated landing page for alert and email lodging links (noindex)
    get "lift-tickets", on: :member, to: "resorts#lift_tickets", as: :lift_tickets
    get "weather", on: :member, to: "resorts#weather", as: :weather
    get "webcams", on: :member, to: "resorts#webcams", as: :webcams
    get "trail-map", on: :member, to: "resorts#trail_map", as: :trail_map
  end
  resources :weather, only: [ :index ]

  get "where-is-it-snowing" => "pages#where_is_it_snowing", as: :where_is_it_snowing
  get "snow-forecast-map" => "pages#snow_map", as: :snow_map
  get "ski-forecast-this-weekend" => "pages#weekend", as: :weekend_forecast
  get "snow-totals" => "pages#snow_totals", as: :snow_totals
  get ":region-snow-totals" => "pages#snow_totals", as: :regional_snow_totals, constraints: { region: /colorado|utah|lake-tahoe|pacific-northwest/ }
  get ":region-ski-forecast-this-weekend" => "pages#weekend", as: :regional_weekend_forecast, constraints: { region: /colorado|utah|lake-tahoe|new-england|pacific-northwest/ }
  get "new-england" => "pages#new_england", as: :new_england
  get "ikon-vs-epic" => "pages#ikon_vs_epic", as: :ikon_vs_epic
  get "best-ski-apps" => "ski_apps#index", as: :best_ski_apps
  get "snowway-vs-:id" => "ski_apps#show", as: :ski_app_compare, constraints: { id: Regexp.union(SkiApp::COMPARE) }
  get "compare" => "comparisons#index", as: :comparisons
  get "compare/:id" => "comparisons#show", as: :comparison
  get "snowiest-ski-resorts" => "pages#snowiest", as: :snowiest_resorts
  get "ski-resort-snowpack" => "pages#snowpack", as: :snowpack
  get "best-places-to-ski-in-:month" => "ski_months#show", as: :ski_month, constraints: { month: Regexp.union(SkiMonth::SLUGS) }
  get "best-time-to-ski-in-:state" => "state_best_times#show", as: :state_best_time, constraints: { state: /[a-z-]+/ }
  get "when-does-it-snow-in-:state" => "snow_timings#show", as: :snow_timing, constraints: { state: /[a-z-]+/ }
  get "things-to-do-in-:id-in-winter" => "winter_towns#show", as: :winter_town, constraints: { id: /[a-z]+(?:-[a-z]+)*?/ }
  get "best-winter-vacations-in-the-us" => "travel_lists#winter_vacations", as: :winter_vacations
  get "best-ski-towns" => "travel_lists#ski_towns", as: :ski_towns
  get "best-ski-resorts-for-beginners" => "travel_lists#beginner_resorts", as: :beginner_resorts
  get "best-ski-resorts-:id" => "best_resorts#show", as: :best_resorts, constraints: { id: Regexp.union(BestResorts::SCOPES.keys) }
  get "hot-springs-in-colorado" => "travel_lists#hot_springs", as: :colorado_hot_springs
  get "powder-day-odds" => "powder_studies#show", as: :powder_study
  get "getting-there" => "trip_routes#index", as: :trip_routes
  get "getting-there/:id" => "trip_routes#show", as: :trip_route
  get "epic-pass-resorts" => "pages#pass_resorts", defaults: { pass: "epic" }, as: :epic_pass_resorts
  get "ikon-pass-resorts" => "pages#pass_resorts", defaults: { pass: "ikon" }, as: :ikon_pass_resorts
  get "indy-pass-resorts" => "pages#pass_resorts", defaults: { pass: "indy" }, as: :indy_pass_resorts
  get "mountain-collective-resorts" => "pages#pass_resorts", defaults: { pass: "mountain_collective" }, as: :mountain_collective_resorts
  get ":id" => "pass_guides#show", as: :pass_guide, constraints: { id: Regexp.union(PassGuide::PAGES.keys) }
  get "ski-resort-opening-dates" => "pages#opening_dates", as: :opening_dates
  get "best-ski-resorts-for-christmas" => "pages#christmas", as: :christmas_skiing
  get "white-christmas-odds" => "pages#white_christmas", as: :white_christmas
  get "mlk-weekend-skiing" => "pages#holiday_snow", defaults: { holiday: "mlk" }, as: :mlk_skiing
  get "presidents-day-weekend-skiing" => "pages#holiday_snow", defaults: { holiday: "presidents" }, as: :presidents_day_skiing
  get "ski-resorts-open-now" => "pages#open_now", as: :open_now
  get "esquiar-desde-mexico" => "pages#mexico", as: :mexico_skiing
  get "ski-pass-blackout-dates" => "pages#blackouts", as: :blackouts
  get "when-do-ski-pass-prices-go-up" => "pages#pass_price_dates", as: :pass_price_dates
  get "epic-day-pass" => "pages#epic_day_pass", as: :epic_day_pass
  get "mountain-pass-weather" => "snow_places#index", as: :snow_places
  get "city-snow-forecasts" => "snow_places#cities", as: :city_snow_forecasts
  get ":highway-road-conditions" => "highways#show", as: :highway, constraints: ->(req) { Highway.slugs.include?(req.path_parameters[:highway]) }
  get ":place-snow-forecast" => "snow_places#show", as: :snow_place, constraints: ->(req) { SnowPlace.slugs.include?(req.path_parameters[:place]) }
  get "christmas-in-:town" => "christmas_towns#show", as: :christmas_town, constraints: ->(req) { ChristmasTown.slugs.include?(req.path_parameters[:town]) }
  get "about" => "pages#about", as: :about
  get "sponsor" => "sponsors#show", as: :sponsor
  post "sponsor" => "sponsors#create"
  get "authors/justin-mckelvey" => "pages#author", as: :author
  get "powder-report" => "powder_reports#current", as: :powder_report
  get "powder-report/:id" => "powder_reports#show", as: :powder_report_archive, constraints: { id: /\d{4}-\d{2}-\d{2}/ }
  resources :subscribers, only: [ :create ]
  post "push_subscriptions" => "push_subscriptions#create", as: :push_subscriptions
  delete "push_subscriptions" => "push_subscriptions#destroy"
  get "push_subscriptions" => "push_subscriptions#index"
  post "push_subscriptions/live_start" => "push_subscriptions#live_start"
  post "push_subscriptions/live_activity" => "push_subscriptions#live_activity"
  patch "push_subscriptions/settings" => "push_subscriptions#settings", as: :push_subscription_settings
  get "notifications" => "pages#notifications", as: :notification_settings
  post "app_notifications" => "app_notifications#index", as: :app_notifications
  post "app_notifications/seen" => "app_notifications#seen", as: :seen_app_notifications
  post "app_notifications/clear" => "app_notifications#clear", as: :clear_app_notifications
  get "crew" => "crews#index", as: :my_crews
  get "crew/find" => "crews#find", as: :find_crew
  resources :crews, only: [ :new, :create ], path: "crew"
  get "crew/:token" => "crews#show", as: :crew_page, constraints: { token: /[a-z0-9]{8}/ }
  post "crew/:token/join" => "crews#join", as: :crew_join, constraints: { token: /[a-z0-9]{8}/ }
  post "crew/:token/leave" => "crews#leave", as: :crew_leave, constraints: { token: /[a-z0-9]{8}/ }
  post "crew/:token/rename" => "crews#rename", as: :crew_rename, constraints: { token: /[a-z0-9]{8}/ }
  post "crew/:token/rsvp" => "crews#rsvp", as: :crew_rsvp, constraints: { token: /[a-z0-9]{8}/ }
  post "crew/:token/days" => "crews#ski_day", as: :crew_ski_day, constraints: { token: /[a-z0-9]{8}/ }
  post "crew/:token/email" => "crews#email", as: :crew_email, constraints: { token: /[a-z0-9]{8}/ }
  match "crew-emails/:email_token/unsubscribe" => "crews#unsubscribe", via: [ :get, :post ], as: :crew_unsubscribe
  post "crew/:token/home" => "crews#home", as: :crew_home, constraints: { token: /[a-z0-9]{8}/ }
  get "crew/:token/claim" => "crews#claim", as: :crew_claim, constraints: { token: /[a-z0-9]{8}/ }
  get "crew/:token/app" => "crews#get_app", as: :crew_get_app, constraints: { token: /[a-z0-9]{8}/ }
  get "plan" => "plans#show", as: :plan
  # "Rode with" tags for friends not on SnowWay yet: the app makes them, friends open snowway.app/r/<token>.
  post "r" => "ride_tags#create", as: :ride_tags
  get "r/status" => "ride_tags#status", as: :ride_tags_status
  get "r/:token" => "ride_tags#show", as: :ride_tag, constraints: { token: /[a-z0-9]{8}/ }
  get "r/:token/app" => "ride_tags#get_app", as: :ride_tag_get_app, constraints: { token: /[a-z0-9]{8}/ }
  post "r/:token/accept" => "ride_tags#accept", as: :ride_tag_accept, constraints: { token: /[a-z0-9]{8}/ }
  post "plan" => "plans#create", as: :plan_trip
  get "trip/:token" => "trips#show", as: :trip_page, constraints: { token: /[a-z0-9]{8}/ }
  post "trip/:token/rsvp" => "trips#rsvp", as: :trip_rsvp, constraints: { token: /[a-z0-9]{8}/ }
  post "trip/:token/name" => "trips#name", as: :trip_name, constraints: { token: /[a-z0-9]{8}/ }
  post "trip/:token/airport" => "trips#airport", as: :trip_airport, constraints: { token: /[a-z0-9]{8}/ }
  delete "trip/:token" => "trips#destroy", as: :trip_cancel, constraints: { token: /[a-z0-9]{8}/ }
  get "trip/:token/calendar.ics" => "trips#calendar", as: :trip_calendar, constraints: { token: /[a-z0-9]{8}/ }, format: false
  get "black-friday-ski-deals" => "pages#black_friday", as: :black_friday_deals
  match "unsubscribe/:token" => "subscribers#unsubscribe", via: [ :get, :post ], as: :unsubscribe
  match "weekly/:token" => "subscribers#weekly", via: [ :get, :post ], as: :weekly_report
  get "powder-calendar" => "lead_magnets#powder_calendar", as: :powder_calendar
  get "powder-calendar/download/:token" => "lead_magnets#download", as: :powder_calendar_download, defaults: { magnet: "powder-calendar" }
  get "downloads/:magnet/:token" => "lead_magnets#download", as: :lead_magnet_download
  get "ski-trip-planner" => "lead_magnets#ski_trip_planner", as: :ski_trip_planner
  get "affiliate-disclosure" => "pages#affiliate_disclosure", as: :affiliate_disclosure
  get "privacy" => "pages#privacy", as: :privacy
  get "terms" => "pages#terms", as: :terms
  get "delete-my-data" => "pages#delete_my_data", as: :delete_my_data
  get "ski-resorts" => "regions#index", as: :regions
  get "ski-resorts/:id" => "regions#show", as: :region
  get "ski-resorts-near-me" => "hubs#near_me", as: :near_me
  get "ski-resorts-near/:id" => "hubs#show", as: :hub
  get "guides/:topic" => "guides#topic", as: :guide_topic, constraints: { topic: Regexp.union(GuideTopic::TOPICS.keys) }
  resources :guides, only: [ :index, :show ]
  get "snowboard-size-chart" => "tools#snowboard_size", as: :snowboard_size_chart
  get "ski-size-chart" => "tools#ski_size", as: :ski_size_chart
  get "ski-boot-size-chart" => "tools#ski_boot_size", as: :ski_boot_size_chart
  get "mountain-bike-tire-pressure" => "tools#mtb_tire_pressure", as: :mtb_tire_pressure
  get "mountain-bike-size-chart" => "tools#mtb_size", as: :mtb_size_chart
  get "closest-ski-resort-to-:id" => "closest_resorts#show", as: :closest_resort, constraints: { id: /[a-z]+(?:-[a-z]+)*/ }
  get "ski-resorts-near-:id" => "closest_resorts#show", as: :resorts_near, constraints: { id: /(?!me\z)[a-z]+(?:-[a-z]+)*/ }
  get "night-skiing" => "night_skiing#index", as: :night_skiing
  get "night-skiing-in-:state" => "night_skiing#state", as: :night_skiing_state, constraints: { state: /[a-z]+(?:-[a-z]+)*/ }
  get "snowmobile-rentals" => "snowmobile_rentals#index", as: :snowmobile_rentals
  get "snowmobile-rentals/:id" => "snowmobile_rentals#show", as: :snowmobile_rental
  get "bike-parks" => "bike_parks#index", as: :bike_parks
  get "bike-parks-near-me" => "bike_parks#near_me", as: :bike_parks_near_me
  get "bike-parks-in-:state" => "bike_parks#state", as: :bike_parks_state, constraints: { state: /[a-z]+(?:-[a-z]+)*/ }
  get "bike-parks/:id" => "bike_parks#show", as: :bike_park

  get "widget" => "embeds#widget", as: :widget
  get "embed/powder-rankings" => "embeds#powder_rankings", as: :embed_powder_rankings
  get "embed/resorts/:id" => "embeds#resort", as: :embed_resort
  get "embed/forecast" => "embeds#place", as: :embed_place
  get "og/resorts/:id.png" => "og_images#resort", as: :resort_og_image
  get "og/page.png" => "og_images#page", as: :page_og_image
  get "og/app.png" => "og_images#app", as: :app_og_image
  get "share/resorts/:id.png" => "og_images#share_resort", as: :resort_share_image
  get "share/crew/:token.png" => "og_images#share_crew", as: :crew_share_image, constraints: { token: /[a-z0-9]{8}/ }
  # The same square crew picture as the group-chat link preview (/og/ is open in robots.txt, so X and Facebook fetch it).
  get "og/trips/:token.png" => "og_images#trip", as: :trip_og_image, constraints: { token: /[a-z0-9]{8}/ }
  get "og/crews/:token.png" => "og_images#share_crew", as: :crew_og_image, defaults: { size: "square" }, constraints: { token: /[a-z0-9]{8}/ }
  get "social/:kind.png" => "og_images#social", as: :social_card, constraints: { kind: /report|brand|calendar|tip|storm|regions|pass/ }

  get "sitemap.xml" => "sitemaps#index", defaults: { format: :xml }
  get "sitemap-removed.xml" => "sitemaps#removed", defaults: { format: :xml }
  get "sitemap-all.xml" => "sitemaps#index", defaults: { format: :xml, all: true }
  post "webhooks/resend" => "webhooks/resend#create", as: :resend_webhook
  post "webhooks/stripe" => "webhooks/stripe#create", as: :stripe_webhook
  get "founding-member" => "pages#founding_member", as: :founding_member
  get "founding-member/thanks", to: redirect("/founding-member", status: 301) # old Stripe return page
  get "feed.xml" => "feeds#show", as: :feed
  get "llms.txt" => "llms#index", defaults: { format: :text }
  get "llms-full.txt" => "llms#full", defaults: { format: :text }
  get "#{IndexNow::KEY}.txt" => ->(_env) { [ 200, { "content-type" => "text/plain" }, [ IndexNow::KEY ] ] }

  get "what-i-ride" => "pages#gear", as: :gear
  post "t/a" => "tracking#affiliate", as: :track_affiliate
  post "t/app" => "tracking#app_store", as: :track_app_store
  post "t/tally" => "tracking#tally", as: :track_tally

  namespace :admin do
    root "dashboard#show"
    get "login" => "sessions#new", as: :login
    post "login" => "sessions#create"
    delete "logout" => "sessions#destroy", as: :logout
    get "growth" => "growth#show", as: :growth
    post "growth/app_store_sync" => "growth#app_store_sync", as: :app_store_sync
    post "growth/play_store_sync" => "growth#play_store_sync", as: :play_store_sync
    get "ai" => "ai#show", as: :ai
    get "loop.json" => "loop#show", as: :loop, defaults: { format: :json }
    resources :changes, only: [ :index ] do
      member do
        post :approve
        post :revert
      end
    end
    resources :visits, only: [ :index, :edit, :update ], param: :slug, path: "resorts" do
      post :tidy, on: :member
    end
    patch "resorts" => "visits#checklist", as: :visits_checklist
    get "import" => "imports#new", as: :import
    post "import" => "imports#create"
    resources :gear_items, path: "gear", except: [ :show ]
    resources :forecaster_takes, path: "forecasters", except: [ :show ]
    resources :subscribers, only: [ :index ]
    get "crews" => "crews#index", as: :crews
    post "subscribers/heads_up" => "subscribers#heads_up", as: :subscribers_heads_up
    resources :social_posts, only: [ :index ], path: "social" do
      member do
        post :skip
        post :publish
      end
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
