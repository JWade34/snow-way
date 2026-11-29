require "test_helper"

# Internal links that help Google find every page (docs/seo/internal-links-2026-11-29.md).
class InternalLinksTest < ActiveSupport::TestCase
  test "every guide in a topic is linked from at least one other guide's related list" do
    GuideTopic.all.each do |topic|
      guides = topic.guide_slugs.filter_map { |s| Guide.all.find { |g| g.slug == s } }
      next if guides.size < 2
      linked = guides.flat_map { |g| g.related.map(&:slug) }.to_set
      orphans = guides.map(&:slug).reject { |s| linked.include?(s) }
      assert_empty orphans, "#{topic.name}: no related links to #{orphans.join(", ")}"
    end
  end

  test "related guides never include the guide itself and stay within the limit" do
    Guide.all.each do |g|
      rel = g.related
      assert_not_includes rel.map(&:slug), g.slug
      assert rel.size <= 8
    end
  end
end
