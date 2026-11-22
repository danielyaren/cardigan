# typed: strict
# Mockup 01: Functional Components + Type-Safe Block Slots

module UI
  module Cards
    include Cardigan::HTML::DSL

    class CardSlots
      include Cardigan::HTML::DSL

      #: (String) -> Cardigan::Element
      def header(title)
        div(class: "card-header") { h2(title) }
      end

      #: () { () -> void } -> Cardigan::Element
      def body(&children)
        div(class: "card-body", &children)
      end

      #: () { () -> void } -> Cardigan::Element
      def footer(&children)
        div(class: "card-footer", &children)
      end
    end

    #: (?highlighted: bool, ?key: Cardigan::Key) { (CardSlots) -> void } -> Cardigan::Element
    def Card(highlighted: false, key: nil, &block)
      slots = CardSlots.new
      div(key: key) { block.call(slots) }
        .cx("card")
        .when(highlighted) { |el| el.cx("card-highlighted") }
    end
  end

  module Overlays
    include Cardigan::HTML::DSL

    class ModalSlots
      include Cardigan::HTML::DSL

      #: (String) -> Cardigan::Element
      def header(title)
        div(class: "modal-header") { h2(title) }
      end

      #: () { () -> void } -> Cardigan::Element
      def body(&children)
        div(class: "modal-body", &children)
      end

      #: () { () -> void } -> Cardigan::Element
      def footer(&children)
        div(class: "modal-footer", &children)
      end
    end

    #: (?open: bool, ?size: Symbol) { (ModalSlots) -> void } -> Cardigan::Element
    def Modal(open: false, size: :md, &block)
      slots = ModalSlots.new
      div(role: "dialog") { block.call(slots) }
        .cx("modal", "modal-#{size}")
        .when(open) { |el| el.cx("modal-open") }
        .aria(modal: true)
    end
  end

  include Cards
  include Overlays
end

# --- Example Usage ---
#
# Card(highlighted: true) { |card|
#   card.header("Profile")
#   card.body { p("Hello, #{user.name}") }
#   card.footer { button("Save").on_click { save! } }
# }
#
# Modal(open: confirm_delete, size: :sm) { |modal|
#   modal.header("Delete project?")
#   modal.body { p("This action cannot be undone.") }
#   modal.footer { button("Delete").cx("btn-danger") }
# }
