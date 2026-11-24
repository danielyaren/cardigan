# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Broken
    module Page
      include Cardigan::HTML::DSL

      #: () -> Cardigan::Element
      def page
        Kernel.raise "boom"
      end
    end
  end
end
