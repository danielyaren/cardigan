# frozen_string_literal: true

module TwitterSample
  module Pages
    module Page
      include Cardigan::HTML::DSL
      include Cardigan::Interactive
      include TwitterSample::UI

      def timeline_island
        draft = use_state("")
        tab = use_state("all")
        tick = use_state(0)
        _ = tick.value

        me = TwitterSample::Database.current_user
        posts = TwitterSample::Post.top_level.recent.includes(:user, :likes, :replies)
        posts = posts.where(user_id: me.id) if tab.value == "mine"

        div {
          header {
            h1("Home").cx(Styles::PAGE_TITLE)
            span("#{posts.count} posts").cx(Styles::MUTED)
          }.cx(Styles::PAGE_HEADER)

          div {
            button("For you")
              .cx(Styles::TAB_BTN)
              .when(tab.value == "all") { |el| el.cx(Styles::TAB_ACTIVE) }
              .on_click { tab.value = "all" }

            button("My posts")
              .cx(Styles::TAB_BTN)
              .when(tab.value == "mine") { |el| el.cx(Styles::TAB_ACTIVE) }
              .on_click { tab.value = "mine" }
          }.cx(Styles::TABS)

          composer(
            user: me,
            draft: draft.value.to_s,
            placeholder: "What's happening?",
            button_label: "Post",
            on_change: ->(val) { draft.value = val },
            on_submit: lambda {
              body = draft.value.to_s.strip
              unless body.empty?
                TwitterSample::Post.create!(user: me, body: body)
                draft.value = ""
                tick.value = tick.value.to_i + 1
              end
            }
          )

          if posts.empty?
            div("No posts yet. Write the first one above!").cx(Styles::EMPTY)
          else
            posts.each do |post|
              post_card(
                post: post,
                current_user: me,
                on_like: lambda { |post_id|
                  TwitterSample::Post.find(post_id).toggle_like!(me)
                  tick.value = tick.value.to_i + 1
                },
                on_delete: lambda { |post_id|
                  TwitterSample::Post.where(id: post_id, user_id: me.id).destroy_all
                  tick.value = tick.value.to_i + 1
                }
              )
            end
          end
        }
      end

      def page
        raw(TwitterSample::CARDIGAN.mount_island { timeline_island }.to_html)
      end
    end
  end
end
