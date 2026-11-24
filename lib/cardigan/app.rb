# typed: strict
# frozen_string_literal: true

require "json"
require "securerandom"
require "uri"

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
    CLIENT_COOKIE = "_cardigan_client"

    #: Cardigan::Router
    attr_reader :router

    #: Hash[String, Cardigan::Session]
    attr_reader :sessions

    #: (
    #|   root: String,
    #|   namespace: Cardigan::RouteModule,
    #|   ?session_ttl: Float,
    #|   ?max_sessions: Integer,
    #|   ?reloadable: bool,
    #|   ?executor: (^(^() -> void) -> void)?
    #| ) -> void
    def initialize(
      root:,
      namespace:,
      session_ttl: DEFAULT_SESSION_TTL,
      max_sessions: DEFAULT_MAX_SESSIONS,
      reloadable: false,
      executor: nil
    )
      @router = Cardigan::Router.new(root: root, namespace: namespace, reloadable: reloadable) #: Cardigan::Router
      @sessions = {} #: Hash[String, Cardigan::Session]
      @sessions_mutex = Mutex.new #: Mutex
      @session_ttl = session_ttl #: Float
      @max_sessions = max_sessions #: Integer
      @executor = executor #: (^(^() -> void) -> void)?
    end

    #: (?id: String?) { () -> Cardigan::Element } -> Cardigan::Element
    def mount_island(id: nil, &renderer)
      session = Cardigan::Session.new(id: id, owner_id: Cardigan::RenderContext.current_client, &renderer)
      register_session(session)
      session.mount
    end

    #: (fallback: Cardigan::Element, ?delay: Float) { () -> Cardigan::Element } -> Cardigan::Element
    def mount_suspense(fallback:, delay: 0.0, &loader)
      boundary = Cardigan::Suspense.new(
        fallback: fallback,
        owner_id: Cardigan::RenderContext.current_client,
        executor: @executor,
        &loader
      )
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
        handle_page_request(env)
      end
    end

    private

    #: (Hash[String, untyped]) -> [Integer, Hash[String, String], untyped]
    def handle_page_request(env)
      existing_client = extract_client_cookie(env)
      client_id = existing_client || SecureRandom.hex(16)
      suspense_mount = lambda do |fallback, loader|
        mount_suspense(fallback: fallback) { loader.call }
      end

      status, headers, body = Cardigan::RenderContext.with_app(self) do
        Cardigan::RenderContext.with_client(client_id) do
          @router.call(env, suspense_mount: suspense_mount)
        end
      end

      unless existing_client
        headers = headers.dup
        headers["set-cookie"] = "#{CLIENT_COOKIE}=#{client_id}; Path=/; HttpOnly; SameSite=Lax"
      end
      [status, headers, body]
    end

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
      return forbidden_response unless valid_origin?(env)

      input = env["rack.input"]
      raw_body = input ? input.read.to_s : ""
      data = raw_body.empty? ? {} : JSON.parse(raw_body)
      session = fetch_session(data["session_id"].to_s)

      unless session
        return [410, { "content-type" => "application/json" }, [JSON.generate({ expired: true, patches: [] })]]
      end

      return forbidden_response unless authorized_event_request?(session, env)

      event = Cardigan::Event.new(
        type: data["type"].to_s,
        value: data["value"].to_s,
        checked: data["checked"] == true
      )
      patches = session.dispatch(data["event_id"].to_s, event).map(&:to_h)
      css = session.last_new_css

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
      return forbidden_response unless authorized_session_owner?(session, env)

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

    #: () -> [Integer, Hash[String, String], Array[String]]
    def forbidden_response
      [403, { "content-type" => "text/plain" }, ["Forbidden"]]
    end

    #: (Cardigan::Session, Hash[String, untyped]) -> bool
    def authorized_event_request?(session, env)
      return true if session.owner_id.nil?

      authorized_session_owner?(session, env) && env["HTTP_X_CARDIGAN_EVENT"].to_s == "1"
    end

    #: (Cardigan::Session, Hash[String, untyped]) -> bool
    def authorized_session_owner?(session, env)
      owner = session.owner_id
      return true if owner.nil?

      cookie = extract_client_cookie(env)
      return false if cookie.nil?

      secure_compare?(owner, cookie)
    end

    #: (Hash[String, untyped]) -> bool
    def valid_origin?(env)
      origin = env["HTTP_ORIGIN"].to_s
      return true if origin.empty?

      host = env["HTTP_HOST"].to_s
      return false if host.empty?

      uri = URI.parse(origin)
      origin_host = uri.port && ![80, 443].include?(uri.port) ? "#{uri.host}:#{uri.port}" : uri.host.to_s
      origin_host == host
    rescue URI::InvalidURIError
      false
    end

    #: (Hash[String, untyped]) -> String?
    def extract_client_cookie(env)
      raw_cookie = env["HTTP_COOKIE"].to_s
      return nil if raw_cookie.empty?

      raw_cookie.split(";").each do |pair|
        k, v = pair.strip.split("=", 2)
        return v if k == CLIENT_COOKIE && v && !v.empty?
      end
      nil
    end

    #: (String, String) -> bool
    def secure_compare?(first, second)
      return false unless first.bytesize == second.bytesize

      diff = 0
      first.bytes.zip(second.bytes).each { |x, y| diff |= x ^ (y || 0) }
      diff.zero?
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
