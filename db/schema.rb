# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_31_190000) do
  create_table "affiliate_clicks", force: :cascade do |t|
    t.string "page_path", null: false
    t.string "merchant", null: false
    t.string "label"
    t.datetime "created_at", null: false
    t.string "placement"
    t.index ["created_at"], name: "index_affiliate_clicks_on_created_at"
    t.index ["page_path", "created_at"], name: "index_affiliate_clicks_on_page_path_and_created_at"
    t.index ["placement", "created_at"], name: "index_affiliate_clicks_on_placement_and_created_at"
  end

  create_table "ai_citation_checks", force: :cascade do |t|
    t.date "checked_on", null: false
    t.string "engine", null: false
    t.string "query", null: false
    t.boolean "cited", default: false, null: false
    t.boolean "mentioned", default: false, null: false
    t.json "snowway_urls", default: []
    t.json "sources", default: []
    t.text "answer_excerpt"
    t.string "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checked_on", "engine", "query"], name: "index_ai_citation_checks_on_checked_on_and_engine_and_query", unique: true
  end

  create_table "ai_referrals", force: :cascade do |t|
    t.date "visited_on", null: false
    t.string "source", null: false
    t.string "path", null: false
    t.integer "visits", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["visited_on", "source", "path"], name: "index_ai_referrals_on_visited_on_and_source_and_path", unique: true
  end

  create_table "app_notifications", force: :cascade do |t|
    t.string "endpoint", null: false
    t.string "title", null: false
    t.string "body"
    t.string "url"
    t.string "tag"
    t.datetime "seen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint", "created_at"], name: "index_app_notifications_on_endpoint_and_created_at"
  end

  create_table "app_store_clicks", force: :cascade do |t|
    t.string "page_path", null: false
    t.datetime "created_at", null: false
    t.index ["created_at"], name: "index_app_store_clicks_on_created_at"
  end

  create_table "app_store_stats", force: :cascade do |t|
    t.date "date", null: false
    t.string "metric", null: false
    t.string "dimension", default: "", null: false
    t.integer "value", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date", "metric", "dimension"], name: "index_app_store_stats_unique", unique: true
  end

  create_table "backlink_snapshots", force: :cascade do |t|
    t.date "checked_on", null: false
    t.integer "referring_domains", default: 0, null: false
    t.integer "quality_domains", default: 0, null: false
    t.json "domains", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checked_on"], name: "index_backlink_snapshots_on_checked_on", unique: true
  end

  create_table "crew_members", force: :cascade do |t|
    t.integer "crew_id", null: false
    t.string "member_token", null: false
    t.string "name"
    t.string "pass"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "rsvp"
    t.integer "rsvp_resort_id"
    t.datetime "rsvp_at"
    t.integer "invited_by_id"
    t.string "home_airport"
    t.string "platform"
    t.string "email"
    t.string "email_token"
    t.datetime "email_opted_at"
    t.datetime "email_unsubscribed_at"
    t.index ["crew_id", "member_token"], name: "index_crew_members_on_crew_id_and_member_token", unique: true
    t.index ["crew_id"], name: "index_crew_members_on_crew_id"
    t.index ["email_token"], name: "index_crew_members_on_email_token", unique: true
    t.index ["invited_by_id"], name: "index_crew_members_on_invited_by_id"
  end

  create_table "crew_ski_days", force: :cascade do |t|
    t.integer "crew_member_id", null: false
    t.string "day_id", null: false
    t.integer "resort_id"
    t.date "skied_on", null: false
    t.datetime "started_at", null: false
    t.datetime "ended_at", null: false
    t.string "sport", default: "ski", null: false
    t.float "vertical_m", default: 0.0, null: false
    t.integer "runs", default: 0, null: false
    t.float "top_speed_ms", default: 0.0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["crew_member_id", "day_id"], name: "index_crew_ski_days_on_crew_member_id_and_day_id", unique: true
    t.index ["crew_member_id"], name: "index_crew_ski_days_on_crew_member_id"
    t.index ["resort_id", "skied_on"], name: "index_crew_ski_days_on_resort_id_and_skied_on"
    t.index ["resort_id"], name: "index_crew_ski_days_on_resort_id"
  end

  create_table "crews", force: :cascade do |t|
    t.string "token", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "home_resort_id"
    t.integer "invite_opens", default: 0, null: false
    t.integer "app_taps", default: 0, null: false
    t.integer "invite_nudges_sent", default: 0, null: false
    t.date "storm_nudged_on"
    t.index ["home_resort_id"], name: "index_crews_on_home_resort_id"
    t.index ["token"], name: "index_crews_on_token", unique: true
  end

  create_table "daily_tallies", force: :cascade do |t|
    t.date "counted_on", null: false
    t.string "kind", null: false
    t.string "key", default: "", null: false
    t.integer "count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["counted_on", "kind", "key"], name: "index_daily_tallies_on_counted_on_and_kind_and_key", unique: true
  end

  create_table "email_events", force: :cascade do |t|
    t.string "resend_id"
    t.string "event", null: false
    t.string "kind"
    t.integer "subscriber_id"
    t.integer "crew_member_id"
    t.string "link"
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["occurred_at"], name: "index_email_events_on_occurred_at"
    t.index ["resend_id", "event"], name: "index_email_events_on_resend_id_and_event"
  end

  create_table "forecast_snapshots", force: :cascade do |t|
    t.integer "resort_id", null: false
    t.date "issued_on", null: false
    t.date "valid_on", null: false
    t.integer "lead_days", null: false
    t.decimal "snowfall_inches", precision: 5, scale: 1
    t.decimal "snowfall_summit_inches", precision: 5, scale: 1
    t.integer "temp_high_f"
    t.integer "temp_low_f"
    t.datetime "fetched_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["resort_id", "issued_on", "valid_on"], name: "index_forecast_snapshots_unique", unique: true
    t.index ["resort_id"], name: "index_forecast_snapshots_on_resort_id"
    t.index ["valid_on", "lead_days"], name: "index_forecast_snapshots_on_valid_on_and_lead_days"
  end

  create_table "forecaster_takes", force: :cascade do |t|
    t.string "forecaster_name", null: false
    t.string "outlet_name"
    t.string "url", null: false
    t.text "body", null: false
    t.string "region"
    t.string "resort_slugs"
    t.date "posted_on", null: false
    t.boolean "published", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["published", "posted_on"], name: "index_forecaster_takes_on_published_and_posted_on"
  end

  create_table "founding_members", force: :cascade do |t|
    t.string "email", null: false
    t.string "stripe_session_id", null: false
    t.integer "amount_cents"
    t.string "currency"
    t.datetime "paid_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_founding_members_on_email"
    t.index ["stripe_session_id"], name: "index_founding_members_on_stripe_session_id", unique: true
  end

  create_table "gear_items", force: :cascade do |t|
    t.string "category", null: false
    t.string "brand"
    t.string "model", null: false
    t.string "season"
    t.string "size"
    t.string "status", default: "riding", null: false
    t.text "notes"
    t.text "public_note"
    t.boolean "public", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["public", "category"], name: "index_gear_items_on_public_and_category"
  end

  create_table "index_statuses", force: :cascade do |t|
    t.string "path", null: false
    t.string "verdict"
    t.string "coverage_state"
    t.string "indexing_state"
    t.datetime "last_crawled_at"
    t.datetime "checked_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["path"], name: "index_index_statuses_on_path", unique: true
  end

  create_table "live_activities", force: :cascade do |t|
    t.string "endpoint", null: false
    t.integer "resort_id", null: false
    t.string "push_token"
    t.datetime "started_at", null: false
    t.datetime "ended_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint", "resort_id", "ended_at"], name: "index_live_activities_on_endpoint_and_resort_id_and_ended_at"
    t.index ["resort_id"], name: "index_live_activities_on_resort_id"
  end

  create_table "play_store_stats", force: :cascade do |t|
    t.date "date", null: false
    t.string "metric", null: false
    t.string "dimension", default: "", null: false
    t.integer "value", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date", "metric", "dimension"], name: "index_play_store_stats_unique", unique: true
  end

  create_table "powder_reports", force: :cascade do |t|
    t.date "week_of"
    t.json "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["week_of"], name: "index_powder_reports_on_week_of", unique: true
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.string "endpoint", null: false
    t.string "p256dh", null: false
    t.string "auth", null: false
    t.integer "resort_id"
    t.integer "threshold_inches"
    t.string "page_path"
    t.boolean "standalone", default: false, null: false
    t.datetime "last_alerted_at"
    t.integer "failures", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "platform", default: "web", null: false
    t.boolean "deals", default: false, null: false
    t.integer "crew_id"
    t.boolean "weekly", default: false, null: false
    t.string "live_start_token"
    t.boolean "overnight", default: false, null: false
    t.date "last_overnight_on"
    t.index ["crew_id"], name: "index_push_subscriptions_on_crew_id"
    t.index ["endpoint", "resort_id", "crew_id"], name: "index_push_subscriptions_on_endpoint_and_resort_id_and_crew_id", unique: true
    t.index ["resort_id"], name: "index_push_subscriptions_on_resort_id"
  end

  create_table "resort_visits", force: :cascade do |t|
    t.integer "resort_id", null: false
    t.text "take"
    t.text "tips"
    t.string "when_ridden"
    t.integer "rating"
    t.boolean "published", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["resort_id"], name: "index_resort_visits_on_resort_id", unique: true
  end

  create_table "resorts", force: :cascade do |t|
    t.string "name"
    t.string "slug"
    t.decimal "latitude"
    t.decimal "longitude"
    t.string "nearest_airport_code"
    t.string "state_province"
    t.string "country"
    t.integer "elevation_base"
    t.integer "elevation_summit"
    t.string "website_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "monthly_snow_share"
    t.string "pass"
    t.string "pass_note"
    t.string "pass_source"
    t.json "other_passes"
    t.date "opening_date"
    t.string "opening_status"
    t.string "opening_source"
    t.date "facts_checked_on"
    t.integer "current_temp_f"
    t.integer "current_wind_mph"
    t.integer "current_weather_code"
    t.datetime "conditions_at"
    t.integer "snow_depth_in"
    t.date "snow_depth_on"
    t.json "hourly_forecast"
    t.integer "summit_temp_f"
    t.decimal "measured_12h_in", precision: 5, scale: 1
    t.decimal "measured_24h_in", precision: 5, scale: 1
    t.decimal "measured_48h_in", precision: 5, scale: 1
    t.datetime "measured_at"
  end

  create_table "ride_tags", force: :cascade do |t|
    t.string "token", null: false
    t.integer "crew_id", null: false
    t.integer "inviter_id", null: false
    t.integer "crew_ski_day_id"
    t.string "name", null: false
    t.integer "claimed_by_id"
    t.datetime "claimed_at"
    t.integer "opens", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["claimed_by_id"], name: "index_ride_tags_on_claimed_by_id"
    t.index ["crew_id"], name: "index_ride_tags_on_crew_id"
    t.index ["crew_ski_day_id"], name: "index_ride_tags_on_crew_ski_day_id"
    t.index ["inviter_id"], name: "index_ride_tags_on_inviter_id"
    t.index ["token"], name: "index_ride_tags_on_token", unique: true
  end

  create_table "search_stats", force: :cascade do |t|
    t.date "date", null: false
    t.string "source", null: false
    t.string "page", default: "", null: false
    t.string "query", default: "", null: false
    t.integer "clicks", default: 0, null: false
    t.integer "impressions", default: 0, null: false
    t.decimal "position", precision: 6, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date", "source", "page", "query"], name: "index_search_stats_unique", unique: true
    t.index ["source", "query", "date"], name: "index_search_stats_on_source_and_query_and_date"
  end

  create_table "seo_overrides", force: :cascade do |t|
    t.string "path", null: false
    t.string "title"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["path"], name: "index_seo_overrides_on_path", unique: true
  end

  create_table "site_changes", force: :cascade do |t|
    t.string "path", null: false
    t.string "kind", null: false
    t.text "before_value"
    t.text "after_value"
    t.text "reason"
    t.string "origin", default: "claude", null: false
    t.string "status", null: false
    t.json "baseline"
    t.json "result"
    t.date "evaluate_on"
    t.datetime "applied_at"
    t.datetime "decided_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["path", "created_at"], name: "index_site_changes_on_path_and_created_at"
    t.index ["status", "evaluate_on"], name: "index_site_changes_on_status_and_evaluate_on"
  end

  create_table "snow_forecasts", force: :cascade do |t|
    t.integer "resort_id", null: false
    t.date "forecast_date"
    t.decimal "snowfall_inches"
    t.datetime "fetched_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "temp_high_f"
    t.integer "temp_low_f"
    t.decimal "snowfall_summit_inches"
    t.integer "weather_code"
    t.integer "wind_max_mph"
    t.integer "summit_temp_high_f"
    t.integer "summit_temp_low_f"
    t.index ["resort_id"], name: "index_snow_forecasts_on_resort_id"
  end

  create_table "snow_observations", force: :cascade do |t|
    t.integer "resort_id", null: false
    t.date "observed_on", null: false
    t.string "source", null: false
    t.string "station_id", null: false
    t.decimal "snow_depth_in", precision: 5, scale: 1
    t.decimal "swe_in", precision: 5, scale: 1
    t.decimal "new_snow_in", precision: 5, scale: 1
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "median_swe_in", precision: 5, scale: 1
    t.index ["resort_id", "observed_on"], name: "index_snow_observations_on_resort_id_and_observed_on", unique: true
    t.index ["resort_id"], name: "index_snow_observations_on_resort_id"
  end

  create_table "social_posts", force: :cascade do |t|
    t.string "kind", null: false
    t.string "tip_slug"
    t.string "format", default: "post", null: false
    t.text "caption"
    t.datetime "scheduled_for", null: false
    t.string "status", default: "queued", null: false
    t.json "result"
    t.text "error"
    t.datetime "published_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "format", "scheduled_for"], name: "index_social_posts_on_kind_and_format_and_scheduled_for", unique: true
    t.index ["status", "scheduled_for"], name: "index_social_posts_on_status_and_scheduled_for"
  end

  create_table "subscribers", force: :cascade do |t|
    t.string "email", null: false
    t.integer "resort_id"
    t.integer "threshold_inches"
    t.string "token"
    t.datetime "confirmed_at"
    t.string "source"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "last_alerted_at"
    t.datetime "unsubscribed_at"
    t.datetime "welcomed_at"
    t.string "page_path"
    t.boolean "weekly_report", default: false, null: false
    t.datetime "weekly_sent_at"
    t.datetime "follow_up_sent_at"
    t.string "channel"
    t.string "referrer_host"
    t.string "utm_source"
    t.string "utm_medium"
    t.string "utm_campaign"
    t.string "landing_path"
    t.string "platform"
    t.datetime "heads_up_sent_at"
    t.index ["email", "resort_id"], name: "index_subscribers_on_email_and_resort_id", unique: true
    t.index ["resort_id"], name: "index_subscribers_on_resort_id"
    t.index ["token"], name: "index_subscribers_on_token", unique: true
  end

  create_table "trip_rsvps", force: :cascade do |t|
    t.integer "trip_id", null: false
    t.integer "crew_member_id", null: false
    t.string "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["crew_member_id"], name: "index_trip_rsvps_on_crew_member_id"
    t.index ["trip_id", "crew_member_id"], name: "index_trip_rsvps_on_trip_id_and_crew_member_id", unique: true
    t.index ["trip_id"], name: "index_trip_rsvps_on_trip_id"
  end

  create_table "trips", force: :cascade do |t|
    t.string "token", null: false
    t.integer "crew_id", null: false
    t.integer "resort_id", null: false
    t.integer "created_by_id"
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "forecast_alert_inches"
    t.date "last_alerted_on"
    t.datetime "join_alerted_at"
    t.datetime "reminder_sent_at"
    t.index ["created_by_id"], name: "index_trips_on_created_by_id"
    t.index ["crew_id"], name: "index_trips_on_crew_id"
    t.index ["resort_id"], name: "index_trips_on_resort_id"
    t.index ["token"], name: "index_trips_on_token", unique: true
  end

  add_foreign_key "crew_members", "crews"
  add_foreign_key "crew_ski_days", "crew_members"
  add_foreign_key "crew_ski_days", "resorts"
  add_foreign_key "crews", "resorts", column: "home_resort_id"
  add_foreign_key "forecast_snapshots", "resorts"
  add_foreign_key "live_activities", "resorts"
  add_foreign_key "push_subscriptions", "crews"
  add_foreign_key "resort_visits", "resorts"
  add_foreign_key "ride_tags", "crew_members", column: "claimed_by_id"
  add_foreign_key "ride_tags", "crew_members", column: "inviter_id"
  add_foreign_key "ride_tags", "crew_ski_days"
  add_foreign_key "ride_tags", "crews"
  add_foreign_key "snow_forecasts", "resorts"
  add_foreign_key "snow_observations", "resorts"
  add_foreign_key "subscribers", "resorts"
  add_foreign_key "trip_rsvps", "crew_members"
  add_foreign_key "trip_rsvps", "trips"
  add_foreign_key "trips", "crew_members", column: "created_by_id"
  add_foreign_key "trips", "crews"
  add_foreign_key "trips", "resorts"
end
