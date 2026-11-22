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

    #: (untyped) -> Cardigan::State
    def use_state(initial_value)
      session = Cardigan::Interactive.current_session
      return Cardigan::State.new(initial_value) unless session

      session.next_state(initial_value)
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
      @states = [] #: Array[Cardigan::State]
      @cursor = 0 #: Integer
      @handlers = {} #: Hash[String, Proc]
      @event_seq = 0 #: Integer
      @tree = nil #: Cardigan::Element?
    end

    #: (untyped) -> Cardigan::State
    def next_state(initial_value)
      idx = @cursor
      @cursor += 1
      existing = @states[idx]
      return existing if existing

      state = Cardigan::State.new(initial_value)
      @states[idx] = state
      state
    end

    #: () -> Cardigan::Element
    def mount
      rendered = render_tree
      @tree = rendered
      rendered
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

    #: () -> Cardigan::Element
    def render_tree
      @cursor = 0
      @handlers = {}
      @event_seq = 0

      root = Cardigan::Interactive.with_session(self) { @renderer.call }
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
