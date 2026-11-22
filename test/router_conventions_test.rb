# typed: strict
# frozen_string_literal: true

require "stringio"
require "minitest/autorun"
require_relative "../lib/cardigan"

module ConventionsApp
end

class RouterConventionsTest < Minitest::Test
  FIXTURE_DIR = File.expand_path("fixtures/router_app", __dir__) #: String

  #: () -> Cardigan::Router
  def build_router
    Cardigan::Router.new(root: FIXTURE_DIR, namespace: ConventionsApp)
  end

  #: () -> void
  def test_route_groups_and_query_params_and_private_folders
    router = build_router

    # Private `_components` folder must not be registered as a route
    refute_includes router.routes.map(&:pattern), "/_components"

    # Route group `(marketing)/about` serves at `/about` with its group layout + search_params
    status, html = router.render_path("/about?ref=newsletter")

    assert_equal 200, status
    assert_includes html, '<div class="marketing-layout">'
    assert_includes html, "<h1>About Us</h1>"
    assert_includes html, "<p>ref=newsletter</p>"
  end

  #: () -> void
  def test_catch_all_and_optional_catch_all_segments
    router = build_router

    # `[...slug]` requires 1+ segments
    assert_nil router.match("/docs")
    status, html = router.render_path("/docs/guides/routing")

    assert_equal 200, status
    assert_includes html, "<h1>Docs: guides/routing</h1>"

    # `[[...path]]` matches 0 or more segments
    s1, h1 = router.render_path("/shop")
    s2, h2 = router.render_path("/shop/shoes/running")

    assert_equal 200, s1
    assert_includes h1, "<h1>Shop: root</h1>"
    assert_equal 200, s2
    assert_includes h2, "<h1>Shop: shoes/running</h1>"
  end

  #: () -> void
  def test_api_route_handlers_and_method_not_allowed
    router = build_router

    get_status, get_headers, get_body = router.call({
                                                      "REQUEST_METHOD" => "GET",
                                                      "PATH_INFO" => "/api/items",
                                                      "QUERY_STRING" => "q=ruby"
                                                    })

    assert_equal 200, get_status
    assert_equal "application/json", get_headers["content-type"]
    assert_equal '{"items":["a","b"],"filter":"ruby"}', get_body.first

    post_status, _post_headers, post_body = router.call({
                                                          "REQUEST_METHOD" => "POST",
                                                          "PATH_INFO" => "/api/items",
                                                          "rack.input" => StringIO.new('{"name":"new"}')
                                                        })

    assert_equal 201, post_status
    assert_equal '{"name":"new"}', post_body.first

    del_status, _del_headers, _del_body = router.call({
                                                        "REQUEST_METHOD" => "DELETE",
                                                        "PATH_INFO" => "/api/items"
                                                      })

    assert_equal 405, del_status
  end

  #: () -> void
  def test_loading_rb_auto_wraps_in_suspense_via_cardigan_app
    app = Cardigan::App.new(root: FIXTURE_DIR, namespace: ConventionsApp)
    status, _headers, body = app.call({ "REQUEST_METHOD" => "GET", "PATH_INFO" => "/slow" })

    assert_equal 200, status
    assert_includes body.first.to_s, "Loading slow page..."
    assert_includes body.first.to_s, "data-cardigan-stream"
  end

  #: () -> void
  def test_error_boundary_catches_page_exceptions
    router = build_router
    status, html = router.render_path("/broken")

    assert_equal 500, status
    assert_includes html, '<div class="error-boundary"><h1>Caught: boom</h1></div>'
  end

  #: () -> void
  def test_scoped_not_found_triggered_via_not_found_helper
    router = build_router
    ok_status, ok_html = router.render_path("/items/42")

    assert_equal 200, ok_status
    assert_includes ok_html, "<h1>Item 42</h1>"

    nf_status, nf_html = router.render_path("/items/missing")

    assert_equal 404, nf_status
    assert_includes nf_html, '<div class="item-not-found"><p>Item missing at /items/missing</p></div>'
  end
end
