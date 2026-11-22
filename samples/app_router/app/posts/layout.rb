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
            h2("Posts Layout")
            ul {
              li { a("All Posts", href: "/posts") }
              li { a("Post #1", href: "/posts/1") }
              li { a("Post #42", href: "/posts/42") }
            }
          }
          div(&children).cx("posts-content")
        }
      end
    end
  end
end
