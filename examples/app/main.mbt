///|
#derive(Eq)
enum AppRoute {
  Home
  Item(String)
}

///|
fn main {
  let home = @Ui.UiRoute::make("/")
  let item = @Ui.UiRoute::make("/items/:id", param_names=["id"])
  let router = @Ui.TypedRoutes::make(
    [("Home", home), ("Item", item)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        "Item" =>
          match m.param("id") {
            Some(id) => Some(Item(id))
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        Item(id) => @Ui.MatchedRoute::make("Item", params=[("id", id)])
      }
    },
  )
  let route_str = match router.parse("/items/42") {
    Some(r) =>
      match r {
        Home => "Home->/"
        Item(id) => "Item:\{id}->\{router.print(r)}"
      }
    None => "no-match"
  }
  let validator = @Ui.FormValidator::make_strings(
    [
      @Ui.form_field("email", required="Email required", rules=[
        @Ui.FormRule::email(),
      ]),
    ],
    mode=@Ui.ValidationMode::OnChange,
  )
  let st = validator.change(validator.init(), "email", "ada@effect.website")
  let field_str = match validator.field_view(st, "email") {
    @Ui.Valid(v) => "Valid:\{v}"
    @Ui.Invalid(_, errs) => "Invalid:\{errs.length()}"
    @Ui.Validating(v) => "Validating:\{v}"
    @Ui.NotValidated(_) => "Pending"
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
    let tag = @Effect.succeed(route_str).bind(g)
    "ui: route=\{tag} field=\{field_str} text=\{text} window=\{win_start}..\{win_end}"
  }).run_sync() catch {
    err => abort(err.to_string())
  }
  println(summary)
}
