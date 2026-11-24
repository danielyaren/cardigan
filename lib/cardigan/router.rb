# typed: strict
# frozen_string_literal: true

require "json"
require "uri"

module Cardigan
  class Router
    #: Array[Cardigan::Route]
    attr_reader :routes

    #: (root: String, namespace: Cardigan::RouteModule, ?reloadable: bool) -> void
    def initialize(root:, namespace:, reloadable: false)
      @root = File.expand_path(root) #: String
      @namespace = namespace #: Cardigan::RouteModule
      @reloadable = reloadable #: bool
      @routes = [] #: Array[Cardigan::Route]
      @root_not_found = nil #: Cardigan::RouteModule?
      @file_mtimes = {} #: Hash[String, Time]
      @reload_mutex = Mutex.new #: Mutex
      load_routes!
    end

    # Reloads any modified/added route files and rebuilds the route table when
    # `reloadable: true` (useful in development / Rails non-eager-load mode).
    #
    #: () -> bool
    def reload!
      @reload_mutex.synchronize do
        current_files = scan_route_files
        return false if current_files == @file_mtimes

        current_files.each do |file, mtime|
          Kernel.load(file) if @file_mtimes[file] != mtime
        end
        @file_mtimes = current_files
        rebuild_route_table!
        true
      end
    end

    #: (String, ?query_string: String?) -> Cardigan::RouteMatch?
    def match(path, query_string: nil)
      reload! if @reloadable
      clean_path, inline_query = path.split("?", 2)
      req_segments = clean_path.to_s.split("/").reject(&:empty?)
      parsed_query = parse_query(query_string || inline_query)

      @routes.each do |route|
        params = route.match_segments(req_segments)
        return Cardigan::RouteMatch.new(route: route, params: params, search_params: parsed_query) if params
      end
      nil
    end

    #: (String, ?query_string: String?, ?suspense_mount: (^(Cardigan::Element, ^() -> Cardigan::Element) -> Cardigan::Element)?) -> [Integer, String]
    def render_path(path, query_string: nil, suspense_mount: nil)
      matched = match(path, query_string: query_string)
      return [404, render_not_found(path, @root_not_found)] unless matched

      route = matched.route
      render_page_route(route, matched, path, suspense_mount: suspense_mount)
    end

    # Standard Rack interface: mount directly in Rails (`mount router => "/"`) or Rack.
    #
    #: (Hash[String, untyped], ?suspense_mount: (^(Cardigan::Element, ^() -> Cardigan::Element) -> Cardigan::Element)?) -> [Integer, Hash[String, String], Array[String]]
    def call(env, suspense_mount: nil)
      raw_path = env["PATH_INFO"].to_s
      path = raw_path.empty? ? "/" : raw_path
      query = env["QUERY_STRING"].to_s
      method = (env["REQUEST_METHOD"] || "GET").to_s.upcase

      matched = match(path, query_string: query.empty? ? nil : query)
      unless matched
        return [404, { "content-type" => "text/html; charset=utf-8" }, [render_not_found(path, @root_not_found)]]
      end

      if matched.route.kind == :api
        handle_api_route(matched, method, env)
      else
        status, html = render_page_route(matched.route, matched, path, suspense_mount: suspense_mount)
        [status, { "content-type" => "text/html; charset=utf-8" }, [html]]
      end
    end

    private

    #: () -> void
    def load_routes!
      @file_mtimes = scan_route_files
      @file_mtimes.each_key { |file| require file }
      rebuild_route_table!
    end

    #: () -> Hash[String, Time]
    def scan_route_files
      mtimes = {} #: Hash[String, Time]
      Dir.glob(File.join(@root, "**", "*.rb")).each do |file|
        mtimes[file] = File.mtime(file)
      end
      mtimes
    end

    #: () -> void
    def rebuild_route_table!
      not_found_file = File.join(@root, "not_found.rb")
      @root_not_found = File.exist?(not_found_file) ? resolve_module([], "NotFound") : nil

      built = [] #: Array[Cardigan::Route]

      Dir.glob(File.join(@root, "**", "page.rb")).each do |file|
        route = build_route(file, kind: :page, leaf: "Page")
        built << route if route
      end

      Dir.glob(File.join(@root, "**", "route.rb")).each do |file|
        route = build_route(file, kind: :api, leaf: "Route")
        built << route if route
      end

      @routes = built.sort_by { |r| [r.priority_rank, r.segments.length, r.pattern] }
    end

    #: (String, kind: Symbol, leaf: String) -> Cardigan::Route?
    def build_route(file, kind:, leaf:)
      rel_dir = File.dirname(file).delete_prefix(@root).sub(%r{\A/}, "")
      fs_segments = rel_dir.empty? ? [] : rel_dir.split("/")

      # Private folders (`_components/`, `_helpers/`) are ignored by routing.
      return nil if fs_segments.any? { |s| s.start_with?("_") }

      # Route groups (`(marketing)/`) organize layouts without appearing in the URL.
      url_segments = fs_segments.reject { |s| route_group?(s) }
      pattern = url_segments.empty? ? "/" : "/#{url_segments.join("/")}"

      Cardigan::Route.new(
        kind: kind,
        pattern: pattern,
        segments: url_segments,
        target_module: resolve_module(fs_segments, leaf),
        layouts: kind == :page ? collect_layouts(fs_segments) : [],
        loading_module: kind == :page ? find_nearest(fs_segments, "loading.rb", "Loading") : nil,
        error_module: kind == :page ? find_nearest(fs_segments, "error.rb", "Error") : nil,
        not_found_module: kind == :page ? find_nearest(fs_segments, "not_found.rb", "NotFound") : nil
      )
    end

    #: (Cardigan::Route, Cardigan::RouteMatch, String, ?suspense_mount: (^(Cardigan::Element, ^() -> Cardigan::Element) -> Cardigan::Element)?) -> [Integer, String]
    def render_page_route(route, matched, path, suspense_mount: nil)
      element, collected_css = Cardigan::RenderContext.collect_styles do
        render_with_layouts(route.layouts) do
          render_page_with_boundaries(route, matched, suspense_mount: suspense_mount)
        end
      end
      Cardigan::StyleSheet.inject_into_head(element, collected_css)
      [200, "<!DOCTYPE html>#{element.to_html}"]
    rescue Cardigan::NotFoundError
      [404, render_not_found(path, route.not_found_module || @root_not_found)]
    rescue StandardError => e
      err_mod = route.error_module
      raise unless err_mod

      err_el = render_with_layouts(route.layouts) do
        invoke_smart(err_mod, :error, { error: e })
      end
      [500, "<!DOCTYPE html>#{err_el.to_html}"]
    end

    #: (Cardigan::Route, Cardigan::RouteMatch, ?suspense_mount: (^(Cardigan::Element, ^() -> Cardigan::Element) -> Cardigan::Element)?) -> Cardigan::Element
    def render_page_with_boundaries(route, matched, suspense_mount: nil)
      loader = lambda do
        kwargs = matched.params.merge(search_params: matched.search_params)
        invoke_smart(route.target_module, :page, kwargs)
      end

      loading_mod = route.loading_module
      if loading_mod && suspense_mount
        fallback = invoke_smart(loading_mod, :loading, {})
        mounted = suspense_mount.call(fallback, loader)
        Cardigan::RenderContext.current_parent&.append_child(mounted)
        mounted
      else
        loader.call
      end
    end

    #: (Cardigan::RouteMatch, String, Hash[String, untyped]) -> [Integer, Hash[String, String], Array[String]]
    def handle_api_route(matched, method, env)
      host = Object.new
      host.extend(matched.route.target_module)
      verb_sym = method.downcase.to_sym

      return [405, { "content-type" => "text/plain" }, ["Method Not Allowed"]] unless host.respond_to?(verb_sym)

      input = env["rack.input"]
      body_str = input ? input.read.to_s : ""
      kwargs = matched.params.merge(search_params: matched.search_params, body: body_str)
      result = call_with_accepted_kwargs(host, verb_sym, kwargs)

      normalize_api_response(result)
    end

    #: (untyped) -> [Integer, Hash[String, String], Array[String]]
    def normalize_api_response(result)
      if result.is_a?(Array) && result.length == 3 && result[0].is_a?(Integer) && result[1].is_a?(Hash)
        body_part = result[2]
        body_arr = body_part.is_a?(Array) ? body_part.map(&:to_s) : [body_part.to_s]
        return [result[0], result[1], body_arr]
      end

      if result.is_a?(Hash) || result.is_a?(Array)
        return [200, { "content-type" => "application/json" }, [JSON.generate(result)]]
      end

      [200, { "content-type" => "text/plain; charset=utf-8" }, [result.to_s]]
    end

    #: (Array[String]) -> Array[Cardigan::RouteModule]
    def collect_layouts(fs_segments)
      layouts = [] #: Array[Cardigan::RouteModule]
      (0..fs_segments.length).each do |depth|
        prefix = fs_segments.first(depth)
        layout_file = File.join([@root] + prefix + ["layout.rb"])
        layouts << resolve_module(prefix, "Layout") if File.exist?(layout_file)
      end
      layouts
    end

    #: (Array[String], String, String) -> Cardigan::RouteModule?
    def find_nearest(fs_segments, filename, const_name)
      fs_segments.length.downto(0) do |depth|
        prefix = fs_segments.first(depth)
        candidate = File.join([@root] + prefix + [filename])
        return resolve_module(prefix, const_name) if File.exist?(candidate)
      end
      nil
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

    #: (String) -> bool
    def route_group?(segment)
      segment.start_with?("(") && segment.end_with?(")")
    end

    #: (String) -> String
    def segment_to_const(segment)
      clean = segment
        .gsub(/\A\[\[\.\.\.(.+)\]\]\z/, '\1')
        .gsub(/\A\[\.\.\.(.+)\]\z/, '\1')
        .gsub(/\A\[(.+)\]\z/, '\1')
        .gsub(/\A\((.+)\)\z/, '\1')
      clean.split(/[_-]/).map(&:capitalize).join
    end

    #: (String?) -> Hash[String, String]
    def parse_query(query)
      return {} if query.nil? || query.empty?

      result = {} #: Hash[String, String]
      URI.decode_www_form(query).each do |k, v|
        result[k] = v
      end
      result
    end

    #: (Array[Cardigan::RouteModule]) { () -> Cardigan::Element } -> Cardigan::Element
    def render_with_layouts(layouts, &page_block)
      return page_block.call if layouts.empty?

      current = layouts.first
      rest = layouts[1..] || []
      return page_block.call unless current

      invoke_with_block(current, :layout) { render_with_layouts(rest, &page_block) }
    end

    #: (Cardigan::RouteModule, Symbol) { () -> Cardigan::Element } -> Cardigan::Element
    def invoke_with_block(mod, method_name, &blk)
      host = Object.new
      host.extend(mod)
      host.public_send(method_name, &blk)
    end

    #: (Cardigan::RouteModule, Symbol, Hash[Symbol, untyped]) -> Cardigan::Element
    def invoke_smart(mod, method_name, available_kwargs)
      host = Object.new
      host.extend(mod)
      call_with_accepted_kwargs(host, method_name, available_kwargs)
    end

    #: (Object, Symbol, Hash[Symbol, untyped]) -> untyped
    def call_with_accepted_kwargs(host, method_name, available_kwargs)
      params_spec = host.method(method_name).parameters
      accepts_keyrest = params_spec.any? { |type, _| type == :keyrest }
      accepted_keys = params_spec.filter_map do |type, name|
        name if %i[key keyreq].include?(type)
      end

      filtered = if accepts_keyrest
                   available_kwargs
                 else
                   available_kwargs.select { |k, _| accepted_keys.include?(k) } # rubocop:disable Style/HashSlice
                 end

      if filtered.empty?
        host.public_send(method_name)
      else
        host.public_send(method_name, **filtered)
      end
    end

    #: (String, Cardigan::RouteModule?) -> String
    def render_not_found(path, not_found_mod)
      return "<!DOCTYPE html><h1>404 Not Found</h1>" unless not_found_mod

      root_layouts = collect_layouts([])
      element = render_with_layouts(root_layouts) do
        invoke_smart(not_found_mod, :not_found, { path: path })
      end
      "<!DOCTYPE html>#{element.to_html}"
    end
  end
end
