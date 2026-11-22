# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require "insta/minitest"
require_relative "../lib/cardigan"

module RouterSample
end

class RouterTest < Minitest::Test
  APP_DIR = File.expand_path("../samples/app_router/app", __dir__) #: String

  #: () -> Cardigan::Router
  def build_router
    Cardigan::Router.new(root: APP_DIR, namespace: RouterSample)
  end

  #: () -> void
  def test_discovers_routes_with_static_before_dynamic
    router = build_router

    assert_equal ["/", "/posts", "/posts/[id]"], router.routes.map(&:pattern)
  end

  #: () -> void
  def test_renders_root_page_with_root_layout
    router = build_router
    status, html = router.render_path("/")

    assert_equal 200, status
    assert_snapshot(html)
  end

  #: () -> void
  def test_renders_dynamic_route_with_nested_layouts
    router = build_router
    status, html = router.render_path("/posts/42")

    assert_equal 200, status
    assert_snapshot(html)
  end

  #: () -> void
  def test_renders_custom_not_found_and_rack_interface
    router = build_router
    status, headers, body = router.call({ "PATH_INFO" => "/does/not/exist" })

    assert_equal 404, status
    assert_equal "text/html; charset=utf-8", headers["content-type"]
    assert_includes body.first.to_s, "404 — Page Not Found"
    assert_includes body.first.to_s, "/does/not/exist"
  end
end
