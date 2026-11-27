// expect: ok
// import: Ui

///|
fn child_view_propagates_db() -> @Ui.ViewNode[Unit, AppDeps] {
  let child_cmd : @Ui.CmdDef[Unit, Unit, AppDeps] = @Ui.CmdDef::make(
    "infer/loadDb",
    fn(_u) { db().map(fn(_) { () }) },
  )
  let child_comp : @Ui.UiComp[Unit, Int32, Unit, AppDeps] = @Ui.UiComp::make(
    "InferChild",
    init=fn(ctx) { ctx.set(0).run_one(child_cmd.issue(())) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, m) { h.text(m.to_string()) },
  )
  let parent_h = @Ui.ViewCtx::make(())
  parent_h.child(child_comp, ())
}
