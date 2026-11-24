# typed: strict
# frozen_string_literal: true

require "json"

module Cardigan
  module SSE
    #: (String, Array[Cardigan::Patch], ?css: String) -> String
    def self.format_patches(session_id, patches, css: "")
      body = { session_id: session_id, patches: patches.map(&:to_h) } #: Hash[Symbol, untyped]
      body[:css] = css unless css.empty?
      payload = JSON.generate(body)
      "event: patches\ndata: #{payload}\n\n"
    end

    #: (String) -> String
    def self.done(session_id)
      payload = JSON.generate({ session_id: session_id })
      "event: done\ndata: #{payload}\n\n"
    end

    #: () -> String
    def self.heartbeat
      ": heartbeat\n\n"
    end
  end
end
