require "test_helper"

# 2026-12-15 (Justin OK): pages that earned ~0 Google clicks stay live but carry noindex and leave the sitemap,
# IndexNow and Bing submit. docs/growth/prune-proposal-2026-12-15.md
class SearchPruneTest < ActionDispatch::IntegrationTest
  NOINDEX = "meta[name=robots][content='noindex, follow']"

  test "resort weather pages stay live, noindexed and out of every search list" do
    r = Resort.first
    get "/resorts/#{r.slug}/weather"
    assert_response :success
    assert_select NOINDEX
    refute_includes SitePages.all_paths, "/resorts/#{r.slug}/weather"
    refute SitePages.forecast_urls.any? { |u| u.end_with?("/weather") }
    get "/sitemap.xml"
    assert_no_match %r{/resorts/[^<]+/(weather|webcams|trail-map)</loc>}, response.body
  end

  test "resort pages themselves stay indexable" do
    get "/resorts/#{Resort.first.slug}"
    assert_response :success
    assert_select "meta[name=robots][content^='index, follow']"
    assert_includes SitePages.all_paths, "/resorts/#{Resort.first.slug}"
  end

  test "only the kept snow places and winter towns are in search" do
    kept, cut = SnowPlace.all.partition(&:search?)
    assert_equal SnowPlace::SEARCH_SLUGS.sort, kept.map(&:slug).sort
    kept.each { |pl| assert_includes SitePages.all_paths, pl.path }
    cut.each { |pl| refute_includes SitePages.all_paths, pl.path }
    WinterTown.all.each { |t| assert_equal t.search?, SitePages.all_paths.include?(t.path), t.path }
  end

  test "sitemap gives a lastmod only where it is true" do
    get "/sitemap.xml"
    assert_match %r{<loc>https://snowway.app/where-is-it-snowing</loc><lastmod>}, response.body
    assert_match %r{<loc>https://snowway.app/ski-size-chart</loc></url>}, response.body
    assert_match %r{/lift-tickets</loc><lastmod>2026-12-(18|22)</lastmod>}, response.body # 12-22 where a PageNote was written
  end
  test "bike park and snowmobile town pages stay live, noindexed and out of search; hubs stay" do
    park, town = BikePark.all.first, SnowmobileTown.all.first
    [ park.path, "/bike-parks-near-me", "/bike-parks-in-#{BikePark.state_slug(BikePark.states.keys.first)}", town.path ].each do |path|
      get path
      assert_response :success
      assert_select NOINDEX
      refute_includes SitePages.all_paths, path
    end
    %w[/bike-parks /snowmobile-rentals].each do |hub|
      get hub
      assert_select "meta[name=robots][content^='index, follow']"
      assert_includes SitePages.all_paths, hub
    end
  end
end
