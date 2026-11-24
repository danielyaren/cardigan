# typed: strict
# frozen_string_literal: true

module Minitest
  class Test
    #: (untyped, ?String?) -> void
    def assert(test, msg = nil); end

    #: (untyped, ?String?) -> void
    def refute(test, msg = nil); end

    #: (untyped, Symbol, ?String?) -> void
    def assert_predicate(obj, op, msg = nil); end

    #: (untyped, Symbol, ?String?) -> void
    def refute_predicate(obj, op, msg = nil); end

    #: (untyped, untyped, ?String?) -> void
    def assert_equal(exp, act, msg = nil); end

    #: (untyped, untyped, ?String?) -> void
    def assert_includes(collection, obj, msg = nil); end

    #: (untyped, untyped, ?String?) -> void
    def refute_includes(collection, obj, msg = nil); end

    #: (untyped, ?String?) -> void
    def assert_nil(obj, msg = nil); end

    #: (untyped, ?String?) -> void
    def assert_empty(obj, msg = nil); end

    #: (untyped, untyped, ?String?) -> void
    def assert_match(matcher, obj, msg = nil); end

    #: (untyped, untyped, ?String?) -> void
    def assert_kind_of(cls, obj, msg = nil); end

    #: (*untyped) { () -> untyped } -> untyped
    def assert_raises(*exp, &blk); end

    #: (untyped, untyped, ?String?) -> void
    def refute_equal(exp, act, msg = nil); end

    #: (untyped, ?name: String?, ?serializer: Symbol?, ?redact: Hash[String, String]?, **untyped) -> void
    def assert_snapshot(value, name: nil, serializer: nil, redact: nil, **metadata); end

    #: (untyped, ?String?) -> void
    def assert_inline_snapshot(value, expected = nil); end
  end
end
