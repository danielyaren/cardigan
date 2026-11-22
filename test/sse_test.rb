# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/cardigan"

class SSETest < Minitest::Test
  include Cardigan::HTML::DSL
  include Cardigan::Interactive

  #: () -> void
  def test_format_patches_produces_valid_sse_frame
    patches = [Cardigan::Patch.new(:set_text, [0, 0], text: "12:00:01")]
    frame = Cardigan::SSE.format_patches("clock-1", patches)

    assert_includes frame, "event: patches\n"
    assert_includes frame, 'data: {"session_id":"clock-1","patches":[{"op":"set_text","path":[0,0],"text":"12:00:01"}]}'
    assert frame.end_with?("\n\n")
  end

  #: () -> void
  def test_session_refresh_broadcasts_patches_to_subscribers
    ticks = 0
    session = Cardigan::Session.new(id: "clock-1") {
      div(class: "clock") {
        h2("Tick: #{ticks}")
      }
    }
    session.mount

    received = [] #: Array[Array[Hash[Symbol, untyped]]]
    listener = session.subscribe { |patches| received << patches.map(&:to_h) }

    session.refresh { ticks += 1 }
    session.refresh # no change -> should not broadcast
    session.unsubscribe(listener)
    session.refresh { ticks += 1 } # unsubscribed -> should not receive

    assert_equal 1, received.length
    assert_equal [{ op: "set_text", path: [0, 0], text: "Tick: 1" }], received.first
  end
end
