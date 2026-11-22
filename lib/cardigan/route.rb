# typed: strict
# frozen_string_literal: true

module Cardigan
  class NotFoundError < StandardError
  end

  class Route
    #: Symbol
    attr_reader :kind

    #: String
    attr_reader :pattern

    #: Array[String]
    attr_reader :segments

    #: Cardigan::RouteModule
    attr_reader :target_module

    #: Array[Cardigan::RouteModule]
    attr_reader :layouts

    #: Cardigan::RouteModule?
    attr_reader :loading_module

    #: Cardigan::RouteModule?
    attr_reader :error_module

    #: Cardigan::RouteModule?
    attr_reader :not_found_module

    #: Integer
    attr_reader :priority_rank

    #: (
    #|   kind: Symbol,
    #|   pattern: String,
    #|   segments: Array[String],
    #|   target_module: Cardigan::RouteModule,
    #|   layouts: Array[Cardigan::RouteModule],
    #|   ?loading_module: Cardigan::RouteModule?,
    #|   ?error_module: Cardigan::RouteModule?,
    #|   ?not_found_module: Cardigan::RouteModule?
    #| ) -> void
    def initialize(
      kind:,
      pattern:,
      segments:,
      target_module:,
      layouts:,
      loading_module: nil,
      error_module: nil,
      not_found_module: nil
    )
      @kind = kind #: Symbol
      @pattern = pattern #: String
      @segments = segments #: Array[String]
      @target_module = target_module #: Cardigan::RouteModule
      @layouts = layouts #: Array[Cardigan::RouteModule]
      @loading_module = loading_module #: Cardigan::RouteModule?
      @error_module = error_module #: Cardigan::RouteModule?
      @not_found_module = not_found_module #: Cardigan::RouteModule?
      @priority_rank = compute_priority_rank(segments) #: Integer
    end

    #: (Array[String]) -> Hash[Symbol, Cardigan::RouteParam]?
    def match_segments(request_segments)
      params = {} #: Hash[Symbol, Cardigan::RouteParam]

      @segments.each_with_index do |seg, idx|
        if optional_catch_all?(seg)
          name = seg[5..-3]
          return nil unless name

          params[name.to_sym] = request_segments[idx..] || []
          return params
        elsif catch_all?(seg)
          name = seg[4..-2]
          rest = request_segments[idx..]
          return nil if name.nil? || rest.nil? || rest.empty?

          params[name.to_sym] = rest
          return params
        elsif dynamic_segment?(seg)
          req_seg = request_segments[idx]
          name = seg[1..-2]
          return nil if req_seg.nil? || name.nil?

          params[name.to_sym] = req_seg
        else
          return nil unless request_segments[idx] == seg
        end
      end

      return nil unless request_segments.length == @segments.length

      params
    end

    private

    #: (String) -> bool
    def dynamic_segment?(seg)
      seg.start_with?("[") && seg.end_with?("]") && !catch_all?(seg) && !optional_catch_all?(seg)
    end

    #: (String) -> bool
    def catch_all?(seg)
      seg.start_with?("[...") && seg.end_with?("]") && !optional_catch_all?(seg)
    end

    #: (String) -> bool
    def optional_catch_all?(seg)
      seg.start_with?("[[...") && seg.end_with?("]]")
    end

    # Lower rank = higher match priority:
    # 0 = static, 1 = dynamic [id], 2 = catch-all [...slug], 3 = optional catch-all [[...slug]]
    #: (Array[String]) -> Integer
    def compute_priority_rank(segs)
      return 3 if segs.any? { |s| optional_catch_all?(s) }
      return 2 if segs.any? { |s| catch_all?(s) }
      return 1 if segs.any? { |s| dynamic_segment?(s) }

      0
    end
  end

  class RouteMatch
    #: Cardigan::Route
    attr_reader :route

    #: Hash[Symbol, Cardigan::RouteParam]
    attr_reader :params

    #: Hash[String, String]
    attr_reader :search_params

    #: (route: Cardigan::Route, params: Hash[Symbol, Cardigan::RouteParam], ?search_params: Hash[String, String]) -> void
    def initialize(route:, params:, search_params: {})
      @route = route #: Cardigan::Route
      @params = params #: Hash[Symbol, Cardigan::RouteParam]
      @search_params = search_params #: Hash[String, String]
    end
  end
end
