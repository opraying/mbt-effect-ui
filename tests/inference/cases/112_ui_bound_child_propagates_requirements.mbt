// expect: ok
// import: Ui
// Bound child requirements propagate into the parent even when the child is never placed in `view`.

///|
fn bound_child_propagates_db() -> @Ui.UiComp[Unit, Int32, Unit, AppDeps] {
  let child_cmd : @Ui.CmdDef[Unit, Unit, AppDeps] = @Ui.CmdDef::make(
    "infer/boundLoadDb",
    fn(_u) { db().map(fn(_) { () }) },
  )
  let child_comp : @Ui.UiComp[Unit, Int32, Unit, AppDeps] = @Ui.UiComp::make(
    "InferBoundChild",
    init=fn(ctx) { ctx.set(0).run_one(child_cmd.issue(())) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, m) { h.text(m.to_string()) },
  )
  let slot = child_comp.bind_child("dbChild", props=fn(_m : Int32, _p : Unit) {
    ()
  })
  @Ui.UiComp::make(
    "InferBoundParent",
    children=[slot.decl()],
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, _m) { h.text("unplaced") },
  )
}
