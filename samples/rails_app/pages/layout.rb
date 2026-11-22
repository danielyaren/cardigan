# frozen_string_literal: true

module RailsSample
  module Pages
    module Layout
      include Cardigan::HTML::DSL

      STYLES = <<~CSS
        :root {
          --bg: #faf9f6; --surface: #ffffff; --text: #1c1917;
          --muted: #57534e; --border: #e7e5e4; --accent: #b45309; --accent-soft: #fef3c7;
        }
        * { box-sizing: border-box; }
        body { margin: 0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; background: var(--bg); color: var(--text); line-height: 1.6; }
        a { color: var(--accent); text-decoration: none; }
        a:hover { text-decoration: underline; }
        .container { max-width: 860px; margin: 0 auto; padding: 0 24px; }
        .root-header { background: var(--surface); border-bottom: 1px solid var(--border); padding: 16px 0; }
        .header-inner { display: flex; align-items: center; justify-content: space-between; }
        .brand { font-weight: 700; font-size: 1.15rem; color: var(--text); }
        .site-nav { display: flex; gap: 20px; }
        .site-nav a { color: var(--muted); font-weight: 500; }
        .site-nav a:hover { color: var(--accent); }
        .root-main { padding: 36px 0 64px; }
        .card { background: var(--surface); border: 1px solid var(--border); border-radius: 12px; padding: 20px 24px; }
        .card-active { border-color: var(--accent); box-shadow: 0 4px 14px rgba(180, 83, 9, 0.1); }
        .stack { display: flex; flex-direction: column; gap: 18px; }
        .row { display: flex; gap: 10px; align-items: center; }
        .posts-shell { display: grid; grid-template-columns: 200px 1fr; gap: 24px; align-items: start; }
        .posts-sidebar { background: var(--surface); border: 1px solid var(--border); border-radius: 12px; padding: 16px 18px; }
        .posts-sidebar h2 { margin: 0 0 10px; font-size: 0.9rem; text-transform: uppercase; letter-spacing: 0.05em; color: var(--muted); }
        .posts-sidebar ul { list-style: none; padding: 0; margin: 0; display: flex; flex-direction: column; gap: 8px; }
        .badge { display: inline-block; padding: 2px 10px; border-radius: 999px; font-size: 0.78rem; font-weight: 600; background: var(--accent-soft); color: var(--accent); }
        .muted { color: var(--muted); }
        button { padding: 8px 14px; border-radius: 8px; border: 1px solid var(--border); background: #fff; cursor: pointer; font-weight: 600; }
        button.primary { background: var(--accent); color: #fff; border-color: var(--accent); }
      CSS

      def Layout(&children)
        html(lang: "en") {
          head {
            meta(charset: "utf-8")
            meta(name: "viewport", content: "width=device-width, initial-scale=1")
            title("Cardigan on Rails")
            style(raw(STYLES))
          }
          body {
            header(class: "root-header") {
              div(class: "container header-inner") {
                a("Cardigan on Rails", href: "/").cx("brand")
                nav(class: "site-nav") {
                  a("Home", href: "/")
                  a("Posts", href: "/posts")
                  a("Rails API", href: "/api/health")
                  a("404 Demo", href: "/missing")
                }
              }
            }
            main(class: "root-main") {
              div(class: "container", &children)
            }
            script(raw(Cardigan::ClientJS::SOURCE))
          }
        }
      end
    end
  end
end
