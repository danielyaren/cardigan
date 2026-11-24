# typed: strict
# frozen_string_literal: true

module BlogSample
  module Pages
    module About
      include Cardigan::HTML::DSL
      include BlogSample::UI

      #: () -> Cardigan::Element
      def about_page
        site_layout(title: "About", current_page: "about.html") {
          h1("About Cardigan")
          p("Cardigan is an experimental pure-Ruby web UI framework built for Sorbet strict typing.")

          card { |card|
            card.header("Core Principles")
            card.body {
              ul {
                li("Functional components with keyword-arg props and block children")
                li("Type-safe block slots enforced at compile time by Sorbet")
                li("First-class Element trees with fluent modifiers and auto-escaping")
                li("Snapshot-friendly pretty HTML output with insta-ruby")
              }
            }
            card.footer {
              a("Browse posts", href: "posts.html")
            }
          }
        }
      end
    end
  end
end
