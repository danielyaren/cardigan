# typed: strict
# frozen_string_literal: true

module Cardigan
  #: [Elem]
  class State
    #: Elem
    attr_accessor :value

    #: (Elem) -> void
    def initialize(initial_value)
      @value = initial_value #: Elem
    end

    #: () { (Elem) -> Elem } -> Elem
    def update(&blk)
      @value = blk.call(@value)
    end
  end
end
