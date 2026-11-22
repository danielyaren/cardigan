# typed: strict
# frozen_string_literal: true

module RouterSample
  module Layout
    include Cardigan::HTML::DSL

    #: () { () -> void } -> Cardigan::Element
    def Layout(&children)
      html(lang: "en") {
        head {
          meta(charset: "utf-8")
          title("Cardigan App Router")
        }
        body {
          header(class: "root-header") {
            nav {
              a("Home", href: "/")
              a("Posts", href: "/posts")
            }
          }
          main(&children).cx("root-main")
        }
      }
    end
  end
end
