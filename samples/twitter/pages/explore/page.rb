# frozen_string_literal: true

module TwitterSample
  module Pages
    module Explore
      module Page
        include Cardigan::HTML::DSL
        include Cardigan::Interactive
        include TwitterSample::UI

        def explore_island
          query = use_state("")
          tick = use_state(0)
          _ = tick.value

          me = TwitterSample::Database.current_user
          q = query.value.to_s.strip
          posts = TwitterSample::Post.top_level.recent.includes(:user, :likes, :replies)
          posts = posts.where("LOWER(body) LIKE ?", "%#{q.downcase}%") unless q.empty?

          div {
            header {
              h1("Explore").cx(Styles::PAGE_TITLE)
            }.cx(Styles::PAGE_HEADER)

            div {
              input(
                type: "search",
                placeholder: "Search posts in SQLite...",
                value: query.value.to_s
              ).cx(Styles::SEARCH_INPUT).on_input { |e| query.value = e.value }
            }.style(padding: "14px 18px", border_bottom: "1px solid var(--border)")

            if posts.empty?
              div("No posts matching \"#{q}\".").cx(Styles::EMPTY)
            else
              posts.each do |post|
                post_card(
                  post: post,
                  current_user: me,
                  on_like: lambda { |post_id|
                    TwitterSample::Post.find(post_id).toggle_like!(me)
                    tick.value = tick.value.to_i + 1
                  }
                )
              end
            end
          }
        end

        def page
          raw(TwitterSample::CARDIGAN.mount_island { explore_island }.to_html)
        end
      end
    end
  end
end
