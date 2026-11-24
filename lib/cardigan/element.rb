# typed: strict
# frozen_string_literal: true

require "cgi/escape"

module Cardigan
  class Element
    VOID_ELEMENTS = %i[
      area base br col embed hr img input link meta param source track wbr
    ].freeze #: Array[Symbol]

    URL_ATTRS = %w[href src action formaction xlink:href].freeze #: Array[String]
    SAFE_DATA_IMAGE_RE = %r{\Adata:image/(?:png|jpeg|jpg|gif|webp);}i
    UNSAFE_SCHEME_RE = /\A(?:javascript|vbscript|data):/i

    #: Symbol
    attr_reader :tag

    #: Cardigan::Key
    attr_reader :key

    #: Hash[String, (String | bool)]
    attr_reader :attrs

    #: Array[String]
    attr_reader :classes

    #: Hash[String, Proc]
    attr_reader :events

    #: Array[(Cardigan::Element | Cardigan::Text | Cardigan::Raw)]
    attr_reader :children

    #: Cardigan::Element?
    attr_accessor :parent

    #: (Symbol, ?key: Cardigan::Key, ?class_names: Cardigan::ClassArg, ?attrs: Hash[Symbol, Cardigan::AttrValue]) -> void
    def initialize(tag, key: nil, class_names: nil, attrs: {})
      @tag = tag #: Symbol
      @key = key #: Cardigan::Key
      @attrs = {} #: Hash[String, (String | bool)]
      @classes = [] #: Array[String]
      @events = {} #: Hash[String, Proc]
      @children = [] #: Array[(Cardigan::Element | Cardigan::Text | Cardigan::Raw)]
      @parent = nil #: Cardigan::Element?

      cx(class_names) unless class_names.nil?
      attrs.each do |k, v|
        attr(k, v)
      end
    end

    # Adopt a child node, detaching it from any previous parent first.
    # This allows JSX-style element props (e.g. `footer: button("Save")`)
    # to be evaluated before the parent component runs without duplicating them.
    #
    #: (Cardigan::Node?) -> self
    def append_child(node)
      return self if node.nil?

      case node
      when Cardigan::Element, Cardigan::Text, Cardigan::Raw
        node.detach!
        node.parent = self
        @children << node
      when String
        @children << Cardigan::Text.new(node)
      when Integer, Float
        @children << Cardigan::Text.new(node.to_s)
      end

      self
    end

    #: () -> self
    def detach!
      prev = @parent
      if prev
        prev.children.delete_if { |c| c.equal?(self) }
        @parent = nil
      end
      self
    end

    # --- Fluent Modifiers ---

    #: (*Cardigan::ClassArg) -> self
    def cx(*names)
      names.each do |item|
        case item
        when Cardigan::StyleRule
          @classes << item.class_name unless item.class_name.empty?
          Cardigan::RenderContext.record_style(item)
        when String
          item.split.each { |cls| @classes << cls unless cls.empty? }
        when Array
          item.each { |sub| cx(sub) }
        end
      end
      self
    end

    #: (Hash[(Symbol | String), Cardigan::StyleValue]) -> self
    def style(declarations)
      parts = [] #: Array[String]
      existing = @attrs["style"]
      parts << existing.sub(/;\s*\z/, "") if existing.is_a?(String) && !existing.empty?

      declarations.each do |prop, val|
        next if val.nil?

        prop_name = Cardigan::StyleSheet.format_property(prop)
        parts << "#{prop_name}: #{val}"
      end

      @attrs["style"] = parts.join("; ") unless parts.empty?
      self
    end

    #: (String) -> self
    def id(value)
      @attrs["id"] = value
      self
    end

    #: ((Symbol | String), Cardigan::AttrValue) -> self
    def attr(name, value)
      return self if value.nil?

      key_str = name.to_s.tr("_", "-")
      if key_str == "class"
        cx(value)
      else
        normalized = normalize_attr_value(value)
        normalized = sanitize_url(normalized) if URL_ATTRS.include?(key_str) && normalized.is_a?(String)
        @attrs[key_str] = normalized
      end
      self
    end

    #: (**Cardigan::AttrValue) -> self
    def data(**pairs)
      pairs.each do |k, v|
        next if v.nil?

        @attrs["data-#{k.to_s.tr("_", "-")}"] = normalize_attr_value(v)
      end
      self
    end

    #: (**Cardigan::AttrValue) -> self
    def aria(**pairs)
      pairs.each do |k, v|
        next if v.nil?

        @attrs["aria-#{k.to_s.tr("_", "-")}"] = normalize_attr_value(v)
      end
      self
    end

    #: (?bool) -> self
    def disabled(flag = true)
      @attrs["disabled"] = flag
      self
    end

    #: (untyped) { (Cardigan::Element) -> void } -> self
    def when(condition, &blk)
      blk.call(self) if condition
      self
    end

    #: (untyped) { (Cardigan::Element) -> void } -> self
    def unless(condition, &blk)
      blk.call(self) unless condition
      self
    end

    # --- Event Modifiers ---

    #: () { (Cardigan::Event) -> void } -> self
    def on_click(&blk)
      @events["click"] = blk
      self
    end

    #: () { (Cardigan::Event) -> void } -> self
    def on_input(&blk)
      @events["input"] = blk
      self
    end

    #: () { (Cardigan::Event) -> void } -> self
    def on_change(&blk)
      @events["change"] = blk
      self
    end

    #: () { (Cardigan::Event) -> void } -> self
    def on_submit(&blk)
      @events["submit"] = blk
      self
    end

    # Normalized attributes (including combined class list, omitting false booleans)
    # used by the virtual DOM differ.
    #
    #: () -> Hash[String, (String | bool)]
    def effective_attrs
      result = {} #: Hash[String, (String | bool)]
      result["class"] = @classes.join(" ") unless @classes.empty?
      @attrs.each do |k, v|
        result[k] = v unless v == false
      end
      result
    end

    # --- Serialization ---

    #: () -> String
    def to_html
      buf = "<#{@tag}"
      buf << serialize_attrs
      buf << ">"
      return buf if VOID_ELEMENTS.include?(@tag)

      @children.each do |child|
        buf << child.to_html
      end
      buf << "</#{@tag}>"
      buf
    end

    #: (?indent: Integer, ?step: Integer) -> String
    def to_pretty_html(indent: 0, step: 2)
      pad = " " * indent
      open_tag = "#{pad}<#{@tag}#{serialize_attrs}>"
      return open_tag if VOID_ELEMENTS.include?(@tag)
      return "#{open_tag}</#{@tag}>" if @children.empty?

      has_element_child = @children.any?(Cardigan::Element)
      unless has_element_child
        inline = @children.map(&:to_html).join
        return "#{open_tag}#{inline}</#{@tag}>"
      end

      lines = [open_tag]
      child_pad = " " * (indent + step)
      @children.each do |child|
        lines << if child.is_a?(Cardigan::Element)
                   child.to_pretty_html(indent: indent + step, step: step)
                 else
                   "#{child_pad}#{child.to_html}"
                 end
      end
      lines << "#{pad}</#{@tag}>"
      lines.join("\n")
    end

    private

    #: (String) -> String
    def sanitize_url(url)
      cleaned = url.gsub(/[\u0000-\u001f\u007f]+/, "").lstrip
      return url unless UNSAFE_SCHEME_RE.match?(cleaned)
      return url if SAFE_DATA_IMAGE_RE.match?(cleaned)

      "about:blank"
    end

    #: (Cardigan::AttrValue) -> (String | bool)
    def normalize_attr_value(value)
      case value
      when true, false
        value
      when Array
        value.compact.join(" ")
      else
        value.to_s
      end
    end

    #: () -> String
    def serialize_attrs
      out = +""

      out << %( class="#{CGI.escapeHTML(@classes.join(" "))}") unless @classes.empty?

      @attrs.each do |k, v|
        if v == true
          out << " #{k}"
        elsif v == false
          next
        else
          out << %( #{k}="#{CGI.escapeHTML(v)}")
        end
      end

      out
    end
  end
end
