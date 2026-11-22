# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require_relative "../samples/blog/build"

class BlogSampleTest < Minitest::Test
  #: () -> void
  def test_builds_complete_blog_website
    Dir.mktmpdir do |dir|
      files = BlogSample::Builder.new.build(dir)
      basenames = files.map { |f| File.basename(f) }.sort

      expected_files = [
        "about.html",
        "index.html",
        "introducing-cardigan.html",
        "posts.html",
        "snapshot-testing-with-insta.html",
        "type-safe-slots.html"
      ]

      assert_equal expected_files, basenames

      index_html = File.read(File.join(dir, "index.html"))

      assert_includes index_html, "<!DOCTYPE html>"
      assert_includes index_html, "Cozy, typed UI in pure Ruby."
      assert_includes index_html, 'href="introducing-cardigan.html"'

      article_html = File.read(File.join(dir, "introducing-cardigan.html"))

      assert_includes article_html, "card.header(&quot;Hello, Cardigan&quot;)"
      assert_includes article_html, "Creator of Cardigan"
    end
  end
end
