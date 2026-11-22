# frozen_string_literal: true

require "json"
require "rails"
require "action_controller/railtie"
require_relative "../../lib/cardigan"

module RailsSample
  SESSIONS = {}

  def self.mount_island(&renderer)
    session = Cardigan::Session.new(&renderer)
    SESSIONS[session.id] = session
    session.mount
  end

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
      post "/_cardigan/event", to: "rails_sample/events#create"

      router = Cardigan::Router.new(
        root: File.expand_path("pages", __dir__),
        namespace: RailsSample::Pages
      )
      mount router => "/"
    end
  end

  class ApiController < ActionController::API
    def health
      render json: { status: "ok", framework: "Rails #{Rails.version} + Cardigan" }
    end
  end

  class EventsController < ActionController::API
    def create
      data = JSON.parse(request.raw_post)
      session = SESSIONS[data["session_id"].to_s]
      return render(json: { patches: [] }) unless session

      event = Cardigan::Event.new(
        type: data["type"].to_s,
        value: data["value"].to_s,
        checked: data["checked"] == true
      )
      patches = session.dispatch(data["event_id"].to_s, event).map(&:to_h)
      render json: { patches: patches }
    end
  end

  module Pages
  end
end

RailsSample::Application.initialize!
