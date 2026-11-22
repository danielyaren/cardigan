# typed: strict
# frozen_string_literal: true

module Cardigan
  class State
    #: untyped
    attr_accessor :value

    #: (untyped) -> void
    def initialize(initial_value)
      @value = initial_value #: untyped
    end
  end
end
