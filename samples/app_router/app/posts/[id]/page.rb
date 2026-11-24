# typed: strict
# frozen_string_literal: true

module RouterSample
  module Posts
    module Id
      module Page
        include Cardigan::HTML::DSL

        #: (id: String) -> Cardigan::Element
        def page(id:)
          article(class: "post-detail card") {
            span("/posts/[id]", class: "badge")
            h1("Post ##{id}")
            p("Rendered dynamically for id=#{id} inside nested layouts.", class: "muted")
            a("← Back to all posts", href: "/posts")
          }
        end
      end
    end
  end
end
