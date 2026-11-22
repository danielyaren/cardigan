# typed: strict
# Mockup 04: Forms, Validation, Conditional Modifiers, & Server Actions

module PostForms
  include Parfait::HTML::DSL
  include Parfait::Interactive

  #: (on_created: ^(Post) -> void) -> Parfait::Element
  def NewPostForm(on_created:)
    title   = use_state("")    #: Parfait::State[String]
    body    = use_state("")    #: Parfait::State[String]
    errors  = use_state({})    #: Parfait::State[Hash[Symbol, String]]
    pending = use_state(false) #: Parfait::State[bool]

    form(class: "post-form") {
      Field(label: "Title", error: errors.value[:title]) {
        input(type: "text", name: "title", value: title.value)
          .on_input { |e| title.value = e.value }
      }

      Field(label: "Body", error: errors.value[:body]) {
        textarea(body.value, name: "body", rows: 6)
          .on_input { |e| body.value = e.value }
      }

      button(pending.value ? "Publishing..." : "Publish", type: "submit")
        .cx("btn-primary")
        .when(pending.value) { _1.disabled(true).cx("opacity-50") }
    }.on_submit do |e|
      e.prevent_default
      pending.value = true

      result = PostActions.create(title: title.value, body: body.value)
      if result.ok?
        on_created.call(result.post)
      else
        errors.value = result.errors
      end

      pending.value = false
    end
  end

  #: (label: String, ?error: String?) { () -> void } -> Parfait::Element
  def Field(label:, error: nil, &input_block)
    div {
      label(label)
      yield
      span(error).cx("error-msg") if error
    }
    .cx("field")
    .when(error) { _1.cx("field-error") }
  end
end
