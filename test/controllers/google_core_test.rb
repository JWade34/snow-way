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
    assert_equal all.map { |p| p.presence || "/" }.uniq.sort, GoogleCore.all_paths.sort
  end

  test "sitemap-removed.xml lists hidden pages until Google has re-read them" do
    hidden = GoogleCore.hidden_paths
    reread, unknown, old = hidden.first(3)
    IndexStatus.create!(path: reread, last_crawled_at: Time.utc(2026, 12, 28), checked_at: Time.current)
    IndexStatus.create!(path: unknown, coverage_state: IndexStatus::UNKNOWN, checked_at: Time.current)
    IndexStatus.create!(path: old, verdict: "PASS", last_crawled_at: Time.utc(2026, 11, 20), checked_at: Time.current)
    get "/sitemap-removed.xml"
    assert_response :success
    listed = response.body.scan(%r{<loc>https://snowway.app([^<]*)</loc>}).flatten
    assert_equal hidden.size - 2, listed.size
    assert_includes listed, old
    assert listed.none? { |p| GoogleCore.include?(p) }
  end
end
