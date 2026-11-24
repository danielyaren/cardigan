# Cardigan

**Cardigan** is an experimental, pure-Ruby web UI & templating framework inspired by **Next.js App Router**, **Phoenix LiveView**, and **Microsoft.UI.Reactor**—designed from day one for **Sorbet (`# typed: strict`)** using RBS inline type comments (`#:`).

## What We're Exploring

Instead of separate HTML template files (ERB, Haml, Slim) or a separate frontend JavaScript stack, Cardigan explores what happens when you combine:

1. **Pure-Ruby Functional Components + Type-Safe Block Slots**
2. **Element Trees + Fluent Modifiers**
3. **Sorbet-First Static Typing (`#:`)**
4. **Server-First with Interactive Islands**
5. **Next.js-Style Conventions**

## Samples

* [`samples/blog/`](./samples/blog) — A complete, styled 6-page static blog website built in `# typed: strict` Cardigan (home, posts index, 3 article pages, about) using functional components, `CardSlots`, and a shared `site_layout`. Build and preview it:
  ```sh
  bundle exec ruby samples/blog/build.rb
  open samples/blog/dist/index.html
  ```
* [`samples/live/server.rb`](./samples/live/server.rb) — A live interactive islands demo (Counter + real-time User Search + live JSON patch inspector) powered by `Cardigan::Session`, `Cardigan::Diff`, and `Cardigan::ClientJS`:
  ```sh
  bundle exec ruby samples/live/server.rb
  open http://127.0.0.1:4567
  ```
* [`samples/app_router/`](./samples/app_router) — A Next.js-style file-based routing sample (`layout.rb`, `page.rb`, `posts/layout.rb`, `posts/[id]/page.rb`, `not_found.rb`) powered by `Cardigan::Router` (Rack-compatible):
  ```sh
  bundle exec ruby samples/app_router/server.rb
  open http://127.0.0.1:4568
  ```
* [`samples/rails_app/`](./samples/rails_app) — A real **Rails 8.1 + Puma** app mounting `Cardigan::Router` (with file-based routing + nested layouts), a live **Interactive Island** over `POST /_cardigan/event`, and a standard Rails JSON endpoint (`/api/health`) side-by-side:
  ```sh
  cd samples/rails_app
  bundle install
  bundle exec puma -p 3000
  # open http://127.0.0.1:3000
  ```
* [`samples/twitter/`](./samples/twitter) — **Chirp**, a Twitter clone built with **Rails 8 + ActiveRecord + SQLite3** and a Cardigan UI (`Cardigan::StyleSheet` typed CSS, file-based routes for timeline, `/explore`, `/posts/[id]` threads, `/users/[handle]` profiles, and live compose/like/reply/delete islands backed by SQLite):
  ```sh
  cd samples/twitter
  bundle install
  bundle exec puma -p 3001
  # open http://127.0.0.1:3001
  ```

## Testing & Tooling

* **Run all guardrails:** `bundle exec rake` (or `bundle exec rake check`) — runs RuboCop, Sorbet, and Minitest + Insta snapshots.
* **Linter & Formatter:** [RuboCop](https://rubocop.org) (`rubocop-sorbet`, `rubocop-minitest`) — `bundle exec rake lint` / `bundle exec rake format`.
* **Static Type Checking:** [Sorbet](https://sorbet.org) with `--parser=prism` & `--enable-experimental-rbs-comments` — `bundle exec rake typecheck`.
* **Snapshot Testing:** [insta-ruby](https://github.com/marcoroth/insta-ruby) paired with `Element#to_pretty_html` — `bundle exec rake test` / `bundle exec insta review`.
