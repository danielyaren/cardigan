# frozen_string_literal: true

module RailsSample
  module Pages
    module Page
      include Cardigan::HTML::DSL
      include Cardigan::Interactive

      def counter_island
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

      def page
        div(class: "stack") {
          section(class: "card") {
            span("Rails #{Rails.version} + Cardigan", class: "badge")
            h1("Cardigan running on Rails")
            p("Mounted in 1 line via Cardigan::App — file-based routing, nested layouts, interactive islands, and streaming Suspense.", class: "muted")
          }

          raw(RailsSample::CARDIGAN.mount_island { counter_island }.to_html)

          raw(
            RailsSample::CARDIGAN.mount_suspense(
              fallback: div(class: "card") {
                span("Suspense (SSE)", class: "badge")
                h2("Loading recent activity...")
                p("Streaming from server in ~1s...", class: "muted")
              },
              delay: 1.0
            ) {
              div(class: "card card-active") {
                span("Suspense Resolved via SSE", class: "badge")
                h2("Recent Activity Loaded!")
                p("This card streamed in asynchronously over /_cardigan/stream after SSR completed.", class: "muted")
              }
            }.to_html
          )
        }
      end
    end
  end
end
