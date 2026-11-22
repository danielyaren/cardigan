# typed: strict
# frozen_string_literal: true

module RouterSample
  module Page
    include Cardigan::HTML::DSL

    #: () -> Cardigan::Element
    def Page
      section(class: "home") {
        h1("Welcome to Cardigan")
        p("Next.js-style file-based routing in pure Ruby.")
      }
    end
  end
end
