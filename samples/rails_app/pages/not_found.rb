# frozen_string_literal: true

module RailsSample
  module Pages
    module NotFound
      include Cardigan::HTML::DSL

      def not_found(path:)
        section(class: "card") {
          span("404", class: "badge")
          h1("404 — Page Not Found")
          p("No Cardigan or Rails route matched #{path}.", class: "muted")
          a("← Back home", href: "/")
        }
      end
    end
  end
end
