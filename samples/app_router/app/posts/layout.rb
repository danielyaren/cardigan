# typed: strict
# frozen_string_literal: true

module RouterSample
  module Posts
    module Layout
      include Cardigan::HTML::DSL

      #: () { () -> void } -> Cardigan::Element
      def Layout(&children)
        div(class: "posts-shell") {
          aside(class: "posts-sidebar") {
            h2("Blog")
            a("All Posts", href: "/posts")
          }
          div(&children).cx("posts-content")
        }
      end
    end
  end
end
