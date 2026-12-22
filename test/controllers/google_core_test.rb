require "test_helper"

# 2026-12-22 (Justin OK): Google indexes only the core pages; Bing and the AI engines keep the whole site.
class GoogleCoreTest < ActionDispatch::IntegrationTest
  GOOGLE_NOINDEX = "meta[name=googlebot][content='noindex, follow']"

  test "a core page is indexable for everyone" do
    get "/"
    assert_select "meta[name=robots][content^='index, follow']"
    assert_select GOOGLE_NOINDEX, count: 0
  end

  test "a page outside the core is noindexed for Google only" do
    resort = Resort.all.find { |r| !GoogleCore.include?("/resorts/#{r.slug}") }
    get "/resorts/#{resort.slug}"
    assert_response :success
    assert_select "meta[name=robots][content^='index, follow']"
    assert_select GOOGLE_NOINDEX
  end

  test "pages already noindexed for everyone get no extra googlebot tag" do
    get "/resorts/#{Resort.first.slug}/weather"
    assert_select "meta[name=robots][content='noindex, follow']"
    assert_select GOOGLE_NOINDEX, count: 0
  end

  test "sitemap.xml lists only core pages and sitemap-all.xml lists every page" do
    get "/sitemap.xml"
    core = response.body.scan(%r{<loc>https://snowway.app([^<]*)</loc>}).flatten.map { |p| p.presence || "/" }
    assert core.any?
    assert core.all? { |p| GoogleCore.include?(p) }, (core.reject { |p| GoogleCore.include?(p) }).first(5).inspect
    get "/sitemap-all.xml"
    all = response.body.scan(%r{<loc>https://snowway.app([^<]*)</loc>}).flatten
    assert_operator all.size, :>, core.size
  end

end
