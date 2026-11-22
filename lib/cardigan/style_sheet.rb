# typed: strict
# frozen_string_literal: true

require "digest"

module Cardigan
  # An immutable compiled CSS rule returned by `Cardigan::StyleSheet#rule`.
  # Pass directly to `Element#cx` or `class:` attributes for Sorbet-checked styling.
  class StyleRule
    #: String
    attr_reader :class_name

    #: String
    attr_reader :css

    #: (class_name: String, css: String) -> void
    def initialize(class_name:, css:)
      @class_name = class_name #: String
      @css = css #: String
    end

    #: () -> String
    def to_s
      @class_name
    end

    #: (untyped) -> bool
    def ==(other)
      return false unless other.is_a?(Cardigan::StyleRule)

      @class_name == other.class_name && @css == other.css
    end
    alias eql? ==

    #: () -> Integer
    def hash
      [@class_name, @css].hash
    end
  end

  # Pure-Ruby, Sorbet-native typed CSS stylesheets.
  #
  # Extend a module with `Cardigan::StyleSheet` and assign rules to constants:
  #
  #   module CardStyles
  #     extend Cardigan::StyleSheet
  #
  #     ROOT = rule(
  #       :card,
  #       background: "var(--surface)",
  #       border_radius: "12px",
  #       "&:hover" => { opacity: 0.95 },
  #       "@media (max-width: 640px)" => { border_radius: "0" }
  #     )
  #   end
  #
  # Reference rules via `.cx(CardStyles::ROOT)` so Sorbet catches typos statically.
  module StyleSheet
    @all_rules = [] #: Array[Cardigan::StyleRule]
    @all_globals = [] #: Array[String]

    class << self
      #: Array[Cardigan::StyleRule]
      attr_reader :all_rules

      #: Array[String]
      attr_reader :all_globals

      #: (Cardigan::StyleRule) -> void
      def register_rule(style_rule)
        @all_rules << style_rule unless @all_rules.include?(style_rule)
      end

      #: (String) -> void
      def register_global(css_block)
        @all_globals << css_block unless @all_globals.include?(css_block)
      end

      # Returns the combined CSS for all globally registered stylesheets.
      #
      #: () -> String
      def to_css
        (@all_globals + @all_rules.map(&:css)).reject(&:empty?).join("\n")
      end

      # Formats a Ruby Symbol/String CSS property key (preserving `--` custom properties).
      #
      #: ((Symbol | String)) -> String
      def format_property(key)
        str = key.to_s
        return str if str.start_with?("--")

        str.tr("_", "-")
      end

      # Compiles a declarations hash (including nested selectors and `@media` at-rules)
      # under a given CSS selector.
      #
      #: (String, Cardigan::StyleDeclarations) -> String
      def compile_selector(selector, declarations)
        props = [] #: Array[String]
        nested = [] #: Array[String]

        declarations.each do |raw_key, value|
          next if value.nil?

          key = raw_key.to_s
          if value.is_a?(Hash)
            nested << compile_nested(selector, key, value)
          else
            props << "#{format_property(key)}: #{value};"
          end
        end

        blocks = [] #: Array[String]
        blocks << "#{selector} { #{props.join(" ")} }" unless props.empty?
        blocks.concat(nested.reject(&:empty?))
        blocks.join("\n")
      end

      # Injects collected CSS into the first `<head>` element of `root` as
      # `<style data-cardigan-styles>`, unless `css` is empty or `<head>` already
      # links `/_cardigan/styles.css`.
      #
      #: (Cardigan::Element, String) -> void
      def inject_into_head(root, css)
        return if css.empty?

        head_el = find_head(root)
        return unless head_el
        return if linked_global_stylesheet?(head_el)

        style_el = Cardigan::Element.new(:style, attrs: { data_cardigan_styles: true })
        style_el.append_child(Cardigan::Raw.new(css))
        head_el.append_child(style_el)
      end

      private

      #: (String, String, Hash[untyped, untyped]) -> String
      def compile_nested(parent_selector, key, body)
        if key.start_with?("@")
          inner = compile_selector(parent_selector, body)
          return "" if inner.empty?

          "#{key} { #{inner} }"
        else
          resolved = resolve_selector(parent_selector, key)
          compile_selector(resolved, body)
        end
      end

      #: (String, String) -> String
      def resolve_selector(parent_selector, key)
        if key.include?("&")
          key.gsub("&", parent_selector)
        elsif key.start_with?(":")
          "#{parent_selector}#{key}"
        else
          "#{parent_selector} #{key}"
        end
      end

      #: (Cardigan::Element) -> Cardigan::Element?
      def find_head(element)
        return element if element.tag == :head

        element.children.each do |child|
          next unless child.is_a?(Cardigan::Element)

          found = find_head(child)
          return found if found
        end
        nil
      end

      #: (Cardigan::Element) -> bool
      def linked_global_stylesheet?(head_el)
        head_el.children.any? do |child|
          child.is_a?(Cardigan::Element) &&
            child.tag == :link &&
            child.attrs["href"] == "/_cardigan/styles.css"
        end
      end
    end

    # Defines a scoped CSS rule and returns a typed `Cardigan::StyleRule`.
    #
    # Supports both unnamed and named forms:
    #   ROOT = rule(padding: "16px", "&:hover" => { opacity: 0.9 })
    #   ROOT = rule(:card, padding: "16px")
    #
    #: ((Symbol | String | Cardigan::StyleDeclarations), ?Cardigan::StyleDeclarations?) -> Cardigan::StyleRule
    def rule(name_or_props, maybe_props = nil)
      if name_or_props.is_a?(Hash)
        label = nil #: String?
        declarations = name_or_props
      else
        label = name_or_props.to_s.downcase.gsub(/[^a-z0-9_-]+/, "-")
        declarations = maybe_props || {}
      end

      digest = Digest::SHA256.hexdigest(declarations.inspect)[0, 6].to_s
      class_name = label && !label.empty? ? "cg-#{label}-#{digest}" : "cg-#{digest}"
      css = Cardigan::StyleSheet.compile_selector(".#{class_name}", declarations)

      style_rule = Cardigan::StyleRule.new(class_name: class_name, css: css)
      sheet_rules << style_rule unless sheet_rules.include?(style_rule)
      Cardigan::StyleSheet.register_rule(style_rule)
      style_rule
    end

    # Defines a global CSS rule (e.g., `:root` variables or `body` reset).
    #
    #: (String, Cardigan::StyleDeclarations) -> String
    def global(selector, declarations)
      css = Cardigan::StyleSheet.compile_selector(selector, declarations)
      sheet_globals << css unless css.empty? || sheet_globals.include?(css)
      Cardigan::StyleSheet.register_global(css) unless css.empty?
      css
    end

    # Defines a `@keyframes` animation block.
    #
    #: (String, Hash[(Symbol | String), Cardigan::StyleDeclarations]) -> String
    def keyframes(name, frames)
      frame_blocks = frames.filter_map do |step, decls|
        compiled = Cardigan::StyleSheet.compile_selector(step.to_s, decls)
        compiled unless compiled.empty?
      end
      css = "@keyframes #{name} { #{frame_blocks.join(" ")} }"
      sheet_globals << css unless sheet_globals.include?(css)
      Cardigan::StyleSheet.register_global(css)
      css
    end

    # Returns all CSS rules and globals defined on this stylesheet module.
    #
    #: () -> String
    def to_css
      (sheet_globals + sheet_rules.map(&:css)).reject(&:empty?).join("\n")
    end

    #: () -> Array[Cardigan::StyleRule]
    def sheet_rules
      @sheet_rules ||= [] #: Array[Cardigan::StyleRule]?
    end

    #: () -> Array[String]
    def sheet_globals
      @sheet_globals ||= [] #: Array[String]?
    end
  end
end
