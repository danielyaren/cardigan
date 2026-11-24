# frozen_string_literal: true

require "rails"
require "action_controller/railtie"
require_relative "../../lib/cardigan/rails"

module RailsSample
  module Pages
  end

  CARDIGAN = Cardigan::Rails.app(
    root: File.expand_path("pages", __dir__),
    namespace: RailsSample::Pages
  )

  class Application < Rails::Application
    config.root = __dir__
    config.eager_load = false
    config.consider_all_requests_local = true
    config.secret_key_base = "cardigan_rails_sample_secret_key_base_0123456789"
    config.hosts.clear
    config.logger = Logger.new($stdout)
    config.log_level = :info

    routes.append do
      get "/api/health", to: "rails_sample/api#health"
      mount CARDIGAN => "/"
    end
  end

  class ApiController < ActionController::API
    def health
      render json: { status: "ok", framework: "Rails #{Rails.version} + Cardigan" }
    end
  end
end

RailsSample::Application.initialize!
