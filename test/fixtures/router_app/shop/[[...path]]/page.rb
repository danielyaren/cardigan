# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Shop
    module Path
      module Page
        include Cardigan::HTML::DSL

        #: (path: Array[String]) -> Cardigan::Element
        def Page(path:)
          section { h1("Shop: #{path.empty? ? "root" : path.join("/")}") }
        end
      end
    end
  end
end
