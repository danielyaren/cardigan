# typed: strict
# Mockup 01: Simple Functional Card & Compound Components

module UI
  include Cardigan::HTML::DSL

  # Simple functional component with optional element props and children block.
  #
  #: (?title: String?, ?footer: Cardigan::Node?, ?highlighted: bool, ?key: (String | Integer)?) ?{ () -> void } -> Cardigan::Element
  def Card(title: nil, footer: nil, highlighted: false, key: nil, &children)
    div(key: key) {
      h2(title).cx("card-title") if title
      div(&children).cx("card-body") if children
      div(footer).cx("card-footer") if footer
    }
    .cx("card")
    .when(highlighted) { _1.cx("card-highlighted") }
  end

  # Compound subcomponents sharing the `Card` namespace (like <Card.Header> in React).
  module Card
    extend self
    include Cardigan::HTML::DSL

    #: (String) -> Cardigan::Element
    def Header(title)
      div(class: "card-header") { h2(title) }
    end

    #: () { () -> void } -> Cardigan::Element
    def Body(&children)
      div(class: "card-body", &children)
    end

    #: () { () -> void } -> Cardigan::Element
    def Footer(&children)
      div(class: "card-footer", &children)
    end
  end
end

# --- Example Usage ---
#
# # 1. Props style:
# Card(
#   title: "Profile",
#   highlighted: true,
#   footer: button("Save").on_click { save! }
# ) {
#   p("Hello, #{user.name}")
# }
#
# # 2. Compound component style:
# Card(highlighted: true) {
#   Card.Header("Profile")
#   Card.Body { p("Hello, #{user.name}") }
#   Card.Footer { button("Save").on_click { save! } }
# }
