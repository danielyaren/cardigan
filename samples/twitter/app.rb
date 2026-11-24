# frozen_string_literal: true

require "rails"
require "action_controller/railtie"
require "active_record/railtie"
require_relative "../../lib/cardigan/rails"
require_relative "models"
require_relative "styles"
require_relative "ui"

module TwitterSample
  module Pages
  end

  CARDIGAN = Cardigan::Rails.app(
    root: File.expand_path("pages", __dir__),
    namespace: TwitterSample::Pages
  )

  class Application < Rails::Application
    config.root = __dir__
    config.eager_load = false
    config.consider_all_requests_local = true
    config.secret_key_base = "cardigan_twitter_sample_secret_key_base_0123456789"
    config.hosts.clear
    config.logger = Logger.new($stdout)
    config.log_level = :info

    routes.append do
      get "/api/posts", to: "twitter_sample/api#posts"
      mount CARDIGAN => "/"
    end
  end

  class ApiController < ActionController::API
    def posts
      records = Post.top_level.recent.includes(:user).limit(20).map do |post|
        {
          id: post.id,
          author: post.user.handle,
          body: post.body,
          likes_count: post.likes_count,
          created_at: post.created_at.iso8601
        }
      end
      render json: { posts: records, total: Post.top_level.count }
    end
  end
end

FileUtils.mkdir_p(File.expand_path("db", __dir__))
TwitterSample::Application.initialize!
TwitterSample::Database.setup!
