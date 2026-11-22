# frozen_string_literal: true

require "active_record"
require "fileutils"

module TwitterSample
  DB_PATH = File.expand_path("db/twitter.sqlite3", __dir__)

  class User < ActiveRecord::Base
    has_many :posts, dependent: :destroy
    has_many :likes, dependent: :destroy

    validates :handle, presence: true, uniqueness: true
    validates :name, presence: true

    def initials
      name.split.map { |part| part[0] }.join.upcase[0, 2]
    end
  end

  class Post < ActiveRecord::Base
    belongs_to :user
    belongs_to :parent, class_name: "TwitterSample::Post", optional: true
    has_many :replies, class_name: "TwitterSample::Post", foreign_key: :parent_id, dependent: :destroy
    has_many :likes, dependent: :destroy

    validates :body, presence: true, length: { maximum: 280 }

    scope :top_level, -> { where(parent_id: nil) }
    scope :recent, -> { order(created_at: :desc, id: :desc) }

    def liked_by?(user)
      likes.exists?(user_id: user.id)
    end

    def toggle_like!(user)
      existing = likes.find_by(user_id: user.id)
      if existing
        existing.destroy!
        decrement!(:likes_count)
      else
        likes.create!(user: user)
        increment!(:likes_count)
      end
      reload
    end
  end

  class Like < ActiveRecord::Base
    belongs_to :user
    belongs_to :post

    validates :user_id, uniqueness: { scope: :post_id }
  end

  module Database
    def self.setup!
      FileUtils.mkdir_p(File.dirname(DB_PATH))
      migrate!
      seed! if User.count.zero?
    end

    def self.migrate!
      conn = ActiveRecord::Base.connection

      unless conn.table_exists?(:users)
        conn.create_table(:users) do |t|
          t.string :handle, null: false
          t.string :name, null: false
          t.string :bio, default: "", null: false
          t.string :avatar_color, default: "#0284c7", null: false
          t.timestamps
        end
        conn.add_index(:users, :handle, unique: true)
      end

      unless conn.table_exists?(:posts)
        conn.create_table(:posts) do |t|
          t.references :user, null: false, foreign_key: true
          t.integer :parent_id
          t.text :body, null: false
          t.integer :likes_count, default: 0, null: false
          t.timestamps
        end
        conn.add_index(:posts, :parent_id)
        conn.add_index(:posts, :created_at)
      end

      return if conn.table_exists?(:likes)

      conn.create_table(:likes) do |t|
        t.references :user, null: false, foreign_key: true
        t.references :post, null: false, foreign_key: true
        t.timestamps
      end
      conn.add_index(:likes, %i[user_id post_id], unique: true)
    end

    def self.seed!
      you = User.create!(
        handle: "daniel",
        name: "Daniel Yaren",
        bio: "Building Cardigan — pure-Ruby UI with Sorbet & live islands.",
        avatar_color: "#b45309"
      )
      matz = User.create!(
        handle: "yukihiro_matz",
        name: "Yukihiro Matsumoto",
        bio: "Ruby creator. Focused on programmer happiness.",
        avatar_color: "#dc2626"
      )
      sorbet = User.create!(
        handle: "sorbet_ruby",
        name: "Sorbet",
        bio: "A fast, powerful type checker designed for Ruby.",
        avatar_color: "#2563eb"
      )
      rails = User.create!(
        handle: "rails",
        name: "Ruby on Rails",
        bio: "Compress the complexity of modern web apps.",
        avatar_color: "#059669"
      )

      p1 = Post.create!(
        user: you,
        body: "Just wired up Cardigan::StyleSheet + ActiveRecord + SQLite in Rails 8. Zero JS build step, live DOM patches on every post and like!",
        created_at: 45.minutes.ago
      )
      p2 = Post.create!(
        user: sorbet,
        body: "Typed CSS constants (`CardStyles::ROOT`) with zero metaprogramming or RBI generation? Now that's # typed: strict done right.",
        created_at: 2.hours.ago
      )
      p3 = Post.create!(
        user: rails,
        body: "Rails 8 + SQLite3 + Puma makes single-server apps ridiculously fast. Mounting a Cardigan::App at `/` takes one line in routes.",
        created_at: 4.hours.ago
      )
      p4 = Post.create!(
        user: matz,
        body: "Nice to see Ruby UI frameworks exploring pure-Ruby component trees instead of fighting template parsers.",
        created_at: 6.hours.ago
      )

      Post.create!(
        user: sorbet,
        parent: p1,
        body: "And every component prop + style constant is statically checked!",
        created_at: 30.minutes.ago
      )
      Post.create!(
        user: rails,
        parent: p1,
        body: "Try replying right here — it saves straight to SQLite and patches the thread live.",
        created_at: 18.minutes.ago
      )

      [p1, p2, p3, p4].each { |post| post.toggle_like!(matz) }
      p1.toggle_like!(sorbet)
      p1.toggle_like!(rails)
      p2.toggle_like!(you)
    end

    def self.current_user
      User.find_by!(handle: "daniel")
    end
  end
end
