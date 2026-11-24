# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Slow
    module Page
      include Cardigan::HTML::DSL

      #: () -> Cardigan::Element
      def page
        h1("Slow Page Loaded")
      end
    end
  end
end
