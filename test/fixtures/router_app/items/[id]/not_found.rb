# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Items
    module Id
      module NotFound
        include Cardigan::HTML::DSL

        #: (path: String) -> Cardigan::Element
        def not_found(path:)
          div(class: "item-not-found") { p("Item missing at #{path}") }
        end
      end
    end
  end
end
