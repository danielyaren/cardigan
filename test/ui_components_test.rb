# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require "insta/minitest"
require_relative "../lib/cardigan"
require_relative "cardigan_test"

module SampleUI
  include Cardigan::HTML::DSL
  include TestUI

  class Post
    #: Integer
    attr_reader :id

    #: String
    attr_reader :title

    #: String
    attr_reader :excerpt

    #: String
    attr_reader :author

    #: bool
    attr_reader :featured

    #: (id: Integer, title: String, excerpt: String, author: String, ?featured: bool) -> void
    def initialize(id:, title:, excerpt:, author:, featured: false)
      @id = id #: Integer
      @title = title #: String
      @excerpt = excerpt #: String
      @author = author #: String
      @featured = featured #: bool
    end
  end

  class UserRow
    #: Integer
    attr_reader :id

    #: String
    attr_reader :name

    #: String
    attr_reader :email

    #: String
    attr_reader :role

    #: bool
    attr_reader :active

    #: (id: Integer, name: String, email: String, role: String, ?active: bool) -> void
    def initialize(id:, name:, email:, role:, active: true)
      @id = id #: Integer
      @name = name #: String
      @email = email #: String
      @role = role #: String
      @active = active #: bool
    end
  end

  #: (label: String, ?tone: Symbol) -> Cardigan::Element
  def badge(label:, tone: :neutral)
    span(label).cx("badge", "badge-#{tone}")
  end

  #: (posts: Array[SampleUI::Post]) -> Cardigan::Element
  def post_feed(posts:)
    if posts.empty?
      return div(class: "empty-state") {
        p("No posts yet.")
        a("Write the first post", href: "/posts/new").cx("btn-primary")
      }
    end

    section(class: "post-feed") {
      posts.each do |post|
        card(
          key: post.id,
          title: post.title,
          highlighted: post.featured,
          footer: div(class: "post-meta") {
            span("By #{post.author}")
            badge(label: "Featured", tone: :gold) if post.featured
          }
        ) {
          p(post.excerpt)
          a("Read more", href: "/posts/#{post.id}").cx("read-more")
        }
      end
    }
  end

  #: (label: String, ?error: String?) { () -> void } -> Cardigan::Element
  def field(label:, error: nil, &input_block)
    div {
      label(label)
      input_block.call
      span(error).cx("error-msg") if error
    }
      .cx("field")
      .when(error) { |el| el.cx("field-error") }
  end

  #: (title: String, current_path: String) { () -> void } -> Cardigan::Element
  def app_shell(title:, current_path:, &content)
    nav_items = [
      ["Home", "/"],
      ["Posts", "/posts"],
      ["Users", "/users"]
    ]

    html(lang: "en") {
      head {
        meta(charset: "utf-8")
        title(title)
        link(rel: "stylesheet", href: "/assets/app.css")
      }
      body {
        header(class: "site-header") {
          nav(class: "site-nav") {
            nav_items.each do |label_text, path|
              a(label_text, href: path)
                .cx("nav-link")
                .when(current_path == path) { |el| el.cx("nav-link-active").aria(current: "page") }
            end
          }
        }
        main(&content).cx("site-main")
        footer(class: "site-footer") {
          small("Built with Cardigan")
        }
      }
    }
  end

  class ModalSlots
    include Cardigan::HTML::DSL

    #: (String) -> Cardigan::Element
    def header(title)
      div(class: "modal-header") { h2(title) }
    end

    #: () { () -> void } -> Cardigan::Element
    def body(&children)
      div(class: "modal-body", &children)
    end

    #: () { () -> void } -> Cardigan::Element
    def footer(&children)
      div(class: "modal-footer", &children)
    end
  end

  #: (?open: bool, ?size: Symbol) { (SampleUI::ModalSlots) -> void } -> Cardigan::Element
  def modal(open: false, size: :md, &block)
    slots = ModalSlots.new
    div(role: "dialog") { block.call(slots) }
      .cx("modal", "modal-#{size}")
      .when(open) { |el| el.cx("modal-open") }
      .aria(modal: true)
  end

  #: (users: Array[SampleUI::UserRow]) -> Cardigan::Element
  def user_table(users:)
    table(class: "data-table") {
      thead {
        tr {
          th("Name")
          th("Email")
          th("Role")
          th("Status")
          th("Actions")
        }
      }
      tbody {
        users.each do |user|
          tr(key: user.id) {
            td { strong(user.name) }
            td(user.email)
            td { badge(label: user.role, tone: user.role == "Admin" ? :blue : :neutral) }
            td { badge(label: user.active ? "Active" : "Invited", tone: user.active ? :green : :amber) }
            td {
              a("Edit", href: "/users/#{user.id}/edit").cx("btn-sm")
            }
          }
        end
      }
    }
  end
