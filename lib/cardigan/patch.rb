# typed: strict
# frozen_string_literal: true

module Cardigan
  class Patch
    #: Symbol
    attr_reader :op

    #: Array[Integer]
    attr_reader :path

    #: Hash[Symbol, untyped]
    attr_reader :payload

    #: (Symbol, Array[Integer], **untyped) -> void
    def initialize(operation, path, **payload)
      @op = operation #: Symbol
      @path = path.dup.freeze #: Array[Integer]
      @payload = payload.freeze #: Hash[Symbol, untyped]
    end

    #: () -> Hash[Symbol, untyped]
    def to_h
      { op: @op.to_s, path: @path }.merge(@payload)
    end

    #: (untyped) -> bool
    def ==(other)
      return false unless other.is_a?(Cardigan::Patch)

      @op == other.op && @path == other.path && @payload == other.payload
    end
  end
end
