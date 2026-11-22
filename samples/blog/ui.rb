# typed: strict
# frozen_string_literal: true

module BlogSample
  module UI
    STYLES = <<~CSS
      :root {
        --bg: #faf9f6;
        --surface: #ffffff;
        --text: #1c1917;
        --muted: #57534e;
        --border: #e7e5e4;
        --accent: #b45309;
        --accent-soft: #fef3c7;
      }
      * { box-sizing: border-box; }
      body {
        margin: 0;
        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
        background: var(--bg);
        color: var(--text);
        line-height: 1.6;
      }
      a { color: var(--accent); text-decoration: none; }
      a:hover { text-decoration: underline; }
      .container { max-width: 820px; margin: 0 auto; padding: 0 24px; }
      .site-header {
        background: var(--surface);
        border-bottom: 1px solid var(--border);
        padding: 16px 0;
      }
      .header-inner { display: flex; align-items: center; justify-content: space-between; }
      .brand { font-weight: 700; font-size: 1.15rem; color: var(--text); }
      .site-nav { display: flex; gap: 20px; }
      .nav-link { color: var(--muted); font-weight: 500; }
      .nav-link-active { color: var(--accent); font-weight: 600; }
      .site-main { padding: 40px 0 64px; }
      .site-footer {
        border-top: 1px solid var(--border);
        padding: 24px 0;
        color: var(--muted);
        font-size: 0.9rem;
      }
      .hero { margin-bottom: 40px; }
      .hero h1 { font-size: 2.25rem; margin: 0 0 12px; line-height: 1.2; }
      .hero p { color: var(--muted); font-size: 1.1rem; margin: 0 0 20px; }
      .grid { display: grid; gap: 20px; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); }
      .stack { display: flex; flex-direction: column; gap: 20px; }
      .card {
        background: var(--surface);
        border: 1px solid var(--border);
        border-radius: 12px;
        overflow: hidden;
      }
      .card-highlighted { border-color: var(--accent); box-shadow: 0 4px 14px rgba(180, 83, 9, 0.08); }
      .card-header { padding: 18px 20px 0; }
      .card-header h2, .card-header h3 { margin: 0; font-size: 1.2rem; }
      .card-body { padding: 12px 20px 18px; }
      .card-body p { margin: 0 0 10px; color: var(--muted); }
      .card-footer {
        padding: 12px 20px;
        border-top: 1px solid var(--border);
        display: flex;
        align-items: center;
        justify-content: space-between;
        font-size: 0.875rem;
        color: var(--muted);
      }
      .badges { display: flex; gap: 8px; flex-wrap: wrap; }
      .badge {
        display: inline-block;
        padding: 2px 10px;
        border-radius: 999px;
        font-size: 0.78rem;
        font-weight: 600;
        background: #f5f5f4;
        color: var(--muted);
      }
      .badge-accent { background: var(--accent-soft); color: var(--accent); }
      .btn {
        display: inline-block;
        padding: 8px 16px;
        border-radius: 8px;
        font-weight: 600;
        background: var(--accent);
        color: #ffffff;
      }
      .btn:hover { text-decoration: none; opacity: 0.92; }
      pre {
        background: #1c1917;
        color: #f5f5f4;
        padding: 16px 20px;
        border-radius: 10px;
        overflow-x: auto;
      }
      code { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 0.9rem; }
      .article-meta { color: var(--muted); font-size: 0.9rem; margin-bottom: 24px; }
    CSS

    module Primitives
      include Cardigan::HTML::DSL

      #: (String, ?tone: Symbol) -> Cardigan::Element
      def Badge(label, tone: :neutral)
        span(label).cx("badge", ("badge-#{tone}" unless tone == :neutral))
      end

      #: (String, href: String) -> Cardigan::Element
      def LinkButton(label, href:)
        a(label, href: href).cx("btn")
      end
    end

    module Cards
      include Cardigan::HTML::DSL

      class CardSlots
        include Cardigan::HTML::DSL

        #: (String, ?href: String?) -> Cardigan::Element
        def header(title, href: nil)
          div(class: "card-header") {
            h2 { href ? a(title, href: href) : text(title) }
          }
        end

        #: () { () -> void } -> Cardigan::Element
        def body(&children)
          div(class: "card-body", &children)
        end

        #: () { () -> void } -> Cardigan::Element
        def footer(&children)
          div(class: "card-footer", &children)
        end
      end

      #: (?highlighted: bool, ?key: Cardigan::Key) { (CardSlots) -> void } -> Cardigan::Element
      def Card(highlighted: false, key: nil, &block)
        slots = CardSlots.new
        div(key: key) { block.call(slots) }
          .cx("card")
          .when(highlighted) { |el| el.cx("card-highlighted") }
      end
    end

    module Layout
      include Cardigan::HTML::DSL

      NAV_ITEMS = [
        ["Home", "index.html"],
        ["Posts", "posts.html"],
        ["About", "about.html"]
      ].freeze #: Array[[String, String]]

      #: (title: String, current_page: String) { () -> void } -> Cardigan::Element
      def SiteLayout(title:, current_page:, &content)
        html(lang: "en") {
          head {
            meta(charset: "utf-8")
            meta(name: "viewport", content: "width=device-width, initial-scale=1")
            title("#{title} — Cardigan")
            tag(:style, raw(STYLES))
          }
          body {
            header(class: "site-header") {
              div(class: "container header-inner") {
                a("Cardigan", href: "index.html").cx("brand")
                nav(class: "site-nav") {
                  NAV_ITEMS.each do |label_text, href|
                    a(label_text, href: href)
                      .cx("nav-link")
                      .when(current_page == href) { |el| el.cx("nav-link-active").aria(current: "page") }
                  end
                }
              }
            }
            main(class: "site-main") {
              div(class: "container", &content)
            }
            footer(class: "site-footer") {
              div(class: "container") {
                small("Built with Cardigan — pure Ruby, Sorbet strict, zero templates.")
              }
            }
          }
        }
      end
    end

    include Primitives
    include Cards
    include Layout
  end
end
