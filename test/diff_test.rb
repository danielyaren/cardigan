# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require "insta/minitest"
require_relative "../lib/cardigan"

class DiffTest < Minitest::Test
  include Cardigan::HTML::DSL

  #: () -> void
  def test_identical_trees_produce_no_patches
    old_tree = div(class: "card") { h1("Hello") }
    new_tree = div(class: "card") { h1("Hello") }

    assert_empty Cardigan.diff(old_tree, new_tree)
  end

  #: () -> void
  def test_text_and_attribute_updates
    old_tree = div(class: "card") {
      h1("Count: 0")
      button("Save", type: "submit").disabled(false)
    }

    new_tree = div(class: "card card-highlighted") {
      h1("Count: 1")
      button("Saving...", type: "submit").disabled(true)
    }

    patches = Cardigan.diff(old_tree, new_tree).map(&:to_h)

    assert_snapshot(patches, serializer: :json)
  end

  #: () -> void
  def test_attribute_removal_and_tag_replacement
    old_tree = div(class: "box") {
      span("Loading").id("status").data(busy: true)
    }

    new_tree = div {
      p("Done")
    }

    patches = Cardigan.diff(old_tree, new_tree).map(&:to_h)

    assert_snapshot(patches, serializer: :json)
  end

  #: () -> void
  def test_unkeyed_child_insert_and_remove
    old_list = ul {
      li("One")
      li("Two")
      li("Three")
    }

    grown = ul {
      li("One")
      li("Two")
      li("Three")
      li("Four")
    }

    shrunk = ul {
      li("One")
    }

    assert_equal(
      [{ op: "insert_child", path: [], index: 3, html: "<li>Four</li>" }],
      Cardigan.diff(old_list, grown).map(&:to_h)
    )

    assert_equal(
      [
        { op: "remove_child", path: [], index: 2 },
        { op: "remove_child", path: [], index: 1 }
      ],
      Cardigan.diff(old_list, shrunk).map(&:to_h)
    )
  end

  #: () -> void
  def test_keyed_list_reconciliation
    old_list = ul {
      li("Apple", key: "a")
      li("Banana", key: "b")
      li("Cherry", key: "c")
    }

    # Remove "b", move "c" to index 0, update "a" text, insert "d" at end
    new_list = ul {
      li("Cherry", key: "c")
      li("Apple (organic)", key: "a").cx("featured")
      li("Date", key: "d")
    }

    patches = Cardigan.diff(old_list, new_list).map(&:to_h)

    assert_snapshot(patches, serializer: :json)
  end
end
