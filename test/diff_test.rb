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

  #: () -> void
  def test_mixed_keyed_and_unkeyed_siblings_reconcile_without_rewriting_list
    old_tree = div {
      header { h1("Feed") }
      p("First", key: 1)
      p("Second", key: 2)
      p("Third", key: 3)
      footer("End")
    }

    # Removing key 1 should emit only a single remove_child at index 1.
    after_remove = div {
      header { h1("Feed") }
      p("Second", key: 2)
      p("Third", key: 3)
      footer("End")
    }

    assert_equal(
      [{ op: "remove_child", path: [], index: 1 }],
      Cardigan.diff(old_tree, after_remove).map(&:to_h)
    )

    # Inserting key 0 before key 1 should emit only a single insert_child at index 1.
    after_insert = div {
      header { h1("Feed") }
      p("Zero", key: 0)
      p("First", key: 1)
      p("Second", key: 2)
      p("Third", key: 3)
      footer("End")
    }

    assert_equal(
      [{ op: "insert_child", path: [], index: 1, html: "<p>Zero</p>" }],
      Cardigan.diff(old_tree, after_insert).map(&:to_h)
    )
  end

  #: () -> void
  def test_duplicate_sibling_keys_raise_error
    old_tree = ul { li("A", key: 1) }
    dup_tree = ul {
      li("A", key: 1)
      li("B", key: 1)
    }

    assert_raises(Cardigan::DuplicateKeyError) do
      Cardigan.diff(old_tree, dup_tree)
    end
  end
end
