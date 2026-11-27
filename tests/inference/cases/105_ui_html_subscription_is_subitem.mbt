// expect: ok
// import: Ui UiHtml

///|
fn html_sub_unifies_as_subitem(
  h : @UiHtml.Handler,
) -> Array[@Ui.SubItem[Unit, @Effect.NoEnv]] {
  let mq = @UiHtml.html_subscription_on_media_query("(min-width: 800px)", h).map(fn(
      _,
    ) {
      ()
    },
  )
  let doc = @UiHtml.html_subscription_on_document("keydown", h).map(fn(_) { () })
  [mq, doc]
}
