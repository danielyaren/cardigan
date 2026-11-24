# typed: strict
# frozen_string_literal: true

require "json"
require "stringio"
require "minitest/autorun"
require_relative "../lib/cardigan"

module SampleCardStyles
  extend Cardigan::StyleSheet

  global(":root", "--surface": "#ffffff", "--accent": "#b45309")

  keyframes(
    "card-fade",
    from: { opacity: 0 },
    to: { opacity: 1 }
  )

  ROOT = rule(
    :card,
    background: "var(--surface)",
    border_radius: "12px",
    "&:hover" => { opacity: 0.95 },
    "h2" => { margin: 0 },
    "@media (max-width: 640px)" => { border_radius: "0" }
  ) #: Cardigan::StyleRule

  HIGHLIGHTED = rule(
    border_color: "var(--accent)",
    box_shadow: "0 4px 14px rgba(0, 0, 0, 0.08)"
  ) #: Cardigan::StyleRule

  UNUSED = rule(:unused, display: "none") #: Cardigan::StyleRule
end

class StyleSheetTest < Minitest::Test
  include Cardigan::HTML::DSL
  include Cardigan::Interactive

  #: () -> void
  def test_named_and_unnamed_rules_compile_css_with_nesting_and_media_queries
    assert_match(/\Acg-card-[0-9a-f]{6}\z/, SampleCardStyles::ROOT.class_name)
    assert_match(/\Acg-[0-9a-f]{6}\z/, SampleCardStyles::HIGHLIGHTED.class_name)

    css = SampleCardStyles::ROOT.css
    cls = SampleCardStyles::ROOT.class_name

    assert_includes css, ".#{cls} { background: var(--surface); border-radius: 12px; }"
    assert_includes css, ".#{cls}:hover { opacity: 0.95; }"
    assert_includes css, ".#{cls} h2 { margin: 0; }"
    assert_includes css, "@media (max-width: 640px) { .#{cls} { border-radius: 0; } }"
  end

  #: () -> void
  def test_module_and_global_to_css_include_globals_keyframes_and_rules
    module_css = SampleCardStyles.to_css

    assert_includes module_css, ":root { --surface: #ffffff; --accent: #b45309; }"
    assert_includes module_css, "@keyframes card-fade { from { opacity: 0; } to { opacity: 1; } }"
    assert_includes module_css, SampleCardStyles::ROOT.class_name
    assert_includes Cardigan::StyleSheet.to_css, SampleCardStyles::ROOT.class_name
  end

  #: () -> void
  def test_element_cx_and_class_attr_accept_style_rules
    el = article(class: SampleCardStyles::ROOT) {
      h2("Hello")
    }.cx(SampleCardStyles::HIGHLIGHTED, "extra")

    assert_equal [SampleCardStyles::ROOT.class_name, SampleCardStyles::HIGHLIGHTED.class_name, "extra"], el.classes
    assert_includes el.to_html, %(class="#{SampleCardStyles::ROOT} #{SampleCardStyles::HIGHLIGHTED} extra")
  end

  #: () -> void
  def test_element_style_modifier_formats_properties_custom_vars_and_diffs
    a = div("Progress").style(width: "40%", "--accent": "#b45309", color: nil).style(font_weight: 600)
    b = div("Progress").style(width: "80%", "--accent": "#b45309", font_weight: 600)

    assert_equal "width: 40%; --accent: #b45309; font-weight: 600", a.attrs["style"]
    assert_includes a.to_html, %(style="width: 40%; --accent: #b45309; font-weight: 600")

    patches = Cardigan.diff(a, b)

    assert_equal 1, patches.length
    assert_equal :set_attr, patches.first&.op
    assert_equal({ name: "style", value: "width: 80%; --accent: #b45309; font-weight: 600" }, patches.first&.payload)
  end

  #: () -> void
  def test_render_context_collects_and_deduplicates_only_used_rules
    element, css = Cardigan::RenderContext.collect_styles do
      html {
        head { title("Test") }
        body {
          div("A").cx(SampleCardStyles::ROOT)
          div("B").cx(SampleCardStyles::ROOT, SampleCardStyles::HIGHLIGHTED)
        }
      }
    end

    assert_equal [SampleCardStyles::ROOT.css, SampleCardStyles::HIGHLIGHTED.css].join("\n"), css
    refute_includes css, SampleCardStyles::UNUSED.class_name

    Cardigan::StyleSheet.inject_into_head(element, css)
    rendered = element.to_html

    assert_includes rendered, "<style data-cardigan-styles>"
    assert_includes rendered, SampleCardStyles::ROOT.class_name
  end

  #: () -> void
  def test_inject_into_head_skips_when_global_stylesheet_is_linked
    doc = html {
      head {
        link(rel: "stylesheet", href: "/_cardigan/styles.css")
      }
      body { div("Hi") }
    }

    Cardigan::StyleSheet.inject_into_head(doc, SampleCardStyles::ROOT.css)

    refute_includes doc.to_html, "<style data-cardigan-styles>"
  end

  #: () -> void
  def test_app_serves_compiled_styles_endpoint
    app_root = File.expand_path("../samples/app_router/app", __dir__)
    app = Cardigan::App.new(root: app_root, namespace: RouterSample)

    status, headers, body = app.call("REQUEST_METHOD" => "GET", "PATH_INFO" => "/_cardigan/styles.css")

    assert_equal 200, status
    assert_equal "text/css; charset=utf-8", headers["content-type"]
    assert_includes body.join, SampleCardStyles::ROOT.class_name
  end

  #: () -> void
  def test_island_event_response_includes_newly_used_style_rules_once
    app_root = File.expand_path("../samples/app_router/app", __dir__)
    app = Cardigan::App.new(root: app_root, namespace: RouterSample)

    app.mount_island(id: "styled-island") {
      active = use_bool(false)
      button(active.value ? "Active" : "Idle")
        .cx(SampleCardStyles::ROOT)
        .when(active.value) { |el| el.cx(SampleCardStyles::HIGHLIGHTED) }
        .on_click { active.update(&:!) }
    }

    payload = JSON.generate({ session_id: "styled-island", event_id: "root:click", type: "click" })

    # First click activates HIGHLIGHTED for the first time -> response includes its CSS.
    status1, _h1, body1 = app.call({
                                     "REQUEST_METHOD" => "POST",
                                     "PATH_INFO" => "/_cardigan/event",
                                     "rack.input" => StringIO.new(payload)
                                   })
    parsed1 = JSON.parse(body1.first.to_s)

    assert_equal 200, status1
    assert_includes parsed1["css"].to_s, SampleCardStyles::HIGHLIGHTED.class_name
    refute_includes parsed1["css"].to_s, SampleCardStyles::ROOT.class_name

    # Second click toggles off, third click toggles back on -> HIGHLIGHTED is already sent, no duplicate CSS.
    app.call({ "REQUEST_METHOD" => "POST", "PATH_INFO" => "/_cardigan/event", "rack.input" => StringIO.new(payload) })
    _s3, _h3, body3 = app.call({
                                 "REQUEST_METHOD" => "POST",
                                 "PATH_INFO" => "/_cardigan/event",
                                 "rack.input" => StringIO.new(payload)
                               })
    parsed3 = JSON.parse(body3.first.to_s)

    assert_nil parsed3["css"]
  end
end
