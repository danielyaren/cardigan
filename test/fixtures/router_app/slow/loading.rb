# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Slow
    module Loading
      include Cardigan::HTML::DSL

      #: () -> Cardigan::Element
      def loading
        p("Loading slow page...")
      end
    end
  end
end
