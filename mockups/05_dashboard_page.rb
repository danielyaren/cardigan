# typed: strict
# Mockup 05: Generics (DataTable[T]) + Full Next.js-Style Page with Suspense

module TableComponents
  include Cardigan::HTML::DSL

  #: [T] (rows: Array[T], columns: Array[Column[T]], key_by: ^(T) -> (String | Integer)) -> Cardigan::Element
  def DataTable(rows:, columns:, key_by:)
    table(class: "data-table") {
      thead {
        tr {
          columns.each { |col| th(col.header) }
        }
      }
      tbody {
        rows.each do |row|
          tr(key: key_by.call(row)) {
            columns.each { |col| td { col.render_cell.call(row) } }
          }
        end
      }
    }
  end
end

# app/dashboard/page.rb
module App
  module Dashboard
    module Page
      extend self
      include Cardigan::HTML::DSL
      include PostComponents
      include UserWidgets

      #: (user_id: Integer) -> Cardigan::Element
      def render(user_id:)
        current_user = User.find(user_id)

        main(class: "dashboard") {
          header {
            h1("Welcome back, #{current_user.name}")
          }

          div(class: "grid") {
            # Streams in asynchronously once DB query finishes (Fiber-powered)
            Suspense(fallback: p("Loading recent posts...").cx("muted")) {
              posts = Post.recent(limit: 10)
              PostFeed(posts: posts)
            }

            # Interactive island hydrated over WebSocket / HTTP
            SearchableUsers(users: User.all.to_a)
          }
        }
      end
    end
  end
end
