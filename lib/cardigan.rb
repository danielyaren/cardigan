# typed: strict
# frozen_string_literal: true

require_relative "cardigan/nodes"
require_relative "cardigan/render_context"
require_relative "cardigan/element"
require_relative "cardigan/html/dsl"

module Cardigan
  #: (Cardigan::Element) -> String
  def self.to_html(element)
    element.to_html
  end
end
