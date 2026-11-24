# typed: strict
# frozen_string_literal: true

require "json"

module Cardigan
  # Unified Rack application combining:
  #   - File-based routing + nested layouts (`Cardigan::Router`)
  #   - Interactive island event dispatch (`POST /_cardigan/event`)
  #   - Server-Sent Events streaming (`GET /_cardigan/stream`)
  #   - Streaming `Suspense` boundaries
  #
  # Mount directly in Rails (`mount cardigan_app => "/"`) or any Rack server.
  class App
    #: Cardigan::Router
    attr_reader :router

    #: Hash[String, Cardigan::Session]
    attr_reader :sessions

    #: (root: String, namespace: Cardigan::RouteModule) -> void
    def initialize(root:, namespace:)
      @router = Cardigan::Router.new(root: root, namespace: namespace) #: Cardigan::Router
      @sessions = {} #: Hash[String, Cardigan::Session]
    end

    #: (?id: String?) { () -> Cardigan::Element } -> Cardigan::Element
    def mount_island(id: nil, &renderer)
      session = Cardigan::Session.new(id: id, &renderer)
      @sessions[session.id] = session
      session.mount
    end

    #: (fallback: Cardigan::Element, ?delay: Float) { () -> Cardigan::Element } -> Cardigan::Element
    def mount_suspense(fallback:, delay: 0.0, &loader)
      boundary = Cardigan::Suspense.new(fallback: fallback, &loader)
      @sessions[boundary.id] = boundary.session
      mounted = boundary.mount
      boundary.resolve_async!(delay: delay)
      mounted
    end

    #: (Hash[String, untyped]) -> [Integer, Hash[String, String], untyped]
    def call(env)
      method = env["REQUEST_METHOD"].to_s
      path = env["PATH_INFO"].to_s

      if method == "POST" && path == "/_cardigan/event"
        handle_event(env)
      elsif method == "GET" && path == "/_cardigan/stream"
        handle_stream(env)
      elsif method == "GET" && path == "/_cardigan/styles.css"
        [200, { "content-type" => "text/css; charset=utf-8", "cache-control" => "public, max-age=300" }, [Cardigan::StyleSheet.to_css]]
      else
        suspense_mount = lambda do |fallback, loader|
          mount_suspense(fallback: fallback) { loader.call }
        end
        Cardigan::RenderContext.with_app(self) do
          @router.call(env, suspense_mount: suspense_mount)
        end
      end
    end

    private

    #: (Hash[String, untyped]) -> [Integer, Hash[String, String], Array[String]]
    def handle_event(env)
      input = env["rack.input"]
      raw_body = input ? input.read.to_s : ""
      data = raw_body.empty? ? {} : JSON.parse(raw_body)
      session = @sessions[data["session_id"].to_s]

      patches = if session
                  event = Cardigan::Event.new(
                    type: data["type"].to_s,
                    value: data["value"].to_s,
                    checked: data["checked"] == true
                  )
                  session.dispatch(data["event_id"].to_s, event).map(&:to_h)
                else
                  []
                end

      [200, { "content-type" => "application/json" }, [JSON.generate({ patches: patches })]]
    end

    #: (Hash[String, untyped]) -> [Integer, Hash[String, String], untyped]
    def handle_stream(env)
      query = env["QUERY_STRING"].to_s
      session_id = extract_query_param(query, "session_id")
      session = @sessions[session_id]

      return [404, { "content-type" => "text/plain" }, ["Unknown session"]] unless session

      headers = {
        "content-type" => "text/event-stream",
        "cache-control" => "no-cache"
      }

      # Rack 3 streaming body proc (supported natively by Puma & Falcon).
      body = proc do |stream|
        queue = Thread::Queue.new
        listener = session.subscribe { |patches| queue.push(patches) }

        begin
          stream.write(Cardigan::SSE.heartbeat)
          loop do
            patches = queue.pop
            break unless patches.is_a?(Array)

            stream.write(Cardigan::SSE.format_patches(session.id, patches))
          end
        rescue IOError, Errno::EPIPE, Errno::ECONNRESET
          nil
        ensure
          session.unsubscribe(listener)
          stream.close
        end
      end

      [200, headers, body]
    end

    #: (String, String) -> String
    def extract_query_param(query, key)
      query.split("&").filter_map do |pair|
        k, v = pair.split("=", 2)
        v if k == key
      end.first.to_s
    end
  end
end
