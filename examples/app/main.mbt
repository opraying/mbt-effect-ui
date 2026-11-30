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
      ctx.el("button").on_click("run").text_child("Run"),
    ])
  let text = view.text_of()
  // Issued without a bundler: this program runs as the plain ESM file `moon build` emits.
  let back : @Ui.IssuedCmd[String, @Effect.Provided[@Ui.Back]] = @Ui.router_back_cmd()
  let nav = back.to_raw().name()
  let summary = @Effect.gen(g => {
    let tag = @Effect.succeed(route_str).bind(g)
    "ui: route=\{tag} field=\{field_str} text=\{text} nav=\{nav}"
  }).run_sync() catch {
    err => abort(err.to_string())
  }
  println(summary)
}
