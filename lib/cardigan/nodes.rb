# typed: strict
# frozen_string_literal: true

require "cgi/escape"

module Cardigan
  class Text
    #: String
    attr_reader :content

    #: (String) -> void
    def initialize(content)
      @content = content #: String
    end

    #: () -> String
    def to_html
      CGI.escapeHTML(@content)
    end
  end

  class Raw
    #: String
    attr_reader :html

    #: (String) -> void
    def initialize(html)
      @html = html #: String
    end

    #: () -> String
    def to_html
      @html
    end
  end
end
