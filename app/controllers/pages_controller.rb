class PagesController < ApplicationController
  def where_is_it_snowing
    @totals = Resort.projected_totals
    @recent = Resort.recent_totals
    @resorts = Resort.north_america.to_a
    @ranked = @resorts.sort_by { |r| -@totals.fetch(r.id, 0.0) }
    @fresh = @resorts.select { |r| @recent.fetch(r.id, 0.0) > 0 }.sort_by { |r| -@recent[r.id] }
    @region_leaders = @resorts.group_by(&:state_province)
      .map { |region, rs| [ region, rs.max_by { |r| @totals.fetch(r.id, 0.0) } ] }
      .select { |_, r| @totals.fetch(r.id, 0.0) > 0 }
      .sort_by { |_, r| -@totals.fetch(r.id, 0.0) }
    @abroad = Resort.international.to_a.sort_by { |r| -@totals.fetch(r.id, 0.0) }
    @updated_at = SnowForecast.maximum(:created_at)
  end

  # Every tracked resort on a map, colored by its 7-day forecast snow. The ranking under the map is plain HTML so search
  # engines and AI tools read the same numbers the map shows.
  def snow_map
    @totals = Resort.projected_totals
    @resorts = Resort.where.not(latitude: nil).where.not(longitude: nil).to_a
    na_ids = Resort.north_america.pluck(:id).to_set
    @north_america = @resorts.select { |r| na_ids.include?(r.id) }
    @ranked = @north_america.sort_by { |r| -@totals.fetch(r.id, 0.0) }
    @region_leaders = @north_america.group_by(&:state_province)
      .map { |region, rs| [ region, rs.max_by { |r| @totals.fetch(r.id, 0.0) } ] }
      .select { |_, r| @totals.fetch(r.id, 0.0) > 0 }
      .sort_by { |_, r| -@totals.fetch(r.id, 0.0) }
    @updated_at = SnowForecast.maximum(:created_at)
  end

  def weekend
    @weekend = WeekendForecast.new(region: params[:region])
  end

  # Measured new snow by resort, last 12/24/48 hours (SnowTotals).
  def snow_totals
    @totals = SnowTotals.new(region: params[:region])
  end

  # Vermont, New Hampshire and Maine on one page: the link the Boston Globe ski column uses.
  # The heavy part of the page is fragment-cached in the view; this only builds the report object.
  def new_england
    @report = NewEnglandReport.new
  end

  def snowiest
    @averages = AverageSnowfall.all
    na = Resort.north_america.index_by(&:slug)
    @ranked = @averages.filter_map { |slug, d| [ na[slug], d ] if na[slug] }.sort_by { |_, d| -d["inches"].to_i }
    @totals = Resort.projected_totals.slice(*Resort.north_america.ids)
    @week = Resort.where(id: @totals.sort_by { |_, v| -v }.first(10).map(&:first)).to_a.sort_by { |r| -@totals[r.id] }
    @updated_at = SnowForecast.maximum(:created_at)
    @colorado = SnowTiming.for_state("Colorado")
  end

  # Snow depth and snow water at each resort's measured station today. Plain HTML tables so search engines and AI tools
  # read the same numbers people do.
  def snowpack
    @report = SnowpackReport.current
  end

  def ikon_vs_epic
    @totals = Resort.projected_totals
    resorts = Resort.north_america.order(:name).to_a
    @epic = resorts.select(&:on_epic?).sort_by { |r| -@totals.fetch(r.id, 0.0) }
    @ikon = resorts.select(&:on_ikon?).sort_by { |r| -@totals.fetch(r.id, 0.0) }
    @prices = Resort.pass_prices
    @month = PassSnowTally.current
  end

  def pass_resorts
    @pass = params[:pass].presence_in(%w[epic ikon indy mountain_collective]) || "epic"
    @pass_name = { "epic" => "Epic Pass", "ikon" => "Ikon Pass", "indy" => "Indy Pass", "mountain_collective" => "Mountain Collective" }.fetch(@pass)
    @totals = Resort.projected_totals
    @recent = Resort.recent_totals
    pool = %w[indy mountain_collective].include?(@pass) ? Resort.all.select { |r| Array(r.other_passes).include?(@pass) } : Resort.where(pass: [ @pass, "both" ]).to_a
    na, abroad = pool.partition(&:north_american?)
    @resorts = na.sort_by { |r| [ -@totals.fetch(r.id, 0.0), r.name ] }
    @abroad = abroad.sort_by { |r| [ r.country, r.name ] }
    @prices = Resort.pass_prices
    @updated_at = SnowForecast.maximum(:created_at)
  end

  # Founding membership (FoundingOffer): the app's Plus founding lifetime, with store buttons on the web.
  def founding_member
    @founding_count = FoundingMember.count
  end


  def about
    @resort_count = Resort.north_america.count
    @international_count = Resort.international.count
  end

  def author
    @guides = Guide.all
    @takes = ResortVisit.published.includes(:resort).sort_by { |v| v.resort.name }
  end

  def affiliate_disclosure
  end

  def gear
    @items = GearItem.visible.ordered.to_a
    raise ActionController::RoutingError, "No public gear yet" if @items.empty?
  end

  def opening_dates
    @totals = Resort.projected_totals
    @resorts = Resort.north_america.where.not(opening_date: nil).order(:opening_date, :name)
    @unknown = Resort.north_america.where(opening_date: nil).order(:name)
    @checked_on = [ Resort.openings_checked_on, Resort.maximum(:facts_checked_on) ].compact.max
  end

  def christmas
    @month = SkiMonth.find("december")
  end

  # White Christmas odds data study (WhiteChristmas, db/christmas_snow.yml).
  def white_christmas
    raise ActiveRecord::RecordNotFound if WhiteChristmas.rows.empty?
  end

  # MLK and Presidents' Day weekend snow studies (HolidaySnow, db/holiday_snow.yml).
  def holiday_snow
    @key = params[:holiday].presence_in(HolidaySnow::HOLIDAYS.keys) or raise ActiveRecord::RecordNotFound
    raise ActiveRecord::RecordNotFound if HolidaySnow.rows(@key).empty?
    @totals = Resort.projected_totals
  end

  def open_now
    @totals = Resort.projected_totals
    @resorts = Resort.north_america.where.not(opening_date: nil).to_a
    @checked_on = Resort.openings_checked_on
  end

  # Spanish page for skiers flying from Mexico (MexicoSki, db/mexico_flights.yml).
  def mexico
    @totals = Resort.projected_totals
  end

  def blackouts; end

  def pass_price_dates; end

  def get_app; end

  def plus; end

  # The iPhone app's Alerts settings (works on the web too, for browsers with notifications on).
  def notifications; end

  def black_friday
    @today = Date.current
    @gear = BlackFridayDeals.gear(@today)
    @passes = BlackFridayDeals.passes(@today)
  end

  def epic_day_pass
    @tickets = YAML.load_file(Rails.root.join("db/lift_tickets.yml"), permitted_classes: [ Date ])
    @resorts = Resort.where(slug: @tickets.fetch("resorts").keys).index_by(&:slug)
  end
end
