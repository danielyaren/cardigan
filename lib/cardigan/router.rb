# typed: strict
# frozen_string_literal: true

module Cardigan
  class Route
    #: String
    attr_reader :pattern

    #: Array[String]
    attr_reader :segments

    #: Cardigan::RouteModule
    attr_reader :page_module

    #: Array[Cardigan::RouteModule]
    attr_reader :layouts

    #: Integer
    attr_reader :dynamic_count

    #: (pattern: String, segments: Array[String], page_module: Cardigan::RouteModule, layouts: Array[Cardigan::RouteModule]) -> void
    def initialize(pattern:, segments:, page_module:, layouts:)
      @pattern = pattern #: String
      @segments = segments #: Array[String]
      @page_module = page_module #: Cardigan::RouteModule
      @layouts = layouts #: Array[Cardigan::RouteModule]
      @dynamic_count = segments.count { |s| s.start_with?("[") && s.end_with?("]") } #: Integer
    end

    #: (Array[String]) -> Hash[Symbol, String]?
    def match_segments(request_segments)
      return nil unless request_segments.length == @segments.length

      params = {} #: Hash[Symbol, String]
      @segments.each_with_index do |seg, idx|
        req_seg = request_segments[idx]
        return nil unless req_seg

        if seg.start_with?("[") && seg.end_with?("]")
          param_name = seg[1..-2]
          return nil unless param_name

          params[param_name.to_sym] = req_seg
        elsif seg != req_seg
          return nil
        end
      end

      params
    end
  end

  class RouteMatch
    #: Cardigan::Route
    attr_reader :route

    #: Hash[Symbol, String]
    attr_reader :params

    #: (route: Cardigan::Route, params: Hash[Symbol, String]) -> void
    def initialize(route:, params:)
      @route = route #: Cardigan::Route
      @params = params #: Hash[Symbol, String]
    end
  end

  class Router
    #: Array[Cardigan::Route]
    attr_reader :routes

    #: (root: String, namespace: Cardigan::RouteModule) -> void
    def initialize(root:, namespace:)
      @root = File.expand_path(root) #: String
      @namespace = namespace #: Cardigan::RouteModule
      @routes = [] #: Array[Cardigan::Route]
      @not_found_module = nil #: Cardigan::RouteModule?
      load_routes!
    end

    #: (String) -> Cardigan::RouteMatch?
    def match(path)
      req_segments = split_path(path)
      @routes.each do |route|
        params = route.match_segments(req_segments)
        return Cardigan::RouteMatch.new(route: route, params: params) if params
      end
      nil
    end

    #: (String) -> [Integer, String]
    def render_path(path)
      matched = match(path)
      return [404, render_not_found(path)] unless matched

      element = render_with_layouts(matched.route.layouts) do
        invoke_page(matched.route.page_module, matched.params)
      end

      [200, "<!DOCTYPE html>#{element.to_html}"]
    end

    # Standard Rack interface: mount directly in Rails (`mount router => "/"`) or Rack.
    #
    #: (Hash[String, untyped]) -> [Integer, Hash[String, String], Array[String]]
    def call(env)
      path = env["PATH_INFO"].to_s
      status, html = render_path(path.empty? ? "/" : path)
      [status, { "content-type" => "text/html; charset=utf-8" }, [html]]
    end

    private

    #: () -> void
    def load_routes!
      Dir.glob(File.join(@root, "**", "*.rb")).each do |file|
        require file
      end

      not_found_file = File.join(@root, "not_found.rb")
      @not_found_module = resolve_module([], "NotFound") if File.exist?(not_found_file)

      page_files = Dir.glob(File.join(@root, "**", "page.rb"))
      built = page_files.map { |file| build_route(file) }

      # Static routes take precedence over dynamic `[param]` routes.
      @routes = built.sort_by { |r| [r.dynamic_count, r.segments.length, r.pattern] }
    end

    #: (String) -> Cardigan::Route
    def build_route(file)
      rel_dir = File.dirname(file).delete_prefix(@root).sub(%r{\A/}, "")
      segments = rel_dir.empty? ? [] : rel_dir.split("/")
      pattern = segments.empty? ? "/" : "/#{segments.join("/")}"

      page_mod = resolve_module(segments, "Page")
      layouts = collect_layouts(segments)

      Cardigan::Route.new(
        pattern: pattern,
        segments: segments,
        page_module: page_mod,
        layouts: layouts
      )
    end

    #: (Array[String]) -> Array[Cardigan::RouteModule]
    def collect_layouts(segments)
      layouts = [] #: Array[Cardigan::RouteModule]
      (0..segments.length).each do |depth|
        prefix = segments.first(depth)
        parts = [@root] + prefix + ["layout.rb"]
        layout_file = File.join(parts)
        layouts << resolve_module(prefix, "Layout") if File.exist?(layout_file)
      end
      layouts
    end

    # rubocop:disable Sorbet/ConstantsFromStrings
    #: (Array[String], String) -> Cardigan::RouteModule
    def resolve_module(segments, leaf)
      mod = @namespace #: Cardigan::RouteModule
      segments.each do |seg|
        const_name = segment_to_const(seg)
        resolved = mod.const_get(const_name)
        raise TypeError, "Expected #{const_name} to be a Module" unless resolved.is_a?(Module)

        mod = resolved
      end
      leaf_mod = mod.const_get(leaf)
      raise TypeError, "Expected #{leaf} to be a Module" unless leaf_mod.is_a?(Module)

      leaf_mod
    end
    # rubocop:enable Sorbet/ConstantsFromStrings

    #: (String) -> String
    def segment_to_const(segment)
      clean = segment.gsub(/\A\[(.+)\]\z/, '\1')
      clean.split(/[_-]/).map(&:capitalize).join
    end

    #: (String) -> Array[String]
    def split_path(path)
      clean = path.split("?").first.to_s
      clean.split("/").reject(&:empty?)
    end

    #: (Array[Cardigan::RouteModule]) { () -> Cardigan::Element } -> Cardigan::Element
    def render_with_layouts(layouts, &page_block)
      return page_block.call if layouts.empty?

      current = layouts.first
      rest = layouts[1..] || []
      return page_block.call unless current

      invoke(current, :Layout) { render_with_layouts(rest, &page_block) }
    end

    #: (Cardigan::RouteModule, Hash[Symbol, String]) -> Cardigan::Element
    def invoke_page(page_mod, params)
      invoke(page_mod, :Page, **params)
    end

    #: (String) -> String
    def render_not_found(path)
      not_found = @not_found_module
      return "<!DOCTYPE html><h1>404 Not Found</h1>" unless not_found

      root_layouts = collect_layouts([])
      element = render_with_layouts(root_layouts) do
        invoke(not_found, :NotFound, path: path)
      end
      "<!DOCTYPE html>#{element.to_html}"
    end

    #: (Cardigan::RouteModule, Symbol, **untyped) ?{ () -> untyped } -> Cardigan::Element
    def invoke(mod, method_name, **kwargs, &block)
      host = Object.new
      host.extend(mod)
      if kwargs.empty?
        host.public_send(method_name, &block)
      else
        host.public_send(method_name, **kwargs, &block)
      end
    end
  end
end
