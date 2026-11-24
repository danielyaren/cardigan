# frozen_string_literal: true

module RailsSample
  module Pages
    module Posts
      module Page
        include Cardigan::HTML::DSL

        def page
          section(class: "stack") {
            div(class: "card") {
              span("/posts", class: "badge")
              h1("Posts on Rails")
              p("Rendered by Cardigan::Router mounted inside Rails.", class: "muted")
            }
            div(class: "card") {
              h2 { a("Post #1 — Cardigan + Rails", href: "/posts/1") }
              p("Nested layouts + dynamic [id] segments inside Rails.", class: "muted")
            }
            div(class: "card") {
              h2 { a("Post #42 — Interactive Islands", href: "/posts/42") }
              p("Minimal DOM patches over Rails ActionController::API.", class: "muted")
            }
          }
        end
      end
    end
  end
end
