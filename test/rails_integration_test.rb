# typed: strict
# frozen_string_literal: true

require "tmpdir"
require "minitest/autorun"
require_relative "../lib/cardigan/rails"
require_relative "router_test"
require_relative "style_sheet_test"

module ReloadableApp
end

class FakeController
  include Cardigan::HTML::DSL
  include Cardigan::Rails::ControllerHelper

  #: Hash[Symbol, untyped]?
  attr_reader :rendered

  #: () -> void
  def initialize
    @rendered = nil #: Hash[Symbol, untyped]?
  end

  #: (body: String, content_type: String, status: (Integer | Symbol)) -> Hash[Symbol, untyped]
  def render(body:, content_type:, status:)
    @rendered = { body: body, content_type: content_type, status: status }
  end
end

class RailsIntegrationTest < Minitest::Test
  include Cardigan::HTML::DSL

  #: () -> void
  def test_suspense_resolve_async_wraps_loader_in_executor
    wrapped = false #: bool
    executor = lambda do |work|
      wrapped = true
      work.call
    end

    boundary = Cardigan::Suspense.new(
      id: "exec-1",
      fallback: p("Loading..."),
      executor: executor
    ) {
      div("Done")
    }
    boundary.mount
    boundary.resolve_async!.join

    assert wrapped
    assert_predicate boundary, :resolved?
    assert_includes boundary.session.tree&.to_html.to_s, "Done"
  end

  #: () -> void
  def test_reloadable_router_reloads_modified_page_files
    Dir.mktmpdir do |dir|
      page_file = File.join(dir, "page.rb")
      File.write(page_file, <<~RUBY)
        module ReloadableApp
          module Page
            include Cardigan::HTML::DSL
            def page
              h1("Version 1")
            end
          end
        end
      RUBY

      router = Cardigan::Router.new(root: dir, namespace: ReloadableApp, reloadable: true)
      _s1, html1 = router.render_path("/")

      assert_includes html1, "<h1>Version 1</h1>"

      # Update file with a newer mtime so reload! picks it up.
      future = Time.now + 2
      File.write(page_file, <<~RUBY)
        module ReloadableApp
          module Page
            include Cardigan::HTML::DSL
            def page
              h1("Version 2")
            end
          end
        end
      RUBY
      File.utime(future, future, page_file)

      _s2, html2 = router.render_path("/")

      assert_includes html2, "<h1>Version 2</h1>"
    end
  end

  #: () -> void
  def test_controller_helper_renders_element_with_injected_styles_and_islands
    app = Cardigan::Rails.app(root: RouterTest::APP_DIR, namespace: RouterSample)
    controller = FakeController.new

    controller.render_cardigan(status: :created, app: app) do
      html {
        head { title("From Controller") }
        body {
          div("Styled").cx(SampleCardStyles::ROOT)
          island(id: "ctrl-island") { button("Hi") }
        }
      }
    end

    rendered = controller.rendered

    assert rendered
    assert_equal :created, rendered&.fetch(:status)
    assert_equal "text/html; charset=utf-8", rendered&.fetch(:content_type)
    body = rendered&.fetch(:body).to_s

    assert body.start_with?("<!DOCTYPE html>")
    assert_includes body, "<style data-cardigan-styles>"
    assert_includes body, SampleCardStyles::ROOT.class_name
    assert_includes body, 'data-cardigan-island="ctrl-island"'
    assert app.sessions.key?("ctrl-island")
  end
end
