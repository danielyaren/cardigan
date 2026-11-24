# typed: strict
# frozen_string_literal: true

require "fileutils"
require_relative "../../lib/cardigan"
require_relative "models"
require_relative "ui"
require_relative "pages/home_page"
require_relative "pages/posts_page"
require_relative "pages/post_page"
require_relative "pages/about_page"

module BlogSample
  class Builder
    include Pages::Home
    include Pages::Posts
    include Pages::PostDetail
    include Pages::About

    #: (String) -> Array[String]
    def build(output_dir)
      FileUtils.mkdir_p(output_dir)
      written = [] #: Array[String]

      pages = {
        "index.html" => home_page(posts: Data::POSTS),
        "posts.html" => posts_page(posts: Data::POSTS),
        "about.html" => about_page
      } #: Hash[String, Cardigan::Element]

      Data::POSTS.each do |post|
        pages[post.href] = post_page(post: post)
      end

      pages.each do |filename, element|
        path = File.join(output_dir, filename)
        File.write(path, "<!DOCTYPE html>\n#{element.to_pretty_html}\n")
        written << path
      end

      written
    end
  end
end

if $PROGRAM_NAME == __FILE__
  out_dir = File.expand_path("dist", __dir__)
  files = BlogSample::Builder.new.build(out_dir)
  files.each { |f| puts "Built #{f}" }
end
