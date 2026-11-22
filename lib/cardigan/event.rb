# typed: strict
# frozen_string_literal: true

module Cardigan
  class Event
    #: String
    attr_reader :type

    #: String
    attr_reader :value

    #: bool
    attr_reader :checked

    #: (type: String, ?value: String, ?checked: bool) -> void
    def initialize(type:, value: "", checked: false)
      @type = type #: String
      @value = value #: String
      @checked = checked #: bool
    end
  end
end
