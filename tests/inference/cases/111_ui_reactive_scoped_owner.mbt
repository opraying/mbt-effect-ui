// expect: ok
// import: Ui UiHtml UiReactive

///|
fn reactive_sub_mount_and_scoped_owner(
  h : @Ui.ViewCtx[String],
  sig : @UiReactive.Signal[String],
) -> (
  Array[@Ui.SubItem[String, @Effect.NoEnv]],
  @Ui.ViewNode[String, @Effect.NoEnv],
  @Effect.Effect[@UiReactive.Owner, @Effect.NoError, @Effect.ScopeOnly],
) {
  let subs : Array[@Ui.SubItem[String, @Effect.NoEnv]] = [
    @UiReactive.sub_from_signal("sig", sig, fn(v) { v }),
  ]
  let node : @Ui.ViewNode[String, @Effect.NoEnv] = @UiReactive.bind_text(
    @UiHtml.html_span(h),
    "dom-txt",
    sig.read_only(),
  ).text_child("")
  let eff : @Effect.Effect[
    @UiReactive.Owner,
    @Effect.NoError,
    @Effect.ScopeOnly,
  ] = @UiReactive.scoped_owner(fn(_o) { () })
  (subs, node, eff)
}
