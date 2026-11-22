# Cardigan

**Cardigan** is an experimental, pure-Ruby web UI & templating framework inspired by **Next.js App Router**, **Phoenix LiveView**, and **Microsoft.UI.Reactor**—designed from day one for **Sorbet (`# typed: strict`)** using RBS inline type comments (`#:`).

> *Cozy, composable Ruby UI—layered components, warm syntax, pairs nicely with Ruby & Sorbet.*

## What We're Exploring

Instead of separate HTML template files (ERB, Haml, Slim) or a separate frontend JavaScript stack, Cardigan explores what happens when you combine:

1. **Pure-Ruby Functional Components + Type-Safe Block Slots** — Components are plain Ruby methods (`def Card(...)`) grouped into clean barrel modules (`include UI`), with keyword arguments as props, blocks as `children`, and typed slot objects (`CardSlots`, `ModalSlots`) so sub-elements like `modal.body` are statically scoped to their parent—zero build step, zero `extend self` magic.
2. **Element Trees + Fluent Modifiers** — Unlike string-pushing DSLs, tag helpers return first-class `Cardigan::Element` nodes. This enables SwiftUI/Reactor-style fluent modifiers (`.cx(...)`, `.when(...)`, `.on_click { ... }`), JSX-style element props (`footer: button("Save")`), and virtual DOM diffing.
3. **Sorbet-First Static Typing (`#:`)** — No `instance_eval`, no `method_missing`, and no dynamic constant-to-method magic. Every tag, modifier, prop, and component call is statically type-checked by Sorbet using compact RBS inline comments (`#:`).
4. **Server-First with Interactive Islands** — Pages and components render on the server by default with direct database access. Modules opt into reactivity with `include Cardigan::Interactive` (Ruby's equivalent of `"use client"`), unlocking typed `use_state` hooks and server-driven DOM patches.
5. **Next.js-Style Conventions** — File-based routing (`app/posts/[id]/page.rb`), nested layouts (`layout.rb`), streaming `Suspense` boundaries (powered by Ruby Fibers), and Server Actions.

## Samples

* [`samples/blog/`](./samples/blog) — A complete, styled 6-page static blog website built in `# typed: strict` Cardigan (home, posts index, 3 article pages, about) using functional components, `CardSlots`, and a shared `SiteLayout`. Build and preview it:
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

## Mockups

The [`mockups/`](./mockups) directory contains syntax explorations of increasing complexity to stress-test the DSL before implementation:

| File | What It Explores |
| :--- | :--- |
| [`mockups/01_card.rb`](./mockups/01_card.rb) | Functional `Card` & `Modal` components with type-safe block slots (`CardSlots`, `ModalSlots`) and fluent modifiers |
| [`mockups/02_post_feed.rb`](./mockups/02_post_feed.rb) | Typed lists (`Array[Post]`), `key:` for diffing, empty states, and composing smaller components (`Card`, `Badge`) |
| [`mockups/03_searchable_users.rb`](./mockups/03_searchable_users.rb) | `Cardigan::Interactive` islands, typed `State[T]` via `use_state`, controlled inputs, and event handlers |
| [`mockups/04_new_post_form.rb`](./mockups/04_new_post_form.rb) | Forms, validation errors, pending states, `.when(...)` conditional modifiers, and Server Actions |
| [`mockups/05_dashboard_page.rb`](./mockups/05_dashboard_page.rb) | Sorbet generics (`DataTable[T]`), streaming `Suspense`, and a full App Router page composing server + interactive components |

## Planned Architecture

1. **Core Element Tree & DSL (`Cardigan::HTML`)** — `Element` node model, block capture with reparenting, HTML escaping, pretty-printed HTML (`to_pretty_html`), and fluent modifiers returning `self`.
2. **Tree Diff / Reconciliation Engine** — Comparing old and new `Element` trees into minimal DOM patch operations.
3. **File-System Router & Layout Composer** — Mapping `app/**/page.rb` and `layout.rb` over Rails / Rack (with Fiber-based streaming SSR).
4. **Interactive Island Runtime** — A tiny generic JS client + server transport (ActionCable / WebSocket / SSE or stateless HTTP islands) that forwards events and applies DOM patches.

## Testing & Tooling

* **Run all guardrails:** `bundle exec rake` (or `bundle exec rake check`) — runs RuboCop, Sorbet, and Minitest + Insta snapshots.
* **Linter & Formatter:** [RuboCop](https://rubocop.org) (`rubocop-sorbet`, `rubocop-minitest`) — `bundle exec rake lint` / `bundle exec rake format`.
* **Static Type Checking:** [Sorbet](https://sorbet.org) with `--parser=prism` & `--enable-experimental-rbs-comments` — `bundle exec rake typecheck`.
* **Snapshot Testing:** [insta-ruby](https://github.com/marcoroth/insta-ruby) paired with `Element#to_pretty_html` — `bundle exec rake test` / `bundle exec insta review`.
