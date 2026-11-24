# typed: strict
# frozen_string_literal: true

module Cardigan
  module HTML
    module DSL
      # Core element builder used by all HTML tag helpers.
      #
      #: (Symbol, ?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tag(name, content = nil, key: nil, **attrs, &block)
        el = Cardigan::Element.new(name, key: key, attrs: attrs)

        parent = Cardigan::RenderContext.current_parent
        parent&.append_child(el)

        el.append_child(content) unless content.nil?

        if block
          result = Cardigan::RenderContext.with_parent(el, &block)
          if el.children.empty? && (result.is_a?(String) || result.is_a?(Integer) || result.is_a?(Float))
            el.append_child(result)
          end
        end

        el
      end

      #: ((String | Integer | Float)) -> Cardigan::Text
      def text(content)
        node = Cardigan::Text.new(content.to_s)
        parent = Cardigan::RenderContext.current_parent
        parent&.append_child(node)
        node
      end

      #: (String) -> Cardigan::Raw
      def raw(html)
        node = Cardigan::Raw.new(html)
        parent = Cardigan::RenderContext.current_parent
        parent&.append_child(node)
        node
      end

      #: (?String?) -> bot
      def not_found!(message = nil)
        Kernel.raise Cardigan::NotFoundError, message || "Not Found"
      end

      # Mounts an interactive island as a first-class Element node.
      # Automatically registers the session with the active `Cardigan::App` when
      # rendered inside a request.
      #
      #: (?id: String?) { () -> Cardigan::Element } -> Cardigan::Element
      def island(id: nil, &renderer)
        app = Cardigan::RenderContext.current_app
        el = if app
               app.mount_island(id: id, &renderer)
             else
               Cardigan::Session.new(id: id, &renderer).mount
             end
        parent = Cardigan::RenderContext.current_parent
        parent&.append_child(el)
        el
      end

      # Mounts a streaming Suspense boundary as a first-class Element node.
      # Automatically registers and resolves asynchronously when rendered inside
      # a `Cardigan::App` request.
      #
      #: (fallback: Cardigan::Element, ?delay: Float) { () -> Cardigan::Element } -> Cardigan::Element
      def suspense(fallback:, delay: 0.0, &loader)
        app = Cardigan::RenderContext.current_app
        el = if app
               app.mount_suspense(fallback: fallback, delay: delay, &loader)
             else
               Cardigan::Suspense.new(fallback: fallback, &loader).mount
             end
        parent = Cardigan::RenderContext.current_parent
        parent&.append_child(el)
        el
      end

      # --- Document & Layout Tags ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def html(content = nil, key: nil, **attrs, &block)
        tag(:html, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def head(content = nil, key: nil, **attrs, &block)
        tag(:head, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def body(content = nil, key: nil, **attrs, &block)
        tag(:body, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def title(content = nil, key: nil, **attrs, &block)
        tag(:title, content, key: key, **attrs, &block)
      end

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def meta(key: nil, **attrs)
        tag(:meta, nil, key: key, **attrs)
      end

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def link(key: nil, **attrs)
        tag(:link, nil, key: key, **attrs)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def style(content = nil, key: nil, **attrs, &block)
        tag(:style, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def script(content = nil, key: nil, **attrs, &block)
        tag(:script, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def main(content = nil, key: nil, **attrs, &block)
        tag(:main, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def header(content = nil, key: nil, **attrs, &block)
        tag(:header, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def footer(content = nil, key: nil, **attrs, &block)
        tag(:footer, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def nav(content = nil, key: nil, **attrs, &block)
        tag(:nav, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def section(content = nil, key: nil, **attrs, &block)
        tag(:section, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def article(content = nil, key: nil, **attrs, &block)
        tag(:article, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def aside(content = nil, key: nil, **attrs, &block)
        tag(:aside, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def div(content = nil, key: nil, **attrs, &block)
        tag(:div, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def span(content = nil, key: nil, **attrs, &block)
        tag(:span, content, key: key, **attrs, &block)
      end

      # --- Headings & Text ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h1(content = nil, key: nil, **attrs, &block)
        tag(:h1, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h2(content = nil, key: nil, **attrs, &block)
        tag(:h2, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h3(content = nil, key: nil, **attrs, &block)
        tag(:h3, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h4(content = nil, key: nil, **attrs, &block)
        tag(:h4, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h5(content = nil, key: nil, **attrs, &block)
        tag(:h5, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h6(content = nil, key: nil, **attrs, &block)
        tag(:h6, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def p(content = nil, key: nil, **attrs, &block)
        tag(:p, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def a(content = nil, key: nil, **attrs, &block)
        tag(:a, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def strong(content = nil, key: nil, **attrs, &block)
        tag(:strong, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def em(content = nil, key: nil, **attrs, &block)
        tag(:em, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def small(content = nil, key: nil, **attrs, &block)
        tag(:small, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def code(content = nil, key: nil, **attrs, &block)
        tag(:code, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def pre(content = nil, key: nil, **attrs, &block)
        tag(:pre, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def blockquote(content = nil, key: nil, **attrs, &block)
        tag(:blockquote, content, key: key, **attrs, &block)
      end

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def br(key: nil, **attrs)
        tag(:br, nil, key: key, **attrs)
      end

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def hr(key: nil, **attrs)
        tag(:hr, nil, key: key, **attrs)
      end

      # --- Lists ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def ul(content = nil, key: nil, **attrs, &block)
        tag(:ul, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def ol(content = nil, key: nil, **attrs, &block)
        tag(:ol, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def li(content = nil, key: nil, **attrs, &block)
        tag(:li, content, key: key, **attrs, &block)
      end

      # --- Forms ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def form(content = nil, key: nil, **attrs, &block)
        tag(:form, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def label(content = nil, key: nil, **attrs, &block)
        tag(:label, content, key: key, **attrs, &block)
      end

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def input(key: nil, **attrs)
        tag(:input, nil, key: key, **attrs)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def textarea(content = nil, key: nil, **attrs, &block)
        tag(:textarea, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def button(content = nil, key: nil, **attrs, &block)
        tag(:button, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def select(content = nil, key: nil, **attrs, &block)
        tag(:select, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def option(content = nil, key: nil, **attrs, &block)
        tag(:option, content, key: key, **attrs, &block)
      end

      # --- Tables ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def table(content = nil, key: nil, **attrs, &block)
        tag(:table, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def thead(content = nil, key: nil, **attrs, &block)
        tag(:thead, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tbody(content = nil, key: nil, **attrs, &block)
        tag(:tbody, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tfoot(content = nil, key: nil, **attrs, &block)
        tag(:tfoot, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tr(content = nil, key: nil, **attrs, &block)
        tag(:tr, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def th(content = nil, key: nil, **attrs, &block)
        tag(:th, content, key: key, **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def td(content = nil, key: nil, **attrs, &block)
        tag(:td, content, key: key, **attrs, &block)
      end

      # --- Media ---

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def img(key: nil, **attrs)
        tag(:img, nil, key: key, **attrs)
      end
    end
  end
end
