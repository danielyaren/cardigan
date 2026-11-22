# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/cardigan"
require_relative "../lib/cardigan/testing/snapshots"
require_relative "cardigan_test"

class SnapshotTest < Minitest::Test
  include Cardigan::HTML::DSL
  include Cardigan::Testing::Snapshots
  include TestUI

  def test_highlighted_card
    el = Card(
      title: "Profile",
      highlighted: true,
      footer: button("Save").cx("btn-primary").on_click { "saved" }
    ) {
      p("Hello, Alice")
      p {
        text "Status: "
        strong("Active")
      }
    }

    assert_snapshot(el)
  end

  def test_login_form
    el = form(class: "login-form") {
      div(class: "field") {
        label("Email", for: "email")
        input(type: "email", name: "email", required: true)
          .id("email")
          .data(test_id: "email-input")
      }
      div(class: "field") {
        label("Password", for: "password")
        input(type: "password", name: "password", required: true).id("password")
      }
      button("Sign in", type: "submit").cx("btn-primary")
    }

    assert_snapshot(el)
  end
end
