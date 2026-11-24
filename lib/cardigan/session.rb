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

    #: (?id: String?) { () -> Cardigan::Element } -> void
    def initialize(id: nil, &renderer)
      @id = id || SecureRandom.hex(8) #: String
      @renderer = renderer #: Proc
      @state_buckets = {} #: Hash[String, Array[Cardigan::State[untyped]]]
      @cursors = {} #: Hash[String, Integer]
      @scope_stack = [] #: Array[String]
      @handlers = {} #: Hash[String, Proc]
      @event_seq = 0 #: Integer
      @tree = nil #: Cardigan::Element?
      @subscribers = [] #: Array[Proc]
      @buffered_patches = [] #: Array[Array[Cardigan::Patch]]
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
      rendered = render_tree
      @tree = rendered
      rendered
    end

    #: () { (Array[Cardigan::Patch]) -> void } -> Proc
    def subscribe(&listener)
      @subscribers << listener
      unless @buffered_patches.empty?
        @buffered_patches.each { |patches| listener.call(patches) }
        @buffered_patches.clear
      end
      listener
    end

    #: (Proc) -> void
    def unsubscribe(listener)
      @subscribers.delete(listener)
    end

    # Re-render the island from the server side, diff against the previous tree,
    # and broadcast any resulting patches to subscribed SSE listeners.
    #
    #: () ?{ () -> void } -> Array[Cardigan::Patch]
    def refresh(&mutate)
      mutate&.call
      old_tree = @tree
      new_tree = render_tree
      @tree = new_tree
      return [] unless old_tree

      patches = Cardigan.diff(old_tree, new_tree)
      broadcast(patches) unless patches.empty?
      patches
    end

    #: (String, Cardigan::Event) -> Array[Cardigan::Patch]
    def dispatch(event_id, event)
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

    private

    #: () -> String
    def current_scope_key
      @scope_stack.empty? ? "root" : @scope_stack.join("/")
    end

    #: (Array[Cardigan::Patch]) -> void
    def broadcast(patches)
      if @subscribers.empty?
        @buffered_patches << patches
      else
        @subscribers.dup.each { |listener| listener.call(patches) }
      end
    end

    #: () -> Cardigan::Element
    def render_tree
      @cursors = {}
      @scope_stack = []
      @handlers = {}
      @event_seq = 0

      root = Cardigan::RenderContext.with_isolated_stack do
        Cardigan::Interactive.with_session(self) { @renderer.call }
      end
      bind_events(root)
      root.data(cardigan_island: @id)
      root
    end

    #: (Cardigan::ChildNode) -> void
    def bind_events(node)
      return unless node.is_a?(Cardigan::Element)

      node.events.each do |event_name, handler|
        @event_seq += 1
        event_id = "e#{@event_seq}"
        @handlers[event_id] = handler
        node.attr("data-cardigan-on-#{event_name}", event_id)
      end

      node.children.each { |child| bind_events(child) }
    end
  end
end
