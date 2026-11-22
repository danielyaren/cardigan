# typed: strict
# frozen_string_literal: true

module BlogSample
  class Author
    #: String
    attr_reader :name

    #: String
    attr_reader :role

    #: String
    attr_reader :bio

    #: (name: String, role: String, bio: String) -> void
    def initialize(name:, role:, bio:)
      @name = name #: String
      @role = role #: String
      @bio = bio #: String
    end
  end

  class Post
    #: String
    attr_reader :slug

    #: String
    attr_reader :title

    #: String
    attr_reader :summary

    #: String
    attr_reader :published_on

    #: Author
    attr_reader :author

    #: Array[String]
    attr_reader :tags

    #: Array[String]
    attr_reader :paragraphs

    #: String?
    attr_reader :code_example

    #: bool
    attr_reader :featured

    #: (slug: String, title: String, summary: String, published_on: String, author: Author, tags: Array[String], paragraphs: Array[String], ?code_example: String?, ?featured: bool) -> void
    def initialize(
      slug:,
      title:,
      summary:,
      published_on:,
      author:,
      tags:,
      paragraphs:,
      code_example: nil,
      featured: false
    )
      @slug = slug #: String
      @title = title #: String
      @summary = summary #: String
      @published_on = published_on #: String
      @author = author #: Author
      @tags = tags #: Array[String]
      @paragraphs = paragraphs #: Array[String]
      @code_example = code_example #: String?
      @featured = featured #: bool
    end

    #: () -> String
    def href
      "#{@slug}.html"
    end
  end

  module Data
    AUTHOR_DANIEL = Author.new(
      name: "Daniel",
      role: "Creator of Cardigan",
      bio: "Exploring pure-Ruby declarative UI, Sorbet strict typing, and server-first web architecture."
    ) #: Author

    AUTHOR_ALICE = Author.new(
      name: "Alice",
      role: "Staff Ruby Engineer",
      bio: "Loves clean type systems, snapshot testing, and fast feedback loops."
    ) #: Author

    POSTS = [
      Post.new(
        slug: "introducing-cardigan",
        title: "Introducing Cardigan",
        summary: "A cozy, Sorbet-strict pure-Ruby UI DSL inspired by Next.js, Phoenix LiveView, and Reactor.",
        published_on: "2026-11-22",
        author: AUTHOR_DANIEL,
        tags: %w[ruby sorbet dsl],
        featured: true,
        paragraphs: [
          "Cardigan lets you write composable HTML components in plain Ruby methods with zero template files.",
          "Every tag returns a first-class Element node, unlocking fluent modifiers, reparented element props, and " \
          "virtual DOM diffing."
        ],
        code_example: <<~RUBY.chomp
          Card(highlighted: true) { |card|
            card.header("Hello, Cardigan")
            card.body { p("Pure Ruby, strictly typed.") }
          }
        RUBY
      ),
      Post.new(
        slug: "type-safe-slots",
        title: "Compile-Time Slot Safety with Sorbet",
        summary: "How yielded slot objects give you stricter component boundaries than JSX.",
        published_on: "2026-11-20",
        author: AUTHOR_ALICE,
        tags: %w[sorbet rbs architecture],
        paragraphs: [
          "In React, nothing stops you from rendering <Modal.Body> outside of a <Modal>. With Ruby blocks and " \
          "Sorbet RBS inline comments, slots only exist on the yielded slot builder.",
          "Your editor autocompletes only valid slots, and `srb tc` catches misplaced slots before your code ever runs."
        ]
      ),
      Post.new(
        slug: "snapshot-testing-with-insta",
        title: "Snapshot Testing UI with insta-ruby",
        summary: "Pairing Element#to_pretty_html with interactive difftastic diffs.",
        published_on: "2026-11-18",
        author: AUTHOR_ALICE,
        tags: %w[testing snapshots],
        paragraphs: [
          "Because Cardigan builds an in-memory Element tree, serializing cleanly indented HTML for snapshots is " \
          "trivial—making pull request diffs easy to read.",
          "With insta-ruby, updating snapshots across an entire design system takes one interactive review session."
        ]
      )
    ].freeze #: Array[Post]
  end
end
