# typed: strict
# frozen_string_literal: true

module RouterSample
  module Page
    include Cardigan::HTML::DSL

    #: () -> Cardigan::Element
    def page
      section(class: "home card") {
        span("App Router", class: "badge")
        h1("Welcome to Cardigan")
        p("Next.js-style file-based routing and nested layouts in pure Ruby.", class: "muted")
        a("Browse Posts →", href: "/posts").cx("btn")
      }
    end
  end
end
