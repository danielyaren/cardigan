# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module PrivateHelper
    include Cardigan::HTML::DSL

    #: () -> Cardigan::Element
    def page
      p("Should never be routed")
    end
  end
end
