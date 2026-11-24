# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Layout
    include Cardigan::HTML::DSL

    #: () { () -> void } -> Cardigan::Element
    def layout(&children)
      html { body(&children) }
    end
  end
end
