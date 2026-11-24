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
    DEFAULT_SESSION_TTL = 1800.0
    DEFAULT_MAX_SESSIONS = 1000

    #: Cardigan::Router
    attr_reader :router

    #: Hash[String, Cardigan::Session]
    attr_reader :sessions

    #: (root: String, namespace: Cardigan::RouteModule, ?session_ttl: Float, ?max_sessions: Integer) -> void
    def initialize(root:, namespace:, session_ttl: DEFAULT_SESSION_TTL, max_sessions: DEFAULT_MAX_SESSIONS)
      @router = Cardigan::Router.new(root: root, namespace: namespace) #: Cardigan::Router
      @sessions = {} #: Hash[String, Cardigan::Session]
      @sessions_mutex = Mutex.new #: Mutex
      @session_ttl = session_ttl #: Float
      @max_sessions = max_sessions #: Integer
    end

    #: (?id: String?) { () -> Cardigan::Element } -> Cardigan::Element
    def mount_island(id: nil, &renderer)
      session = Cardigan::Session.new(id: id, &renderer)
      register_session(session)
      session.mount
    end

    #: (fallback: Cardigan::Element, ?delay: Float) { () -> Cardigan::Element } -> Cardigan::Element
    def mount_suspense(fallback:, delay: 0.0, &loader)
      boundary = Cardigan::Suspense.new(fallback: fallback, &loader)
      register_session(boundary.session)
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

    #: (Cardigan::Session) -> void
    def register_session(session)
      @sessions_mutex.synchronize do
        evict_sessions_locked
        @sessions.delete(session.id)
        @sessions[session.id] = session
        while @sessions.size > @max_sessions
          oldest_key = @sessions.keys.first
          break unless oldest_key

          @sessions.delete(oldest_key)
        end
      end
    end

    #: (String) -> Cardigan::Session?
    def fetch_session(session_id)
      @sessions_mutex.synchronize do
        evict_sessions_locked
        session = @sessions.delete(session_id)
        return nil unless session

        session.touch!
        @sessions[session_id] = session
        session
      end
    end

    #: () -> void
    def evict_sessions_locked
      now = Process.clock_gettime(Process::CLOCK_MONOTONIC).to_f
      @sessions.delete_if { |_, s| (now - s.last_touched) > @session_ttl }
    end

    #: (Hash[String, untyped]) -> [Integer, Hash[String, String], Array[String]]
    def handle_event(env)
      input = env["rack.input"]
      raw_body = input ? input.read.to_s : ""
      data = raw_body.empty? ? {} : JSON.parse(raw_body)
      session = fetch_session(data["session_id"].to_s)

      css = ""
      patches = if session
                  event = Cardigan::Event.new(
                    type: data["type"].to_s,
                    value: data["value"].to_s,
                    checked: data["checked"] == true
                  )
                  diffed = session.dispatch(data["event_id"].to_s, event).map(&:to_h)
                  css = session.last_new_css
                  diffed
                else
                  []
                end

      response_body = { patches: patches } #: Hash[Symbol, untyped]
      response_body[:css] = css unless css.empty?
      [200, { "content-type" => "application/json" }, [JSON.generate(response_body)]]
    end

    #: (Hash[String, untyped]) -> [Integer, Hash[String, String], untyped]
    def handle_stream(env)
      query = env["QUERY_STRING"].to_s
      session_id = extract_query_param(query, "session_id")
      session = fetch_session(session_id)

      return [404, { "content-type" => "text/plain" }, ["Unknown session"]] unless session

      headers = {
        "content-type" => "text/event-stream",
        "cache-control" => "no-cache"
      }

      # Rack 3 streaming body proc (supported natively by Puma & Falcon).
      body = proc do |stream|
        queue = Thread::Queue.new
        listener = session.subscribe { |patches| queue.push(patches) }
        session.on_close { queue.push(nil) }

        begin
          stream.write(Cardigan::SSE.heartbeat)
          loop do
            patches = queue.pop
            unless patches.is_a?(Array)
              stream.write(Cardigan::SSE.done(session.id))
              break
            end

            stream.write(Cardigan::SSE.format_patches(session.id, patches, css: session.last_new_css))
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
