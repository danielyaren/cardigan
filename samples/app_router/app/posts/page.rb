# typed: strict
# frozen_string_literal: true

module RouterSample
  module Posts
    module Page
      include Cardigan::HTML::DSL

      #: () -> Cardigan::Element
      def page
        section(class: "posts-index stack") {
          div(class: "card") {
            span("/posts", class: "badge")
            h1("All Posts")
            p("Wrapped in both app/layout.rb and app/posts/layout.rb.", class: "muted")
          }
          div(class: "card") {
            h2 { a("Post #1 — Getting Started", href: "/posts/1") }
            p("Dynamic route matched via app/posts/[id]/page.rb.", class: "muted")
          }
          div(class: "card") {
            h2 { a("Post #42 — Nested Layouts", href: "/posts/42") }
            p("The sidebar stays intact across /posts and /posts/:id.", class: "muted")
          }
        }
      end
    end
  end
end
