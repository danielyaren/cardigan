# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Marketing
    module Layout
      include Cardigan::HTML::DSL

      #: () { () -> void } -> Cardigan::Element
      def Layout(&children)
        div(class: "marketing-layout", &children)
      end
    end
  end
end
