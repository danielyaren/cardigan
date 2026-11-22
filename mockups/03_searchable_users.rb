# typed: strict
# Mockup 03: Stateful Interactive Island ("use client" / LiveView-style)

module UserWidgets
  include Cardigan::HTML::DSL
  include Cardigan::Interactive # Opts this module's components into live reactivity
  include PostComponents

  #: (users: Array[User]) -> Cardigan::Element
  def SearchableUsers(users:)
    query = use_state("")          #: Cardigan::State[String]
    only_admins = use_state(false) #: Cardigan::State[bool]

    filtered = users.select do |user|
      matches_query = user.name.downcase.include?(query.value.downcase)
      matches_role  = !only_admins.value || user.admin?
      matches_query && matches_role
    end

    div(class: "user-search") {
      div(class: "controls") {
        input(type: "search", value: query.value, placeholder: "Filter users...")
          .on_input { |e| query.value = e.value }

        label {
          input(type: "checkbox", checked: only_admins.value)
            .on_change { |e| only_admins.value = e.checked }
          text " Admins only"
        }
      }

      p("Showing #{filtered.length} of #{users.length}").cx("muted")

      ul(class: "user-list") {
        filtered.each do |user|
          li(key: user.id) {
            strong(user.name)
            Badge(label: "Admin", tone: :blue) if user.admin?
          }
        end
      }
    }
  end
end
