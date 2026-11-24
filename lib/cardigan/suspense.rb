# typed: strict
# frozen_string_literal: true

module Cardigan
  class Suspense
    include Cardigan::HTML::DSL

    #: Cardigan::Session
    attr_reader :session

    #: (?id: String?, ?owner_id: String?, fallback: Cardigan::Element, ?executor: (^(^() -> void) -> void)?) { () -> Cardigan::Element } -> void
    def initialize(fallback:, id: nil, owner_id: nil, executor: nil, &loader)
      @fallback = fallback #: Cardigan::Element
      @loader = loader #: Proc
      @executor = executor #: (^(^() -> void) -> void)?
      @resolved_node = nil #: Cardigan::Element?
      @resolved = false #: bool

      @session = Cardigan::Session.new(id: id, owner_id: owner_id) {
        content = @resolved_node || @fallback
        div(content).data(cardigan_stream: "")
      } #: Cardigan::Session
    end

    #: () -> String
    def id
      @session.id
    end

    #: () -> bool
    def resolved?
      @resolved
    end

    #: () -> Cardigan::Element
    def mount
      @session.mount
    end

    # Synchronously resolve the async block, diff against fallback, and broadcast SSE patches.
    #
    #: () -> Array[Cardigan::Patch]
    def resolve!
      return [] if @resolved

      result = @loader.call
      @resolved_node = result
      @resolved = true
      patches = @session.refresh
      @session.close!
      patches
    end

    # Resolve in a background thread so SSR returns the fallback immediately.
    # When an `executor` is configured (e.g. `Rails.application.executor.wrap`),
    # the loader runs inside it so ActiveRecord connections and thread-local
    # state are properly managed.
    #
    #: (?delay: Float) -> Thread
    def resolve_async!(delay: 0.0)
      exec = @executor
      Thread.new do
        sleep(delay) if delay.positive?
        if exec
          exec.call(-> { resolve! })
        else
          resolve!
        end
      end
    end
  end
end
