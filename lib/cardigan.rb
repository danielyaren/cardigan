# typed: strict
# frozen_string_literal: true

require_relative "cardigan/nodes"
require_relative "cardigan/render_context"
require_relative "cardigan/element"
require_relative "cardigan/patch"
require_relative "cardigan/diff"
require_relative "cardigan/html/dsl"

module Cardigan
  #: (Cardigan::Element) -> String
  def self.to_html(element)
    element.to_html
  end

  #: (Cardigan::ChildNode, Cardigan::ChildNode) -> Array[Cardigan::Patch]
  def self.diff(old_node, new_node)
    Cardigan::Diff.diff(old_node, new_node)
  end
end
