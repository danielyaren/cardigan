# typed: strict
# frozen_string_literal: true

module Cardigan
  class Suspense
    include Cardigan::HTML::DSL

    #: Cardigan::Session
    attr_reader :session

    #: (?id: String?, fallback: Cardigan::Element) { () -> Cardigan::Element } -> void
    def initialize(fallback:, id: nil, &loader)
      @fallback = fallback #: Cardigan::Element
      @loader = loader #: Proc
      @resolved_node = nil #: Cardigan::Element?
      @resolved = false #: bool

      @session = Cardigan::Session.new(id: id) {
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
    #
    #: (?delay: Float) -> Thread
    def resolve_async!(delay: 0.0)
      Thread.new do
        sleep(delay) if delay.positive?
        resolve!
      end
    end
  end
end
