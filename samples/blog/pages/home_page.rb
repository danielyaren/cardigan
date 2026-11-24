# typed: strict
# frozen_string_literal: true

module BlogSample
  module Pages
    module Home
      include Cardigan::HTML::DSL
      include BlogSample::UI

      FEATURES = [
        ["Pure Ruby DSL", "Write HTML with plain Ruby methods, keyword args, and blocks—no ERB or JSX compiler."],
        ["Sorbet Strict",
         "Full static type checking with compact RBS inline comments (#:) and compile-time slot safety."],
        ["Snapshot Ready", "First-class Element trees serialize to clean, pretty-printed HTML for insta-ruby diffs."]
      ].freeze #: Array[[String, String]]

      #: (posts: Array[BlogSample::Post]) -> Cardigan::Element
      def home_page(posts:)
        site_layout(title: "Home", current_page: "index.html") {
          section(class: "hero") {
            h1("Cozy, typed UI in pure Ruby.")
            p("Cardigan brings functional components, fluent modifiers, and Sorbet strict typing to Ruby web apps.")
            link_button("Read the posts", href: "posts.html")
          }

          section(class: "grid") {
            FEATURES.each do |heading, description|
              card { |card|
                card.header(heading)
                card.body { p(description) }
              }
            end
          }

          section {
            h2("Recent Posts")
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
        }
      end
    end
  end
end
