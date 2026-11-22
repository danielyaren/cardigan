# typed: strict
# Mockup 02: Lists, Keys, Conditionals, & Component Composition

module PostComponents
  include Cardigan::HTML::DSL
  include UI

  #: (label: String, ?tone: Symbol) -> Cardigan::Element
  def Badge(label:, tone: :neutral)
    span(label).cx("badge", "badge-#{tone}")
  end

  #: (posts: Array[Post]) -> Cardigan::Element
  def PostFeed(posts:)
    if posts.empty?
      return div(class: "empty-state") {
        p("No posts yet.")
        a("Write the first post", href: "/posts/new").cx("btn-primary")
      }
    end

    section(class: "post-feed") {
      posts.each do |post|
        Card(
          key: post.id,
          title: post.title,
          highlighted: post.featured?,
          footer: div(class: "post-meta") {
            span("By #{post.author.name}")
            Badge(label: "Featured", tone: :gold) if post.featured?
          }
        ) {
          p(post.excerpt)
          a("Read more →", href: "/posts/#{post.id}")
        }
      end
    }
  end
end
