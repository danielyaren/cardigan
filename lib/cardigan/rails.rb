# typed: strict
# frozen_string_literal: true

require_relative "../cardigan"

module Cardigan
  module Rails
    class << self
      # Builds a `Cardigan::App` pre-wired for Rails:
      #   - Wraps async Suspense threads in `Rails.application.executor.wrap`
      #     so ActiveRecord connections and reloader locks are managed safely.
      #   - Enables route file hot-reloading automatically when `eager_load` is false.
      #
      #: (
      #|   root: String,
      #|   namespace: Cardigan::RouteModule,
      #|   ?session_ttl: Float,
      #|   ?max_sessions: Integer,
      #|   ?reloadable: bool?,
      #|   ?executor: (^(^() -> void) -> void)?
      #| ) -> Cardigan::App
      def app(
        root:,
        namespace:,
        session_ttl: Cardigan::App::DEFAULT_SESSION_TTL,
        max_sessions: Cardigan::App::DEFAULT_MAX_SESSIONS,
        reloadable: nil,
        executor: nil
      )
        Cardigan::App.new(
          root: root,
          namespace: namespace,
          session_ttl: session_ttl,
          max_sessions: max_sessions,
          reloadable: reloadable.nil? ? default_reloadable? : reloadable,
          executor: executor || default_executor
        )
      end

      #: () -> (^(^() -> void) -> void)?
      def default_executor
        rails_mod = rails_constant
        return nil unless rails_mod

        lambda do |work|
          rails_app = rails_mod.application
          if rails_app.respond_to?(:executor)
            rails_app.executor.wrap { work.call }
          else
            work.call
          end
        end
      end

      #: () -> bool
      def default_reloadable?
        rails_mod = rails_constant
        return false unless rails_mod

        rails_app = rails_mod.application
        return false unless rails_app.respond_to?(:config)

        !rails_app.config.eager_load
      end

      private

      # rubocop:disable Sorbet/ConstantsFromStrings
      #: () -> untyped
      def rails_constant
        Object.const_get(:Rails) if Object.const_defined?(:Rails)
      end
      # rubocop:enable Sorbet/ConstantsFromStrings
    end

    # Include in any Rails controller (`ActionController::Base` or
    # `ActionController::API`) to render Cardigan components directly from
    # controller actions with automatic `StyleSheet` CSS injection and
    # optional `Cardigan::App` island/Suspense binding.
    #
    #   class PostsController < ApplicationController
    #     include Cardigan::HTML::DSL
    #     include Cardigan::Rails::ControllerHelper
    #
    #     def show
    #       render_cardigan { post_page(post: Post.find(params[:id])) }
    #     end
    #   end
    module ControllerHelper
      #: (?Cardigan::Element?, ?status: (Integer | Symbol), ?doctype: bool, ?app: Cardigan::App?) ?{ () -> Cardigan::Element } -> untyped
      def render_cardigan(element = nil, status: :ok, doctype: true, app: nil, &block)
        rendered_html = build_cardigan_html(element, doctype: doctype, app: app, &block)
        render_cardigan_response(rendered_html, status: status)
      end

      private

      #: (Cardigan::Element?, doctype: bool, app: Cardigan::App?) ?{ () -> Cardigan::Element } -> String
      def build_cardigan_html(element, doctype:, app:, &block)
        render_proc = Kernel.lambda do
          Cardigan::RenderContext.collect_styles do
            if block
              block.call
            elsif element
              element
            else
              Kernel.raise ArgumentError, "render_cardigan requires an Element or a block"
            end
          end
        end

        root_el, collected_css = if app
                                   Cardigan::RenderContext.with_app(app, &render_proc)
                                 else
                                   render_proc.call
                                 end

        Cardigan::StyleSheet.inject_into_head(root_el, collected_css)
        doctype ? "<!DOCTYPE html>#{root_el.to_html}" : root_el.to_html
      end

      #: (String, status: (Integer | Symbol)) -> untyped
      def render_cardigan_response(html, status:)
        Object.instance_method(:public_send).bind_call(
          self,
          :render,
          body: html,
          content_type: "text/html; charset=utf-8",
          status: status
        )
      end
    end
  end
end

# rubocop:disable-next Sorbet/ConstantsFromStrings
if Object.const_defined?(:Rails) && Object.const_get(:Rails).const_defined?(:Railtie)
  railtie_base = Object.const_get(:Rails).const_get(:Railtie) #: untyped
  railtie = Class.new(railtie_base) #: untyped
  railtie.initializer("cardigan.action_controller") do
    active_support = Object.const_get(:ActiveSupport)
    active_support.on_load(:action_controller_base) do
      include Cardigan::Rails::ControllerHelper
    end

    active_support.on_load(:action_controller_api) do
      include Cardigan::Rails::ControllerHelper
    end
  end
  Cardigan::Rails.const_set(:Railtie, railtie)
end
