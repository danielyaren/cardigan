# typed: strict
# frozen_string_literal: true

module RouterSample
  module Posts
    module Id
      module Page
        include Cardigan::HTML::DSL

        #: (id: String) -> Cardigan::Element
        def Page(id:)
          article(class: "post-detail") {
            h1("Post ##{id}")
            p("Rendered dynamically for id=#{id}.")
          }
        end
      end
    end
  end
end
