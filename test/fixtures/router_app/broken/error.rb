# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Broken
    module Error
      include Cardigan::HTML::DSL

      #: (error: StandardError) -> Cardigan::Element
      def error(error:)
        div(class: "error-boundary") { h1("Caught: #{error.message}") }
      end
    end
  end
end
