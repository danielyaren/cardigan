# frozen_string_literal: true

module TwitterSample
  module Pages
    module NotFound
      include Cardigan::HTML::DSL

      def not_found(path: "/")
        html(lang: "en") {
          head {
            meta(charset: "utf-8")
            title("Not Found — Chirp")
            link(rel: "stylesheet", href: "/_cardigan/styles.css")
          }
          body {
            div {
              h1("404 — Not Found")
              p("Nothing found at #{path}.").cx(Styles::MUTED)
              p { a("Back to Home", href: "/").cx(Styles::PRIMARY_BTN) }
            }.cx(Styles::EMPTY)
          }
        }
      end
    end
  end
end
