# typed: strict
# frozen_string_literal: true

require_relative "cardigan/nodes"
require_relative "cardigan/style_sheet"
require_relative "cardigan/render_context"
require_relative "cardigan/element"
require_relative "cardigan/html/dsl"
require_relative "cardigan/patch"
require_relative "cardigan/diff"
require_relative "cardigan/state"
require_relative "cardigan/event"
require_relative "cardigan/sse"
require_relative "cardigan/session"
require_relative "cardigan/suspense"
require_relative "cardigan/client_js"
require_relative "cardigan/route"
require_relative "cardigan/router"
require_relative "cardigan/app"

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
