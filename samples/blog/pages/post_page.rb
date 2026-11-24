# typed: strict
# frozen_string_literal: true

module BlogSample
  module Pages
    module PostDetail
      include Cardigan::HTML::DSL
      include BlogSample::UI

      #: (post: BlogSample::Post) -> Cardigan::Element
      def post_page(post:)
        site_layout(title: post.title, current_page: "posts.html") {
          article {
            a("← Back to all posts", href: "posts.html")
            h1(post.title)
            p("#{post.author.name} · #{post.published_on}", class: "article-meta")

            div(class: "badges") {
              badge("Featured", tone: :accent) if post.featured
              post.tags.each { |t| badge(t) }
            }

            post.paragraphs.each { |para| p(para) }

            if post.code_example
              pre {
                code(post.code_example)
              }
            end

            card { |card|
              card.header(post.author.name)
              card.body {
                p(post.author.role)
                p(post.author.bio)
              }
            }
          }
        }
      end
    end
  end
end
