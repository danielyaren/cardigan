# typed: strict
# frozen_string_literal: true

module RouterSample
  module Posts
    module Page
      include Cardigan::HTML::DSL

      #: () -> Cardigan::Element
      def Page
        section(class: "posts-index") {
          h1("All Posts")
          ul {
            li { a("Post #1", href: "/posts/1") }
            li { a("Post #42", href: "/posts/42") }
          }
        }
      end
    end
  end
end