end

class UIComponentsTest < Minitest::Test
  include Cardigan::HTML::DSL
  include SampleUI

  #: () -> void
  def test_post_feed_populated
    posts = [
      SampleUI::Post.new(
        id: 1,
        title: "Introducing Cardigan",
        excerpt: "A cozy, Sorbet-strict pure-Ruby UI DSL.",
        author: "Daniel",
        featured: true
      ),
      SampleUI::Post.new(
        id: 2,
        title: "Snapshot Testing with Insta",
        excerpt: "Reviewable HTML diffs in your terminal.",
        author: "Alice",
        featured: false
      )
    ]

    assert_snapshot(post_feed(posts: posts).to_pretty_html)
  end

  #: () -> void
  def test_post_feed_empty
    assert_snapshot(post_feed(posts: []).to_pretty_html)
  end

  #: () -> void
  def test_app_shell_full_document
    doc = app_shell(title: "Posts — Cardigan", current_path: "/posts") {
      h1("Recent Posts")
      p("Welcome to the blog.")
    }

    assert_snapshot(doc.to_pretty_html)
  end

  #: () -> void
  def test_user_data_table
    users = [
      SampleUI::UserRow.new(id: 10, name: "Ada Lovelace", email: "ada@example.com", role: "Admin", active: true),
      SampleUI::UserRow.new(id: 11, name: "Yukihiro Matsumoto", email: "matz@example.com", role: "Editor",
                            active: false)
    ]

    assert_snapshot(user_table(users: users).to_pretty_html)
  end

  #: () -> void
  def test_form_with_validation_errors
    pending = true
    el = form(class: "post-form") {
      field(label: "Title", error: "can't be blank") {
        input(type: "text", name: "title", value: "")
          .aria(invalid: true)
      }

      field(label: "Category") {
        select(name: "category") {
          option("Ruby", value: "ruby", selected: true)
          option("Sorbet", value: "sorbet")
        }
      }

      field(label: "Body", error: "is too short (minimum 20 characters)") {
        textarea("Hi", name: "body", rows: 4)
      }

      button("Publishing...", type: "submit")
        .cx("btn-primary")
        .when(pending) { |btn| btn.disabled(true).cx("opacity-50") }
    }

    assert_snapshot(el.to_pretty_html)
  end

  #: () -> void
  def test_modal_and_code_snippet
    dismissible = false
    el = modal(open: true, size: :md) { |modal|
      modal.header("Install Cardigan")
      modal.body {
        p {
          text "Add "
          code('gem "cardigan"')
          text " to your "
          em("Gemfile")
          text " and run:"
        }
        pre {
          code("bundle install && bundle exec srb tc")
        }
        blockquote("Cozy, composable Ruby UI.")
      }
      modal.footer {
        button("Close").unless(dismissible) { |btn| btn.disabled(true) }
      }
    }
      .aria(labelledby: "install-title")
      .data(controller: "modal")

    assert_snapshot(el.to_pretty_html)
  end
end
