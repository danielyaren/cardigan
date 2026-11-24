# typed: strict
# frozen_string_literal: true

module Cardigan
  module RenderContext
    STACK_KEY = :cardigan_render_stack
    STYLES_KEY = :cardigan_collected_styles
    APP_KEY = :cardigan_current_app
    CLIENT_KEY = :cardigan_current_client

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

    #: [T] () { () -> T } -> T
    def self.with_isolated_stack(&blk)
      prev = Thread.current[STACK_KEY]
      Thread.current[STACK_KEY] = [] #: Array[Cardigan::Element]
      begin
        blk.call
      ensure
        Thread.current[STACK_KEY] = prev
      end
    end

    #: () -> Cardigan::App?
    def self.current_app
      app = Thread.current[APP_KEY]
      app.is_a?(Cardigan::App) ? app : nil
    end

    #: [T] (Cardigan::App) { () -> T } -> T
    def self.with_app(app, &blk)
      prev = Thread.current[APP_KEY]
      Thread.current[APP_KEY] = app
      begin
        blk.call
      ensure
        Thread.current[APP_KEY] = prev
      end
    end

    #: () -> String?
    def self.current_client
      client = Thread.current[CLIENT_KEY]
      client.is_a?(String) ? client : nil
    end

    #: [T] (String?) { () -> T } -> T
    def self.with_client(client_id, &blk)
      prev = Thread.current[CLIENT_KEY]
      Thread.current[CLIENT_KEY] = client_id
      begin
        blk.call
      ensure
        Thread.current[CLIENT_KEY] = prev
      end
    end

    #: (Cardigan::StyleRule) -> void
    def self.record_style(rule)
      collector = Thread.current[STYLES_KEY]
      return unless collector.is_a?(Hash)

      collector[rule.class_name] = rule
    end

    #: [T] () { () -> T } -> [T, Hash[String, Cardigan::StyleRule]]
    def self.collect_style_rules(&blk)
      prev = Thread.current[STYLES_KEY]
      collector = {} #: Hash[String, Cardigan::StyleRule]
      Thread.current[STYLES_KEY] = collector
      begin
        result = blk.call
        prev.merge!(collector) if prev.is_a?(Hash)
        [result, collector]
      ensure
        Thread.current[STYLES_KEY] = prev
      end
    end

    #: [T] () { () -> T } -> [T, String]
    def self.collect_styles(&blk)
      result, collector = collect_style_rules(&blk)
      css = collector.values.map(&:css).reject(&:empty?).join("\n")
      [result, css]
    end
  end
end
