require "test_helper"

class PageNoteTest < ActiveSupport::TestCase
  test "every note is complete, sourced and written in house style" do
    PageNote.all.each do |path, note|
      assert path.start_with?("/"), path
      assert note.heading.present?, "#{path}: heading"
      assert_operator note.words, :>=, 150, "#{path}: too short"
      assert_operator note.sources.size, :>=, 1, "#{path}: needs a source"
      text = ([ note.heading ] + note.paragraphs).join(" ")
      refute_match(/[—–]/, text, "#{path}: no em or en dashes")
      text.scan(/\]\((\/[^)\s]*)\)/).flatten.each { |link| assert GoogleCore.include?(link) || link.start_with?("/resorts/", "/guides/"), "#{path}: link #{link}" }
    end
  end

  test "headings are not reused across pages" do
    headings = PageNote.all.values.map { |n| n.heading.downcase }
    assert_equal headings.size, headings.uniq.size, headings.tally.select { |_, c| c > 1 }.keys.inspect
  end

  test "lastmod is the later of the note date and the page's own date" do
    path = PageNote.all.keys.first
    assert_equal PageNote::WRITTEN_ON, PageNote.lastmod(path)
    assert_equal Date.new(2027, 1, 5), PageNote.lastmod(path, Date.new(2027, 1, 5))
    assert_nil PageNote.lastmod("/no-such-page")
  end
end
