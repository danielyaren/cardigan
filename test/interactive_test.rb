# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require "insta/minitest"
require_relative "../lib/cardigan"

module InteractiveSamples
  include Cardigan::HTML::DSL
  include Cardigan::Interactive

  #: () -> Cardigan::Element
  def counter
    count = use_state(0)
    current = count.value

    div(class: "counter") {
      h2("Count: #{current}")
      div(class: "actions") {
        button("-").on_click { count.update { |n| n - 1 } }
        button("+").on_click { count.update { |n| n + 1 } }
      }
    }.when(current.positive?) { |el| el.cx("counter-positive") }
  end

  #: (items: Array[String]) -> Cardigan::Element
  def filter_list(items:)
    query = use_state("")
    q = query.value
    visible = items.select { |item| item.downcase.include?(q.downcase) }

    div(class: "filter-list") {
      input(type: "search", value: q)
        .on_input { |e| query.value = e.value }
      ul {
        visible.each { |item| li(item, key: item) }
      }
    }
  end
end

class InteractiveTest < Minitest::Test
  include InteractiveSamples

  #: () -> void
  def test_counter_session_mount_and_click_patches
    session = Cardigan::Session.new(id: "counter-1") { counter }
    mounted = session.mount

    assert_equal "counter-1", mounted.effective_attrs["data-cardigan-island"]
    assert_includes mounted.to_html, 'data-cardigan-on-click="root/1/1:click"'

    patches = session.dispatch("root/1/1:click", Cardigan::Event.new(type: "click")).map(&:to_h)

    assert_snapshot(patches, serializer: :json)
  end

  #: () -> void
  def test_filter_list_input_event_and_keyed_diff
    session = Cardigan::Session.new(id: "filter-1") {
      filter_list(items: %w[Apple Apricot Banana Cherry])
    }
    session.mount

    narrow = session.dispatch("root/0:input", Cardigan::Event.new(type: "input", value: "ap")).map(&:to_h)

    assert_snapshot(narrow, serializer: :json)

    reset = session.dispatch("root/0:input", Cardigan::Event.new(type: "input", value: "")).map(&:to_h)

    assert_equal 3, reset.length
    assert_equal "set_attr", reset.first&.fetch(:op)
  end

  #: () -> void
  def test_typed_state_update_and_use_bool
    session = Cardigan::Session.new(id: "toggle-1") {
      open = use_bool(false)
      button(open.value ? "Open" : "Closed").on_click { open.update(&:!) }
    }
    mounted = session.mount

    assert_includes mounted.to_html, ">Closed</button>"

    patches = session.dispatch("root:click", Cardigan::Event.new(type: "click"))

    assert_equal 1, patches.length
    assert_includes session.tree&.to_html.to_s, ">Open</button>"
  end

  #: () -> void
  def test_stable_keyed_handler_ids_ignore_stale_clicks_after_removal
    items = %w[first second]
    deleted = [] #: Array[String]

    session = Cardigan::Session.new(id: "list-1") {
      ul {
        items.each do |name|
          li(key: name) {
            span(name)
            button("Delete").on_click do
              deleted << name
              items.delete(name)
            end
          }
        end
      }
    }
    session.mount

    # Delete "first"
    session.dispatch("root/k:first/1:click", Cardigan::Event.new(type: "click"))

    assert_equal ["first"], deleted
    assert_equal ["second"], items

    # Stale duplicate click for "first" must NOT delete "second"!
    stale_patches = session.dispatch("root/k:first/1:click", Cardigan::Event.new(type: "click"))

    assert_empty stale_patches
    assert_equal ["first"], deleted
    assert_equal ["second"], items
  end

  #: () -> void
  def test_session_dispatch_is_thread_safe
    session = Cardigan::Session.new(id: "concurrent-1") {
      count = use_state(0)
      button("N=#{count.value}").on_click { count.update { |n| n + 1 } }
    }
    session.mount

    threads = Array.new(8) do
      Thread.new do
        5.times { session.dispatch("root:click", Cardigan::Event.new(type: "click")) }
      end
    end
    threads.each(&:join)

    assert_includes session.tree&.to_html.to_s, "N=40"
  end
end
