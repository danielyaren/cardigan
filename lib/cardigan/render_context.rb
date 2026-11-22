# typed: strict
# frozen_string_literal: true

module Cardigan
  module RenderContext
    STACK_KEY = :cardigan_render_stack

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
  end
end
