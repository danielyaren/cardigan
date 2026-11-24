# typed: strict
# frozen_string_literal: true

require "json"
require "stringio"
require "minitest/autorun"
require_relative "../lib/cardigan"
require_relative "router_test"

module ScopedComponents
  include Cardigan::HTML::DSL
  include Cardigan::Interactive

  #: (label: String, key: String) -> Cardigan::Element
  def like_item(label:, key:)
    state_scope("like_item:#{key}") {
      likes = use_state(0)
      count = likes.value

      li(key: key) {
        span("#{label}: #{count}")
        button("+1").on_click { likes.update { |n| n + 1 } }
      }
    }
  end
end

class ScopedStateAndSuspenseTest < Minitest::Test
  include Cardigan::HTML::DSL
  include ScopedComponents

  #: () -> void
  def test_state_scope_preserves_state_when_list_reorders
    order = %w[a b]
    session = Cardigan::Session.new(id: "scoped-1") {
      ul {
        order.each { |k| like_item(label: k.upcase, key: k) }
      }
    }
    session.mount

    # Increment "a" twice using its stable key-scoped handler ID
    session.dispatch("root/k:a/1:click", Cardigan::Event.new(type: "click"))
    session.dispatch("root/k:a/1:click", Cardigan::Event.new(type: "click"))

    # Reverse list order to ["b", "a"] and refresh — "a" must keep count 2, "b" stays 0!
    order = %w[b a]
    session.refresh

    expected = '<ul data-cardigan-island="scoped-1">' \
               '<li><span>B: 0</span><button data-cardigan-on-click="root/k:b/1:click">+1</button></li>' \
               '<li><span>A: 2</span><button data-cardigan-on-click="root/k:a/1:click">+1</button></li>' \
               "</ul>"

    assert_equal expected, session.tree&.to_html
  end

  #: () -> void
  def test_suspense_renders_fallback_and_buffers_patches_until_subscriber_connects
    boundary = Cardigan::Suspense.new(
      id: "suspense-1",
      fallback: p("Loading...")
    ) {
      div(class: "loaded") { h2("Ready!") }
    }

    mounted = boundary.mount

    assert_includes mounted.to_html, "Loading..."
    assert_includes mounted.to_html, "data-cardigan-stream"
    refute_predicate boundary, :resolved?

    # Resolve BEFORE subscriber connects — patches should buffer and flush on subscribe!
    patches = boundary.resolve!

    assert_predicate boundary, :resolved?
    assert_equal 1, patches.length
    assert_equal :replace, patches.first&.op

    flushed = [] #: Array[Array[Hash[Symbol, untyped]]]
    boundary.session.subscribe { |p| flushed << p.map(&:to_h) }

    assert_equal 1, flushed.length
    assert_equal '<div class="loaded"><h2>Ready!</h2></div>', flushed.first&.first&.fetch(:html)
  end

  #: () -> void
  def test_cardigan_app_unified_rack_interface
    app = Cardigan::App.new(root: RouterTest::APP_DIR, namespace: RouterSample)

    status, _headers, body = app.call({ "REQUEST_METHOD" => "GET", "PATH_INFO" => "/posts/99" })

    assert_equal 200, status
    assert_includes body.first.to_s, "Post #99"

    # Mount an island and dispatch an event through Cardigan::App
    app.mount_island(id: "app-counter") {
      count = use_state(0)
      button("N=#{count.value}").on_click { count.update { |n| n + 1 } }
    }

    payload = JSON.generate({ session_id: "app-counter", event_id: "root:click", type: "click" })
    ev_status, _ev_headers, ev_body = app.call({
                                                 "REQUEST_METHOD" => "POST",
                                                 "PATH_INFO" => "/_cardigan/event",
                                                 "rack.input" => StringIO.new(payload)
                                               })

    assert_equal 200, ev_status
    assert_includes ev_body.first.to_s, "N=1"
  end

  #: () -> void
  def test_island_and_suspense_dsl_helpers_attach_elements_and_register_with_app
    app = Cardigan::App.new(root: RouterTest::APP_DIR, namespace: RouterSample)

    tree = Cardigan::RenderContext.with_app(app) do
      section {
        h1("Dashboard")
        island(id: "dsl-counter") {
          count = use_state(0)
          button("Count: #{count.value}").on_click { count.update { |n| n + 1 } }
        }
        suspense(fallback: p("Loading widget...")) {
          div("Widget ready")
        }
      }
    end

    assert_equal 3, tree.children.length
    assert_kind_of Cardigan::Element, tree.children[1]
    assert_kind_of Cardigan::Element, tree.children[2]
    assert_includes tree.to_html, 'data-cardigan-island="dsl-counter"'
    assert_includes tree.to_html, "Loading widget..."
    assert_includes tree.to_html, "data-cardigan-stream"
    assert app.sessions.key?("dsl-counter")

    payload = JSON.generate({ session_id: "dsl-counter", event_id: "root:click", type: "click" })
    status, _headers, body = app.call({
                                        "REQUEST_METHOD" => "POST",
                                        "PATH_INFO" => "/_cardigan/event",
                                        "rack.input" => StringIO.new(payload)
                                      })

    assert_equal 200, status
    assert_includes body.first.to_s, "Count: 1"
  end

  #: () -> void
  def test_app_evicts_sessions_by_lru_and_ttl
    app = Cardigan::App.new(root: RouterTest::APP_DIR, namespace: RouterSample, session_ttl: 60.0, max_sessions: 2)

    app.mount_island(id: "s1") { div("1") }
    app.mount_island(id: "s2") { div("2") }
    # Touch s1 via an event so s2 becomes the least-recently-used session.
    app.call({
               "REQUEST_METHOD" => "POST",
               "PATH_INFO" => "/_cardigan/event",
               "rack.input" => StringIO.new(JSON.generate({ session_id: "s1", event_id: "none", type: "click" }))
             })
    app.mount_island(id: "s3") { div("3") }

    assert_equal %w[s1 s3], app.sessions.keys

    # TTL eviction
    short_ttl_app = Cardigan::App.new(root: RouterTest::APP_DIR, namespace: RouterSample, session_ttl: 0.0)
    short_ttl_app.mount_island(id: "ephemeral") { div("bye") }
    sleep(0.01)
    short_ttl_app.mount_island(id: "fresh") { div("hi") }

    assert_equal ["fresh"], short_ttl_app.sessions.keys

    # Evicted/unknown session returns 410 Gone with expired: true
    gone_status, _gone_headers, gone_body = short_ttl_app.call({
                                                                 "REQUEST_METHOD" => "POST",
                                                                 "PATH_INFO" => "/_cardigan/event",
                                                                 "rack.input" => StringIO.new(
                                                                   JSON.generate({
                                                                                   session_id: "ephemeral",
                                                                                   event_id: "root:click",
                                                                                   type: "click"
                                                                                 })
                                                                 )
                                                               })

    assert_equal 410, gone_status
    assert_equal({ "expired" => true, "patches" => [] }, JSON.parse(gone_body.first.to_s))
    assert_includes Cardigan::ClientJS::SOURCE, "cardigan:expired"
  end
end
