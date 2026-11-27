///|
fn main {
  let home = @Ui.UiRoute::make("/")
  let item = @Ui.UiRoute::make("/items/:id", param_names=["id"])
  let routes = @Ui.UiRoutes::union([("Home", home), ("Item", item)])
  let matched = match routes.parse("/items/42") {
    Some(r) =>
      match r.param("id") {
        Some(id) => "\{r.tag()}:\{id}->\{routes.print(r)}"
        None => "missing-id"
      }
    None => "no-match"
  }
  let ctx = @Ui.ViewCtx::make(())
  let view : @Ui.ViewNode[String, @Effect.NoEnv] = ctx
    .el("main")
    .children([
      ctx.el("h1").text_child("mbt-ui:"),
      @UiKit.kit_button_view(ctx, "Run", on_press="run"),
    ])
  let text = view.text_of()
  let (win_start, win_end) = @UiKit.virtual_list_window(
    100,
    20.0,
    60.0,
    40.0,
    overscan=1,
  )
  let summary = @Effect.gen(g => {
    let tag = @Effect.succeed(matched).bind(g)
    "ui: route=\{tag} text=\{text} window=\{win_start}..\{win_end}"
  }).run_sync() catch {
    err => abort(err.to_string())
  }
  println(summary)
}
