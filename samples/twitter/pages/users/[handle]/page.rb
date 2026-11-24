# frozen_string_literal: true

module TwitterSample
  module Pages
    module Users
      module Handle
        module Page
          include Cardigan::HTML::DSL
          include Cardigan::Interactive
          include TwitterSample::UI

          def profile_island(user_id)
            tick = use_state(0)
            _ = tick.value

            me = TwitterSample::Database.current_user
            user = TwitterSample::User.find(user_id)
            posts = user.posts.top_level.recent.includes(:user, :likes, :replies)

            div {
              header {
                div {
                  a("← Home", href: "/").cx(Styles::MUTED)
                  h1(user.name).cx(Styles::PAGE_TITLE)
                }.style(display: "flex", align_items: "center", gap: "14px")
                span("#{posts.count} posts").cx(Styles::MUTED)
              }.cx(Styles::PAGE_HEADER)

              div.cx(Styles::PROFILE_BANNER)

              section {
                div { avatar(user, size: 68) }.style(margin_top: "-46px", margin_bottom: "10px")
                h2(user.name).style(margin: "0 0 2px", font_size: "1.25rem")
                div("@#{user.handle}").cx(Styles::MUTED)
                p(user.bio).style(margin: "10px 0 0")
              }.cx(Styles::PROFILE_CARD)

              if posts.empty?
                div("@#{user.handle} hasn't posted yet.").cx(Styles::EMPTY)
              else
                posts.each do |post|
                  post_card(
                    post: post,
                    current_user: me,
                    on_like: lambda { |id|
                      TwitterSample::Post.find(id).toggle_like!(me)
                      tick.value = tick.value.to_i + 1
                    },
                    on_delete: lambda { |id|
                      TwitterSample::Post.where(id: id, user_id: me.id).destroy_all
                      tick.value = tick.value.to_i + 1
                    }
                  )
                end
              end
            }
          end

          def page(handle:)
            user = TwitterSample::User.find_by(handle: handle)
            not_found!("User not found") unless user

            raw(TwitterSample::CARDIGAN.mount_island { profile_island(user.id) }.to_html)
          end
        end
      end
    end
  end
end
