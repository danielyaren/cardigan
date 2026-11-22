# typed: strict
# frozen_string_literal: true

require "json"

module Cardigan
  module SSE
    #: (String, Array[Cardigan::Patch]) -> String
    def self.format_patches(session_id, patches)
      payload = JSON.generate({ session_id: session_id, patches: patches.map(&:to_h) })
      "event: patches\ndata: #{payload}\n\n"
    end

    #: () -> String
    def self.heartbeat
      ": heartbeat\n\n"
    end
  end
end
