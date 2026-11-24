# typed: strict
# frozen_string_literal: true

require "securerandom"

module Cardigan
  module Interactive
    SESSION_KEY = :cardigan_interactive_session

    #: () -> Cardigan::Session?
    def self.current_session
      Thread.current[SESSION_KEY]
    end

    #: (Cardigan::Session) { () -> untyped } -> untyped
    def self.with_session(session, &blk)
      prev = Thread.current[SESSION_KEY]
      Thread.current[SESSION_KEY] = session
      begin
        blk.call
      ensure
        Thread.current[SESSION_KEY] = prev
      end
    end

    #: [T] (T) -> Cardigan::State[T]
    def use_state(initial_value)
      session = Cardigan::Interactive.current_session
      return Cardigan::State.new(initial_value) unless session

      session.next_state(initial_value)
    end

    # Typed boolean state helper (avoids Sorbet narrowing `false`/`true` literals
    # to `FalseClass`/`TrueClass` when inferring `State[T]`).
    #
    #: (?bool) -> Cardigan::State[bool]
    def use_bool(initial_value = false)
      use_state(initial_value)
    end

    # Scope `use_state` calls inside a nested component by key so reordering
    # or filtering lists never mixes up sibling component state.
    #
    #: ((String | Integer)) { () -> Cardigan::Element } -> Cardigan::Element
    def state_scope(key, &blk)
      session = Cardigan::Interactive.current_session
      return blk.call unless session

      session.with_scope(key.to_s, &blk)
    end
  end

  class Session
    #: String
    attr_reader :id

    #: Cardigan::Element?
    attr_reader :tree

    #: Float
    attr_reader :last_touched

    #: String
    attr_reader :last_new_css

    #: String?
    attr_reader :owner_id

    #: (?id: String?, ?owner_id: String?) { () -> Cardigan::Element } -> void
    def initialize(id: nil, owner_id: nil, &renderer)
      @id = id || SecureRandom.hex(8) #: String
      @owner_id = owner_id #: String?
      @renderer = renderer #: Proc
      @state_buckets = {} #: Hash[String, Array[Cardigan::State[untyped]]]
      @cursors = {} #: Hash[String, Integer]
      @scope_stack = [] #: Array[String]
      @handlers = {} #: Hash[String, Proc]
      @tree = nil #: Cardigan::Element?
      @subscribers = [] #: Array[Proc]
      @close_listeners = [] #: Array[Proc]
      @closed = false #: bool
      @buffered_patches = [] #: Array[Array[Cardigan::Patch]]
      @sent_styles = {} #: Hash[String, bool]
      @last_new_css = "" #: String
      @mutex = Mutex.new #: Mutex
      @last_touched = Process.clock_gettime(Process::CLOCK_MONOTONIC).to_f #: Float
    end

    #: () -> bool
    def closed?
      @mutex.synchronize { @closed }
    end

    #: () { () -> void } -> void
    def on_close(&listener)
      already_closed = @mutex.synchronize do
        if @closed
          true
        else
          @close_listeners << listener
          false
        end
      end
      listener.call if already_closed
    end

    #: () -> void
    def close!
      listeners = @mutex.synchronize do
        next [] if @closed

        @closed = true
        @subscribers.clear
        cbs = @close_listeners.dup
        @close_listeners.clear
        cbs
      end
      listeners.each(&:call)
    end

    #: () -> Float
    def touch!
      @last_touched = Process.clock_gettime(Process::CLOCK_MONOTONIC).to_f
    end

    #: (String) { () -> Cardigan::Element } -> Cardigan::Element
    def with_scope(key, &blk)
      @scope_stack.push(key)
      begin
        blk.call
      ensure
        @scope_stack.pop
      end
    end

    #: [T] (T) -> Cardigan::State[T]
    def next_state(initial_value)
      bucket_key = current_scope_key
      bucket = @state_buckets[bucket_key] ||= []
      idx = @cursors[bucket_key] || 0
      @cursors[bucket_key] = idx + 1

      existing = bucket[idx]
      return existing if existing

      state = Cardigan::State.new(initial_value)
      bucket[idx] = state
      state
    end

    #: () -> Cardigan::Element
    def mount
      @mutex.synchronize do
        touch!
        rendered = render_tree
        @tree = rendered
        rendered
      end
    end

    #: () { (Array[Cardigan::Patch]) -> void } -> Proc
    def subscribe(&listener)
      flushed = [] #: Array[Array[Cardigan::Patch]]
      @mutex.synchronize do
        touch!
        @subscribers << listener
        unless @buffered_patches.empty?
          flushed = @buffered_patches.dup
          @buffered_patches.clear
        end
      end
      flushed.each { |patches| listener.call(patches) }
      listener
    end

    #: (Proc) -> void
    def unsubscribe(listener)
      @mutex.synchronize do
        @subscribers.delete(listener)
      end
    end

    # Re-render the island from the server side, diff against the previous tree,
    # and broadcast any resulting patches to subscribed SSE listeners.
    #
    #: () ?{ () -> void } -> Array[Cardigan::Patch]
    def refresh(&mutate)
      listeners = [] #: Array[Proc]
      patches = @mutex.synchronize do
        touch!
        mutate&.call
        old_tree = @tree
        new_tree = render_tree
        @tree = new_tree
        next [] unless old_tree

        diffed = Cardigan.diff(old_tree, new_tree)
        unless diffed.empty?
          if @subscribers.empty?
            @buffered_patches << diffed
          else
            listeners = @subscribers.dup
          end
        end
        diffed
      end

      listeners.each { |listener| listener.call(patches) } unless patches.empty?
      patches
    end

    #: (String, Cardigan::Event) -> Array[Cardigan::Patch]
    def dispatch(event_id, event)
      @mutex.synchronize do
        touch!
        handler = @handlers[event_id]
        return [] unless handler

        if handler.arity.zero?
          handler.call
        else
          handler.call(event)
        end

        old_tree = @tree
        new_tree = render_tree
        @tree = new_tree
        return [] unless old_tree

        Cardigan.diff(old_tree, new_tree)
      end
    end

    private

    #: () -> String
    def current_scope_key
      @scope_stack.empty? ? "root" : @scope_stack.join("/")
    end

    #: () -> Cardigan::Element
    def render_tree
      @cursors = {}
      @scope_stack = []
      @handlers = {}

      root, rules = Cardigan::RenderContext.collect_style_rules do
        Cardigan::RenderContext.with_isolated_stack do
          Cardigan::Interactive.with_session(self) { @renderer.call }
        end
      end
      record_new_styles(rules)
      bind_events(root, ["root"])
      root.data(cardigan_island: @id)
      root
    end

    #: (Hash[String, Cardigan::StyleRule]) -> void
    def record_new_styles(rules)
      new_css_blocks = [] #: Array[String]
      rules.each do |class_name, rule|
        next if @sent_styles.key?(class_name)

        @sent_styles[class_name] = true
        new_css_blocks << rule.css unless rule.css.empty?
      end
      @last_new_css = new_css_blocks.join("\n")
    end

    #: (Cardigan::ChildNode, Array[String]) -> void
    def bind_events(node, path_segments)
      return unless node.is_a?(Cardigan::Element)

      prefix = path_segments.join("/")
      node.events.each do |event_name, handler|
        event_id = "#{prefix}:#{event_name}"
        @handlers[event_id] = handler
        node.attr("data-cardigan-on-#{event_name}", event_id)
      end

      node.children.each_with_index do |child, idx|
        segment = child.is_a?(Cardigan::Element) && !child.key.nil? ? "k:#{child.key}" : idx.to_s
        bind_events(child, path_segments + [segment])
      end
    end
  end
end
