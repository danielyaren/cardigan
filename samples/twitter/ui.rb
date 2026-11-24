# frozen_string_literal: true

module TwitterSample
  module UI
    include Cardigan::HTML::DSL

    def avatar(user, size: 42)
      div(user.initials)
        .cx(Styles::AVATAR)
        .style(background: user.avatar_color, width: "#{size}px", height: "#{size}px")
    end

    def format_time_ago(time)
      diff = (Time.now - time).to_i
      return "#{diff}s" if diff < 60
      return "#{diff / 60}m" if diff < 3600
      return "#{diff / 3600}h" if diff < 86_400

      time.strftime("%b %-d")
    end

    def post_card(post:, current_user:, on_like:, on_delete: nil, show_thread_link: true)
      liked = post.liked_by?(current_user)
      reply_count = post.replies.count

      article(key: post.id) {
        a(href: "/users/#{post.user.handle}") { avatar(post.user) }
        div {
          div {
            a(post.user.name, href: "/users/#{post.user.handle}").cx(Styles::POST_NAME)
            span("@#{post.user.handle}").cx(Styles::MUTED)
            span("·").cx(Styles::MUTED)
            span(format_time_ago(post.created_at)).cx(Styles::MUTED)
          }.cx(Styles::POST_META)

          if show_thread_link
            a(href: "/posts/#{post.id}") { p(post.body).cx(Styles::POST_BODY) }
          else
            p(post.body).cx(Styles::POST_BODY)
          end

          div {
            if show_thread_link
              a("💬 #{reply_count}", href: "/posts/#{post.id}").cx(Styles::ACTION_BTN)
            end

            button(liked ? "♥ #{post.likes_count}" : "♡ #{post.likes_count}")
              .cx(Styles::ACTION_BTN)
              .when(liked) { |el| el.cx(Styles::LIKED) }
              .on_click { on_like.call(post.id) }

            if on_delete && post.user_id == current_user.id
              button("Delete")
                .cx(Styles::ACTION_BTN, Styles::DANGER_BTN)
                .on_click { on_delete.call(post.id) }
            end
          }.cx(Styles::ACTIONS)
        }.cx(Styles::POST_CONTENT)
      }.cx(Styles::POST)
    end

    def composer(user:, draft:, placeholder:, button_label:, on_change:, on_submit:)
      remaining = 280 - draft.length
      can_submit = !draft.strip.empty? && remaining >= 0

      form {
        avatar(user)
        div {
          textarea(draft, value: draft, placeholder: placeholder, rows: 3)
            .cx(Styles::TEXTAREA)
            .on_input { |e| on_change.call(e.value) }

          div {
            span("#{remaining} characters left")
              .cx(Styles::MUTED)
              .when(remaining.negative?) { |el| el.style(color: "var(--danger)") }

            button(button_label, type: "submit")
              .cx(Styles::PRIMARY_BTN)
              .disabled(!can_submit)
          }.cx(Styles::COMPOSER_FOOTER)
        }.cx(Styles::COMPOSER_BODY)
      }.cx(Styles::COMPOSER).on_submit { on_submit.call if can_submit }
    end
  end
end
