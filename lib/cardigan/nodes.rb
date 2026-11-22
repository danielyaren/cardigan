# typed: strict
# frozen_string_literal: true

require "cgi/escape"

module Cardigan
  class Text
    #: String
    attr_reader :content

    #: Cardigan::Element?
    attr_accessor :parent

    #: (String) -> void
    def initialize(content)
      @content = content #: String
      @parent = nil #: Cardigan::Element?
    end

    #: () -> self
    def detach!
      prev = @parent
      if prev
        prev.children.delete_if { |c| c.equal?(self) }
        @parent = nil
      end
      self
    end

    #: () -> String
    def to_html
      CGI.escapeHTML(@content)
    end
  end

  class Raw
    #: String
    attr_reader :html

    #: Cardigan::Element?
    attr_accessor :parent

    #: (String) -> void
    def initialize(html)
      @html = html #: String
      @parent = nil #: Cardigan::Element?
    end

    #: () -> self
    def detach!
      prev = @parent
      if prev
        prev.children.delete_if { |c| c.equal?(self) }
        @parent = nil
      end
      self
    end

    #: () -> String
    def to_html
      @html
    end
  end
end
