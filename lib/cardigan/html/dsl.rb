# typed: strict
# frozen_string_literal: true

module Cardigan
  module HTML
    module DSL
      # Core element builder used by all HTML tag helpers.
      #
      #: (Symbol, ?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tag(name, content = nil, key: nil, class: nil, **attrs, &block)
        class_names = binding.local_variable_get(:class)
        el = Cardigan::Element.new(name, key: key, class_names: class_names, attrs: attrs)

        parent = Cardigan::RenderContext.current_parent
        parent.append_child(el) if parent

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
        parent.append_child(node) if parent
        node
      end

      #: (String) -> Cardigan::Raw
      def raw(html)
        node = Cardigan::Raw.new(html)
        parent = Cardigan::RenderContext.current_parent
        parent.append_child(node) if parent
        node
      end

      # --- Document & Layout Tags ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def html(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:html, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def head(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:head, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def body(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:body, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def title(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:title, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def meta(key: nil, **attrs)
        tag(:meta, nil, key: key, **attrs)
      end

      #: (?key: Cardigan::Key, **Cardigan::AttrValue) -> Cardigan::Element
      def link(key: nil, **attrs)
        tag(:link, nil, key: key, **attrs)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def main(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:main, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def header(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:header, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def footer(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:footer, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def nav(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:nav, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def section(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:section, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def article(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:article, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def aside(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:aside, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def div(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:div, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def span(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:span, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      # --- Headings & Text ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h1(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:h1, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h2(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:h2, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h3(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:h3, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h4(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:h4, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h5(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:h5, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def h6(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:h6, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def p(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:p, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def a(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:a, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def strong(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:strong, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def em(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:em, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def small(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:small, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def code(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:code, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def pre(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:pre, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def blockquote(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:blockquote, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) -> Cardigan::Element
      def br(key: nil, class: nil, **attrs)
        tag(:br, nil, key: key, class: binding.local_variable_get(:class), **attrs)
      end

      #: (?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) -> Cardigan::Element
      def hr(key: nil, class: nil, **attrs)
        tag(:hr, nil, key: key, class: binding.local_variable_get(:class), **attrs)
      end

      # --- Lists ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def ul(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:ul, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def ol(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:ol, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def li(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:li, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      # --- Forms ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def form(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:form, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def label(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:label, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) -> Cardigan::Element
      def input(key: nil, class: nil, **attrs)
        tag(:input, nil, key: key, class: binding.local_variable_get(:class), **attrs)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def textarea(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:textarea, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def button(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:button, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def select(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:select, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def option(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:option, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      # --- Tables ---

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def table(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:table, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def thead(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:thead, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tbody(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:tbody, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tfoot(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:tfoot, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def tr(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:tr, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def th(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:th, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      #: (?Cardigan::Node?, ?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) ?{ () -> untyped } -> Cardigan::Element
      def td(content = nil, key: nil, class: nil, **attrs, &block)
        tag(:td, content, key: key, class: binding.local_variable_get(:class), **attrs, &block)
      end

      # --- Media ---

      #: (?key: Cardigan::Key, ?class: Cardigan::ClassArg, **Cardigan::AttrValue) -> Cardigan::Element
      def img(key: nil, class: nil, **attrs)
        tag(:img, nil, key: key, class: binding.local_variable_get(:class), **attrs)
      end
    end
  end
end
