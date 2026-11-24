# frozen_string_literal: true

module TwitterSample
  module Pages
    module Layout
      include Cardigan::HTML::DSL
      include TwitterSample::UI

      def layout(&children)
        me = TwitterSample::Database.current_user
        suggested = TwitterSample::User.order(:id).limit(4)

        html(lang: "en") {
          head {
            meta(charset: "utf-8")
            meta(name: "viewport", content: "width=device-width, initial-scale=1")
            title("Chirp — Cardigan on Rails")
            link(rel: "stylesheet", href: "/_cardigan/styles.css")
          }
          body {
            div {
              aside {
                a("Chirp", href: "/").cx(Styles::BRAND)
                nav {
                  a("Home", href: "/").cx(Styles::NAV_LINK)
                  a("Explore", href: "/explore").cx(Styles::NAV_LINK)
                  a("Profile", href: "/users/#{me.handle}").cx(Styles::NAV_LINK)
                  a("JSON API", href: "/api/posts").cx(Styles::NAV_LINK)
                }
                div {
                  a(href: "/users/#{me.handle}") {
                    avatar(me, size: 36)
                    div {
                      div(me.name).cx(Styles::POST_NAME)
                      div("@#{me.handle}").cx(Styles::MUTED)
                    }
                  }.cx(Styles::WHO_ROW)
                }.style(margin_top: "auto")
              }.cx(Styles::LEFT_RAIL)

              main(&children).cx(Styles::FEED_COL)

              aside {
                section {
                  h2("Who to follow").cx(Styles::SIDEBAR_HEADING)
                  suggested.each do |user|
                    a(href: "/users/#{user.handle}") {
                      avatar(user, size: 36)
                      div {
                        div(user.name).cx(Styles::POST_NAME)
                        div("@#{user.handle}").cx(Styles::MUTED)
                      }
                    }.cx(Styles::WHO_ROW)
                  end
                }.cx(Styles::SIDEBAR_CARD)

                section {
                  h2("Stack").cx(Styles::SIDEBAR_HEADING)
                  p("Rails #{Rails.version} + ActiveRecord + SQLite3 + Cardigan UI + typed StyleSheet CSS.").cx(Styles::MUTED)
                }.cx(Styles::SIDEBAR_CARD)
              }.cx(Styles::RIGHT_RAIL)
            }.cx(Styles::SHELL)

            script(raw(Cardigan::ClientJS::SOURCE))
          }
        }
      end
    end
  end
end
