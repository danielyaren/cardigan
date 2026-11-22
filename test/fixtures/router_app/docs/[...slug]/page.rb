# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Docs
    module Slug
      module Page
        include Cardigan::HTML::DSL

        #: (slug: Array[String]) -> Cardigan::Element
        def Page(slug:)
          article { h1("Docs: #{slug.join("/")}") }
        end
      end
    end
  end
end
