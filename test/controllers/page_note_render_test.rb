require "test_helper"
require "minitest/mock"

class PageNoteRenderTest < ActionDispatch::IntegrationTest
  test "a page with a note shows it with links, bold and sources, and escapes html" do
    resort = Resort.first
    path = "/resorts/#{resort.slug}"
    note = PageNote.new(path, {
      "heading" => "Steep chutes and a tram line",
      "body" => "First **bold** line with a [guide](/guides/x).\n\nSecond <script>alert(1)</script> line.",
      "sources" => [ { "name" => "Official site", "url" => "https://example.com/stats" }, { "name" => "Bad", "url" => "javascript:alert(1)" } ]
    })
    PageNote.stub(:all, { path => note }) do
      get path
    end
    assert_response :success
    assert_select "#page-note-heading", "Steep chutes and a tram line"
    assert_select "section[aria-labelledby=page-note-heading] strong", "bold"
    assert_select "section[aria-labelledby=page-note-heading] a[href='/guides/x']", "guide"
    assert_select "section[aria-labelledby=page-note-heading] a[href='https://example.com/stats']", "Official site"
    assert_select "section[aria-labelledby=page-note-heading] a[href^=javascript]", count: 0
    refute_includes response.body, "<script>alert(1)"
  end

  test "pages without a note render without the section" do
    PageNote.stub(:all, {}) { get "/resorts/#{Resort.first.slug}" }
    assert_response :success
    assert_select "#page-note-heading", count: 0
  end
end
