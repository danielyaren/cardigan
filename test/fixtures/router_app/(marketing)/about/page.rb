# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Marketing
    module About
      module Page
        include Cardigan::HTML::DSL

        #: (search_params: Hash[String, String]) -> Cardigan::Element
        def page(search_params:)
          section {
            h1("About Us")
            p("ref=#{search_params["ref"]}") if search_params["ref"]
          }
        end
      end
    end
  end
end
