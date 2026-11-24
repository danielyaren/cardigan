# frozen_string_literal: true

module TwitterSample
  module Pages
    module Posts
      module Id
        module Page
          include Cardigan::HTML::DSL
          include Cardigan::Interactive
          include TwitterSample::UI

          def thread_island(post_id)
            draft = use_state("")
            tick = use_state(0)
            _ = tick.value

            me = TwitterSample::Database.current_user
            post = TwitterSample::Post.includes(:user, :likes, :replies).find(post_id)
            replies = post.replies.includes(:user, :likes).order(created_at: :asc, id: :asc)

            div {
              header {
                div {
                  a("← Back", href: "/").cx(Styles::MUTED)
                  h1("Post").cx(Styles::PAGE_TITLE)
                }.style(display: "flex", align_items: "center", gap: "14px")
              }.cx(Styles::PAGE_HEADER)

              post_card(
                post: post,
                current_user: me,
                show_thread_link: false,
                on_like: lambda { |id|
                  TwitterSample::Post.find(id).toggle_like!(me)
                  tick.value = tick.value.to_i + 1
                }
              )

              composer(
                user: me,
                draft: draft.value.to_s,
                placeholder: "Post your reply",
                button_label: "Reply",
                on_change: ->(val) { draft.value = val },
                on_submit: lambda {
                  body = draft.value.to_s.strip
                  unless body.empty?
                    TwitterSample::Post.create!(user: me, parent: post, body: body)
                    draft.value = ""
                    tick.value = tick.value.to_i + 1
                  end
                }
              )

              if replies.empty?
                div("No replies yet.").cx(Styles::EMPTY)
              else
                replies.each do |reply|
                  post_card(
                    post: reply,
                    current_user: me,
                    show_thread_link: false,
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

          def page(id:)
            post = TwitterSample::Post.find_by(id: id.to_i)
            not_found!("Post not found") unless post

            raw(TwitterSample::CARDIGAN.mount_island { thread_island(post.id) }.to_html)
          end
        end
      end
    end
  end
end
