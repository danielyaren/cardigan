# typed: strict
# frozen_string_literal: true

require "socket"
require_relative "../../lib/cardigan"

module RouterSample
  class DevServer
    #: (?port: Integer) -> void
    def initialize(port: 4568)
      @port = port #: Integer
      app_dir = File.expand_path("app", __dir__)
      @router = Cardigan::Router.new(root: app_dir, namespace: RouterSample) #: Cardigan::Router
    end

    #: () -> void
    def start
      server = TCPServer.new("127.0.0.1", @port)
      puts "Cardigan App Router running at http://127.0.0.1:#{@port}"
      puts "Routes: #{@router.routes.map(&:pattern).join(", ")}"
      loop do
        client = server.accept
        handle_client(client)
      end
    end

    private

    #: (TCPSocket) -> void
    def handle_client(client)
      request_line = client.gets
      return unless request_line

      path = request_line.split[1] || "/"
      status, headers, body_parts = @router.call({ "PATH_INFO" => path })
      body = body_parts.join
      reason = status == 200 ? "OK" : "Not Found"

      client.write(
        "HTTP/1.1 #{status} #{reason}\r\n" \
        "Content-Type: #{headers["content-type"]}\r\n" \
        "Content-Length: #{body.bytesize}\r\n" \
        "Connection: close\r\n\r\n" \
        "#{body}"
      )
    ensure
      client.close
    end
  end
end

RouterSample::DevServer.new.start if $PROGRAM_NAME == __FILE__
