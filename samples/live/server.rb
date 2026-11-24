# typed: strict
# frozen_string_literal: true

require "json"
require "socket"
require_relative "../../lib/cardigan"

module LiveSample
  STYLES = <<~CSS
    :root { --bg: #faf9f6; --surface: #ffffff; --text: #1c1917; --muted: #57534e; --border: #e7e5e4; --accent: #b45309; }
    * { box-sizing: border-box; }
    body { margin: 0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; background: var(--bg); color: var(--text); }
    .container { max-width: 780px; margin: 0 auto; padding: 36px 24px 64px; }
    h1 { margin: 0 0 8px; }
    .subtitle { color: var(--muted); margin: 0 0 28px; }
    .grid { display: grid; gap: 20px; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr)); }
    .card { background: var(--surface); border: 1px solid var(--border); border-radius: 12px; padding: 20px; }
    .card-active { border-color: var(--accent); box-shadow: 0 4px 14px rgba(180, 83, 9, 0.1); }
    .card h2 { margin: 0 0 12px; font-size: 1.2rem; }
    .row { display: flex; gap: 10px; align-items: center; margin-bottom: 12px; }
    button { padding: 8px 14px; border-radius: 8px; border: 1px solid var(--border); background: #fff; cursor: pointer; font-weight: 600; }
    button:hover { border-color: var(--accent); color: var(--accent); }
    button.primary { background: var(--accent); color: #fff; border-color: var(--accent); }
    input[type="search"] { width: 100%; padding: 8px 12px; border-radius: 8px; border: 1px solid var(--border); }
    ul { list-style: none; padding: 0; margin: 12px 0 0; }
    li { padding: 8px 10px; border-bottom: 1px solid var(--border); display: flex; justify-content: space-between; }
    .badge { font-size: 0.75rem; font-weight: 600; padding: 2px 8px; border-radius: 999px; background: #fef3c7; color: var(--accent); }
    .inspector { margin-top: 24px; background: #1c1917; color: #f5f5f4; border-radius: 12px; padding: 16px 20px; }
    .inspector h3 { margin: 0 0 8px; font-size: 0.9rem; color: #a8a29e; text-transform: uppercase; letter-spacing: 0.05em; }
    pre { margin: 0; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 0.85rem; overflow-x: auto; }
  CSS

  INSPECTOR_JS = <<~JS
    window.addEventListener("cardigan:patches", (e) => {
      const el = document.getElementById("patch-log");
      if (el) el.textContent = JSON.stringify(e.detail, null, 2);
    });
  JS

  USERS = [
    ["Ada Lovelace", true],
    ["Yukihiro Matsumoto", true],
    ["Grace Hopper", true],
    ["Alice Smith", false],
    ["Bob Jones", false]
  ].freeze #: Array[[String, bool]]

  module Islands
    include Cardigan::HTML::DSL
    include Cardigan::Interactive

    #: () -> Cardigan::Element
    def counter_island
      count = use_state(0)
      n = count.value.to_i

      div(class: "card") {
        h2("Counter: #{n}")
        div(class: "row") {
          button("-").on_click { count.value = n - 1 }
          button("+", class: "primary").on_click { count.value = n + 1 }
          button("Reset").on_click { count.value = 0 }
        }
        p(n.positive? ? "Positive!" : "Click + to increment.")
      }.when(n.positive?) { |el| el.cx("card-active") }
    end

    #: () -> Cardigan::Element
    def server_clock_island
      paused = use_state(false)
      frozen_time = use_state(Time.now.strftime("%H:%M:%S"))
      is_paused = paused.value == true
      frozen_time.value = Time.now.strftime("%H:%M:%S") unless is_paused

      div(class: "card") {
        h2("Server Clock (SSE)")
        p(frozen_time.value.to_s, class: "clock-time")
        div(class: "row") {
          button(is_paused ? "Resume" : "Pause", class: is_paused ? "" : "primary")
            .on_click { paused.value = !is_paused }
          span(is_paused ? "Paused" : "Live via SSE", class: "badge")
        }
      }.data(cardigan_stream: "")
    end

    #: () -> Cardigan::Element
    def user_search_island
      query = use_state("")
      admins_only = use_state(false)

      q = query.value.to_s
      only_admins = admins_only.value == true
      visible = USERS.select do |name, is_admin|
        name.downcase.include?(q.downcase) && (!only_admins || is_admin)
      end

      div(class: "card") {
        h2("Live User Search (#{visible.length})")
        div(class: "row") {
          input(type: "search", value: q, placeholder: "Type to filter...")
            .on_input { |e| query.value = e.value }
        }
        label {
          input(type: "checkbox", checked: only_admins)
            .on_change { |e| admins_only.value = e.checked }
          text " Admins only"
        }
        ul {
          visible.each do |name, is_admin|
            li(key: name) {
              span(name)
              span("Admin", class: "badge") if is_admin
            }
          end
        }
      }
    end
  end

  class Server
    include Cardigan::HTML::DSL
    include Islands

    #: (?port: Integer) -> void
    def initialize(port: 4567)
      @port = port #: Integer
      @sessions = {} #: Hash[String, Cardigan::Session]
    end

    #: () -> void
    def start
      server = TCPServer.new("127.0.0.1", @port)
      puts "Cardigan Live Demo running at http://127.0.0.1:#{@port}"
      loop do
        client = server.accept
        Thread.new(client) { |conn| handle_client(conn) }
      end
    end

    private

    #: (TCPSocket) -> void
    def handle_client(client)
      request_line = client.gets
      return unless request_line

      parts = request_line.split
      method = parts[0] || "GET"
      full_path = parts[1] || "/"
      path, query_str = full_path.split("?", 2)

      headers = read_headers(client)
      content_length = headers["content-length"].to_i
      body = content_length.positive? ? (client.read(content_length) || "") : ""

      if method == "GET" && path == "/"
        write_response(client, "200 OK", "text/html; charset=utf-8", render_page)
      elsif method == "GET" && path == "/_cardigan/stream"
        handle_stream(client, query_str.to_s)
      elsif method == "POST" && path == "/_cardigan/event"
        write_response(client, "200 OK", "application/json", handle_event(body))
      else
        write_response(client, "404 Not Found", "text/plain", "Not Found")
      end
    ensure
      client.close unless client.closed?
    end

    #: (TCPSocket, String) -> void
    def handle_stream(client, query_str)
      session_id = query_str.split("&").filter_map do |pair|
        k, v = pair.split("=", 2)
        v if k == "session_id"
      end.first.to_s

      session = @sessions[session_id]
      unless session
        write_response(client, "404 Not Found", "text/plain", "Unknown session")
        return
      end

      client.write(
        "HTTP/1.1 200 OK\r\n" \
        "Content-Type: text/event-stream\r\n" \
        "Cache-Control: no-cache\r\n" \
        "Connection: keep-alive\r\n\r\n"
      )
      client.flush

      queue = Thread::Queue.new
      listener = session.subscribe { |patches| queue.push(patches) }

      ticker = Thread.new do
        loop do
          sleep 1
          session.refresh
        end
      end

      loop do
        patches = queue.pop
        break unless patches.is_a?(Array)

        client.write(Cardigan::SSE.format_patches(session.id, patches))
        client.flush
      end
    rescue IOError, Errno::EPIPE, Errno::ECONNRESET
      nil
    ensure
      ticker&.kill
      session.unsubscribe(listener) if listener
    end

    #: (TCPSocket) -> Hash[String, String]
    def read_headers(client)
      headers = {} #: Hash[String, String]
      while (line = client.gets)
        break if ["\r\n", "\n"].include?(line)

        k, v = line.split(":", 2)
        headers[k.downcase.strip] = v.strip if k && v
      end
      headers
    end

    #: () -> String
    def render_page
      counter_session = Cardigan::Session.new { counter_island }
      search_session = Cardigan::Session.new { user_search_island }
      clock_session = Cardigan::Session.new { server_clock_island }
      @sessions[counter_session.id] = counter_session
      @sessions[search_session.id] = search_session
      @sessions[clock_session.id] = clock_session

      page = html(lang: "en") {
        head {
          meta(charset: "utf-8")
          title("Cardigan Live Islands Demo")
          style(raw(STYLES))
        }
        body {
          div(class: "container") {
            h1("Cardigan Live Islands")
            p("Pure Ruby server-driven UI — clicks via POST, live clock via SSE.", class: "subtitle")

            div(class: "grid") {
              raw(counter_session.mount.to_html)
              raw(clock_session.mount.to_html)
              raw(search_session.mount.to_html)
            }

            div(class: "inspector") {
              h3("Last Cardigan::Diff Patch Payload")
              pre("[]").id("patch-log")
            }
          }
          script(raw(Cardigan::ClientJS::SOURCE))
          script(raw(INSPECTOR_JS))
        }
      }

      "<!DOCTYPE html>#{page.to_html}"
    end

    #: (String) -> String
    def handle_event(body)
      data = JSON.parse(body)
      session = @sessions[data["session_id"].to_s]
      return JSON.generate({ patches: [] }) unless session

      event = Cardigan::Event.new(
        type: data["type"].to_s,
        value: data["value"].to_s,
        checked: data["checked"] == true
      )
      patches = session.dispatch(data["event_id"].to_s, event).map(&:to_h)
      JSON.generate({ patches: patches })
    end

    #: (TCPSocket, String, String, String) -> void
    def write_response(client, status, content_type, body)
      client.write(
        "HTTP/1.1 #{status}\r\n" \
        "Content-Type: #{content_type}\r\n" \
        "Content-Length: #{body.bytesize}\r\n" \
        "Connection: close\r\n\r\n" \
        "#{body}"
      )
    end
  end
end

LiveSample::Server.new.start if $PROGRAM_NAME == __FILE__
