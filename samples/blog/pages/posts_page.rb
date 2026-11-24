# typed: strict
# frozen_string_literal: true

module BlogSample
  module Pages
    module Posts
      include Cardigan::HTML::DSL
      include BlogSample::UI

      #: (posts: Array[BlogSample::Post]) -> Cardigan::Element
      def posts_page(posts:)
        site_layout(title: "Posts", current_page: "posts.html") {
          h1("All Posts")
          p("Notes on designing Cardigan, Sorbet strict typing, and server-first Ruby UI.")

          div(class: "stack") {
            posts.each do |post|
              card(highlighted: post.featured, key: post.slug) { |card|
                card.header(post.title, href: post.href)
                card.body {
                  p(post.summary)
                  div(class: "badges") {
                    badge("Featured", tone: :accent) if post.featured
                    post.tags.each { |t| badge(t) }
                  }
                }
                card.footer {
                  span("#{post.author.name} · #{post.published_on}")
                  a("Read article", href: post.href)
                }
              }
            end
          }
        }
      end
    end
  end
end
