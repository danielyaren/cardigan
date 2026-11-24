# typed: strict
# frozen_string_literal: true

module ConventionsApp
  module Api
    module Items
      module Route
        #: (search_params: Hash[String, String]) -> Hash[Symbol, untyped]
        def get(search_params:)
          { items: %w[a b], filter: search_params["q"] }
        end

        #: (body: String) -> [Integer, Hash[String, String], Array[String]]
        def post(body:)
          [201, { "content-type" => "application/json" }, [body]]
        end
      end
    end
  end
end
