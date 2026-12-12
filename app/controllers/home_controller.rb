class HomeController < ApplicationController
  def index
    @top_resort = Resort.top_powder_destination
    @top_resorts = Resort.north_america.by_most_snow.limit(5)
    @fresh_resorts = Resort.most_new_snow
    @resort_count = Resort.north_america.count
    @top_summary = ResortSummary.new(@top_resort) if @top_resort
    @search_resorts = Resort.order(:name).pluck(:name, :slug)
    @faqs = build_faqs
  end

  private

  def build_faqs
    faqs = []
    if @top_resort
      total = @top_resort.projected_snowfall_7_day
      runners = @top_resorts.drop(1).first(2).select { |r| r.projected_snowfall_7_day > 0 }.map { |r| "#{r.name} (#{r.projected_snowfall_7_day}\")" }
      faqs << { question: "Which ski resort is getting the most snow this week?",
                answer: "As of #{Date.current.strftime("%B %-d, %Y")}, #{@top_resort.name} in #{@top_resort.state_province} leads North American ski resorts with #{total}\" of snow forecast over the next 7 days" \
                        "#{runners.any? ? ", followed by #{runners.to_sentence}" : ""}." }
    end
    if (fresh = @fresh_resorts.first)
      others = @fresh_resorts.drop(1).first(2).map { |r| "#{r.name} (#{r.measured_24h_in.to_f.round}\")" }
      faqs << { question: "Which ski resort got the most new snow in the last 24 hours?",
                answer: "As of #{Time.current.in_time_zone("America/Denver").strftime("%B %-d, %Y at %-l %p")} Mountain Time, #{fresh.name} in #{fresh.state_province} had the most measured new snow in the last 24 hours, " \
                        "#{fresh.measured_24h_in.to_f.round}\"#{others.any? ? ", followed by #{others.to_sentence}" : ""}. Measured hourly at USDA SNOTEL stations near each resort." }
    end
    faqs << { question: "How often are SnowWay's snow forecasts updated?",
              answer: "Every 6 hours. Each update pulls a fresh 16-day forecast for all #{@resort_count} resorts." }
    faqs << { question: "Where does SnowWay's snow forecast data come from?",
              answer: "Forecasts come from Open-Meteo, which blends national weather models, and are calculated at each resort's mid-mountain elevation (with the summit shown too), not the nearest town." }
    faqs << { question: "How far ahead can you trust a ski resort snow forecast?",
              answer: "Snow forecasts are most reliable within about 3 days and useful out to about 7. Beyond 7 days they show possible storms, not amounts to plan around, which is why SnowWay ranks resorts on the 7-day total." }
    faqs
  end
end
