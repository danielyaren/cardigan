# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Items
    module Id
      module Page
        include Cardigan::HTML::DSL

        #: (id: String) -> Cardigan::Element
        def Page(id:)
          not_found! if id == "missing"

          h1("Item #{id}")
        end
      end
    end
  end
end
