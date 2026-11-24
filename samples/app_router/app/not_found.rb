# typed: strict
# frozen_string_literal: true

module RouterSample
  module NotFound
    include Cardigan::HTML::DSL

    #: (path: String) -> Cardigan::Element
    def not_found(path:)
      section(class: "not-found card") {
        span("404", class: "badge")
        h1("404 — Page Not Found")
        p("No route matched #{path}.", class: "muted")
        a("← Back home", href: "/").cx("btn")
      }
    end
  end
end
