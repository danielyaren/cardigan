# typed: strict
# frozen_string_literal: true

require "json"
require "stringio"
require "minitest/autorun"
require_relative "../lib/cardigan"
require_relative "router_test"

class SecurityTest < Minitest::Test
  include Cardigan::HTML::DSL
  include Cardigan::Interactive

  #: () -> void
  def test_url_attributes_block_unsafe_schemes
    assert_equal '<a href="about:blank">x</a>', a("x", href: "javascript:alert(1)").to_html
    assert_equal '<a href="about:blank">x</a>', a("x", href: "  \t\nJaVaScRiPt:alert(1)").to_html
    assert_equal '<a href="about:blank">x</a>', a("x", href: "vbscript:msgbox(1)").to_html
    assert_equal '<a href="about:blank">x</a>', a("x", href: "data:text/html,<script>alert(1)</script>").to_html
    assert_equal '<img src="about:blank">', img(src: "data:image/svg+xml,<svg onload=alert(1)>").to_html
    assert_equal '<form action="about:blank"></form>', form(action: "javascript:void(0)").to_html
  end

  #: () -> void
  def test_url_attributes_allow_safe_urls
    assert_equal '<a href="https://example.com/a?b=1">ok</a>', a("ok", href: "https://example.com/a?b=1").to_html
    assert_equal '<a href="/posts/42">ok</a>', a("ok", href: "/posts/42").to_html
    assert_equal '<a href="#top">ok</a>', a("ok", href: "#top").to_html
    assert_equal '<a href="mailto:hi@example.com">ok</a>', a("ok", href: "mailto:hi@example.com").to_html
    assert_equal '<img src="data:image/png;base64,iVBORw0KGgo=">',
                 img(src: "data:image/png;base64,iVBORw0KGgo=").to_html
  end

  #: () -> void
  def test_page_request_sets_httponly_client_cookie_and_binds_sessions
    app = Cardigan::App.new(root: RouterTest::APP_DIR, namespace: RouterSample)

    status, headers, _body = app.call({ "REQUEST_METHOD" => "GET", "PATH_INFO" => "/" })

    assert_equal 200, status
    cookie_header = headers["set-cookie"].to_s

    assert_includes cookie_header, "_cardigan_client="
    assert_includes cookie_header, "HttpOnly"
    assert_includes cookie_header, "SameSite=Lax"

    client_id = cookie_header.split(";").first.to_s.delete_prefix("_cardigan_client=")

    # Mount a session bound to that client
    Cardigan::RenderContext.with_client(client_id) do
      app.mount_island(id: "bound-1") {
        count = use_state(0)
        button("N=#{count.value}").on_click { count.update { |n| n + 1 } }
      }
    end

    payload = JSON.generate({ session_id: "bound-1", event_id: "root:click", type: "click" })

    # 1. Missing cookie -> 403
    s1, = app.call({
                     "REQUEST_METHOD" => "POST",
                     "PATH_INFO" => "/_cardigan/event",
                     "HTTP_X_CARDIGAN_EVENT" => "1",
                     "rack.input" => StringIO.new(payload)
                   })

    assert_equal 403, s1

    # 2. Wrong client cookie -> 403
    s2, = app.call({
                     "REQUEST_METHOD" => "POST",
                     "PATH_INFO" => "/_cardigan/event",
                     "HTTP_COOKIE" => "_cardigan_client=someone_else",
                     "HTTP_X_CARDIGAN_EVENT" => "1",
                     "rack.input" => StringIO.new(payload)
                   })

    assert_equal 403, s2

    # 3. Matching cookie but missing X-Cardigan-Event CSRF header -> 403
    s3, = app.call({
                     "REQUEST_METHOD" => "POST",
                     "PATH_INFO" => "/_cardigan/event",
                     "HTTP_COOKIE" => "_cardigan_client=#{client_id}",
                     "rack.input" => StringIO.new(payload)
                   })

    assert_equal 403, s3

    # 4. Cross-origin Origin header -> 403
    s4, = app.call({
                     "REQUEST_METHOD" => "POST",
                     "PATH_INFO" => "/_cardigan/event",
                     "HTTP_HOST" => "example.com",
                     "HTTP_ORIGIN" => "https://evil.example",
                     "HTTP_COOKIE" => "_cardigan_client=#{client_id}",
                     "HTTP_X_CARDIGAN_EVENT" => "1",
                     "rack.input" => StringIO.new(payload)
                   })

    assert_equal 403, s4

    # 5. Matching cookie + X-Cardigan-Event + same-origin -> 200
    s5, _h5, b5 = app.call({
                             "REQUEST_METHOD" => "POST",
                             "PATH_INFO" => "/_cardigan/event",
                             "HTTP_HOST" => "example.com",
                             "HTTP_ORIGIN" => "https://example.com",
                             "HTTP_COOKIE" => "_cardigan_client=#{client_id}",
                             "HTTP_X_CARDIGAN_EVENT" => "1",
                             "rack.input" => StringIO.new(payload)
                           })

    assert_equal 200, s5
    assert_includes b5.first.to_s, "N=1"
  end

  #: () -> void
  def test_stream_endpoint_enforces_session_owner_cookie
    app = Cardigan::App.new(root: RouterTest::APP_DIR, namespace: RouterSample)

    Cardigan::RenderContext.with_client("alice-token") do
      app.mount_island(id: "stream-owned") { div("hi") }
    end

    forbidden_status, = app.call({
                                   "REQUEST_METHOD" => "GET",
                                   "PATH_INFO" => "/_cardigan/stream",
                                   "QUERY_STRING" => "session_id=stream-owned",
                                   "HTTP_COOKIE" => "_cardigan_client=bob-token"
                                 })

    assert_equal 403, forbidden_status

    ok_status, = app.call({
                            "REQUEST_METHOD" => "GET",
                            "PATH_INFO" => "/_cardigan/stream",
                            "QUERY_STRING" => "session_id=stream-owned",
                            "HTTP_COOKIE" => "_cardigan_client=alice-token"
                          })

    assert_equal 200, ok_status
  end
end
