# frozen_string_literal: true

module RailsSample
  module Pages
    module Posts
      module Id
        module Page
          include Cardigan::HTML::DSL

          def page(id:)
            article(class: "card") {
              span("/posts/[id]", class: "badge")
              h1("Post ##{id}")
              p("Rendered dynamically for id=#{id} on Rails #{Rails.version}.", class: "muted")
              a("← Back to all posts", href: "/posts")
            }
          end
        end
      end
    end
  end
end
