# frozen_string_literal: true

module RailsSample
  module Pages
    module Page
      include Cardigan::HTML::DSL
      include Cardigan::Interactive

      def CounterIsland
        count = use_state(0)
        n = count.value.to_i

        div(class: "card") {
          span("Interactive Island", class: "badge")
          h2("Live Counter: #{n}")
          div(class: "row") {
            button("-").on_click { count.value = n - 1 }
            button("+", class: "primary").on_click { count.value = n + 1 }
            button("Reset").on_click { count.value = 0 }
          }
          p(n.positive? ? "Patched live via Rails POST /_cardigan/event!" : "Click + to test live DOM patching.", class: "muted")
        }.when(n.positive?) { |el| el.cx("card-active") }
      end

      def Page
        div(class: "stack") {
          section(class: "card") {
            span("Rails #{Rails.version} + Cardigan", class: "badge")
            h1("Cardigan running on Rails")
            p("File-based routing, nested layouts, and live interactive islands mounted directly inside a Rails app.", class: "muted")
          }

          raw(RailsSample.mount_island { CounterIsland() }.to_html)
        }
      end
    end
  end
end
