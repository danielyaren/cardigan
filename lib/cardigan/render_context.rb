# typed: strict
# frozen_string_literal: true

module Cardigan
  module RenderContext
    STACK_KEY = :cardigan_render_stack
    STYLES_KEY = :cardigan_collected_styles

    #: () -> Array[Cardigan::Element]
    def self.stack
      # Thread.current[] is fiber-local in Ruby.
      s = Thread.current[STACK_KEY]
      if s.nil?
        s = [] #: Array[Cardigan::Element]
        Thread.current[STACK_KEY] = s
      end
      s
    end

    #: () -> Cardigan::Element?
    def self.current_parent
      stack.last
    end

    #: (Cardigan::Element) { () -> untyped } -> untyped
    def self.with_parent(element, &blk)
      s = stack
      s.push(element)
      begin
        blk.call
      ensure
        s.pop
      end
    end

    #: (Cardigan::StyleRule) -> void
    def self.record_style(rule)
      collector = Thread.current[STYLES_KEY]
      return unless collector.is_a?(Hash)

      collector[rule.class_name] = rule
    end

    #: [T] () { () -> T } -> [T, String]
    def self.collect_styles(&blk)
      prev = Thread.current[STYLES_KEY]
      collector = {} #: Hash[String, Cardigan::StyleRule]
      Thread.current[STYLES_KEY] = collector
      begin
        result = blk.call
        css = collector.values.map(&:css).reject(&:empty?).join("\n")
        [result, css]
      ensure
        Thread.current[STYLES_KEY] = prev
      end
    end
  end
end
