# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/cardigan"

module TestUI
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

  #: (?title: String?, ?footer: Cardigan::Node?, ?highlighted: bool, ?key: Cardigan::Key) ?{ () -> void } -> Cardigan::Element
  def card(title: nil, footer: nil, highlighted: false, key: nil, &children)
    div(key: key) {
      h2(title).cx("card-title") if title
      div(&children).cx("card-body") if children
      div(footer).cx("card-footer") if footer
    }
      .cx("card")
      .when(highlighted) { |el| el.cx("card-highlighted") }
  end

  #: (?highlighted: bool, ?key: Cardigan::Key) { (TestUI::CardSlots) -> void } -> Cardigan::Element
  def slotted_card(highlighted: false, key: nil, &block)
    slots = CardSlots.new
    div(key: key) { block.call(slots) }
      .cx("card")
      .when(highlighted) { |el| el.cx("card-highlighted") }
  end
end

class CardiganTest < Minitest::Test
  include Cardigan::HTML::DSL
  include TestUI

  #: () -> void
  def test_card_props_and_fluent_modifiers
    el = card(
      title: "Profile",
      highlighted: true,
      footer: button("Save").on_click { "saved" }
    ) {
      p("Hello, Alice")
    }

    expected = '<div class="card card-highlighted">' \
               '<h2 class="card-title">Profile</h2>' \
               '<div class="card-body"><p>Hello, Alice</p></div>' \
               '<div class="card-footer"><button>Save</button></div>' \
               "</div>"

    assert_equal expected, el.to_html
  end

  #: () -> void
  def test_element_prop_reparenting_inside_outer_container
    # `footer: button("Save")` is evaluated while `section` is the active parent;
    # reparenting must detach it from `section` so it only appears in `.card-footer`.
    tree = section {
      card(
        title: "Nested",
        footer: button("Save")
      ) {
        p("Body")
      }
    }

    expected = "<section>" \
               '<div class="card">' \
               '<h2 class="card-title">Nested</h2>' \
               '<div class="card-body"><p>Body</p></div>' \
               '<div class="card-footer"><button>Save</button></div>' \
               "</div>" \
               "</section>"

    assert_equal expected, tree.to_html
    assert_equal 1, tree.children.length
  end

  #: () -> void
  def test_slotted_card_components
    el = slotted_card(highlighted: false) { |card|
      card.header("Settings")
      card.body { p("Manage account") }
      card.footer { button("Done") }
    }

    expected = '<div class="card">' \
               '<div class="card-header"><h2>Settings</h2></div>' \
               '<div class="card-body"><p>Manage account</p></div>' \
               '<div class="card-footer"><button>Done</button></div>' \
               "</div>"

    assert_equal expected, el.to_html
  end

  #: () -> void
  def test_escaping_and_raw_html
    el = div {
      p("<script>alert('xss')</script>")
      p {
        text "Hello, "
        strong("Alice & Bob")
      }
      raw("<span>trusted</span>")
    }

    expected = "<div>" \
               "<p>&lt;script&gt;alert(&#39;xss&#39;)&lt;/script&gt;</p>" \
               "<p>Hello, <strong>Alice &amp; Bob</strong></p>" \
               "<span>trusted</span>" \
               "</div>"

    assert_equal expected, el.to_html
  end

  #: () -> void
  def test_void_elements_boolean_attrs_data_and_aria
    el = form(class: "login") {
      input(type: "email", name: "email", required: true)
        .id("user-email")
        .data(test_id: "email-input")
        .aria(invalid: false, label: "Email")
      br
      button("Submit", type: "submit").disabled(true)
    }

    expected = '<form class="login">' \
               '<input type="email" name="email" required id="user-email" ' \
               'data-test-id="email-input" aria-label="Email">' \
               "<br>" \
               '<button type="submit" disabled>Submit</button>' \
               "</form>"

    assert_equal expected, el.to_html
  end

  #: () -> void
  def test_block_string_return_and_event_registration
    clicked = false #: bool
    btn = button { "Click me" }.on_click { clicked = true }

    assert_equal "<button>Click me</button>", btn.to_html
    handler = btn.events["click"]

    assert handler
    handler&.call

    assert clicked
  end

  #: () -> void
  def test_key_preservation_for_diffing
    list = ul {
      %w[a b].each_with_index do |item, idx|
        li(item, key: idx)
      end
    }

    keys = list.children.filter_map { |c| c.key if c.is_a?(Cardigan::Element) }

    assert_equal [0, 1], keys
    assert_equal "<ul><li>a</li><li>b</li></ul>", list.to_html
  end

  #: () -> void
  def test_raw_and_text_reparenting_inside_outer_container
    doc = head {
      title("Demo")
      style(raw("body { color: red; }"))
      p(text("Hello"))
    }

    expected = "<head><title>Demo</title><style>body { color: red; }</style><p>Hello</p></head>"

    assert_equal expected, doc.to_html
    assert_equal 3, doc.children.length
  end
end
