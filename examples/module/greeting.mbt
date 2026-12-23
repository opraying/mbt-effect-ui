///|
pub(all) struct BadgeProps {
  label : String
  count : Int32
}

///|
/// Build a badge ViewNode from `BadgeProps` and return its rendered text content.
#export_name("render_badge_text")
pub fn render_badge_text(props : BadgeProps) -> String {
  let ctx = @Ui.ViewCtx::make(props)
  let node : @Ui.ViewNode[Unit, @Effect.NoEnv] = ctx
    .el("span")
    .class_name("badge")
    .children([
      ctx.text("[" + ctx.props().label + ":"),
      ctx.el("strong").text_child(ctx.props().count.to_string()),
      ctx.text("]"),
    ])
  node.text_of()
}

///|
/// Parse an application href against `/items/:id` and return the extracted `id` or `"none"`.
#export_name("match_item_id")
pub fn match_item_id(href : String) -> String {
  let item = @Ui.UiRoute::make("/items/:id", param_names=["id"])
  let routes = @Ui.UiRoutes::union([("Item", item)])
  match routes.parse(href) {
    Some(matched) => matched.param("id").unwrap_or("none")
    None => "none"
  }
}
