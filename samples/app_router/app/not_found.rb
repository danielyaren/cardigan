# typed: strict
# frozen_string_literal: true

module RouterSample
  module NotFound
    include Cardigan::HTML::DSL

    #: (path: String) -> Cardigan::Element
    def NotFound(path:)
      section(class: "not-found") {
        h1("404 — Page Not Found")
        p("No route matched #{path}.")
      }
    end
  end
end
