// expect: error 4014 Mismatch
// import: Ui UiTesting
// An unplaced bound child needing Db still makes the parent require Db, so mounting without provide is rejected.

///|
fn parent_with_unplaced_db_bound_child() -> @Ui.UiComp[
  Unit,
  Int32,
  Unit,
  @Effect.Provided[Db],
] {
  let load : @Ui.CmdDef[Unit, Unit, @Effect.Provided[Db]] = @Ui.CmdDef::make(
    "infer/boundLoad",
    fn(_u) {
      @Effect.service(fn(p : @Effect.Provided[Db]) { p }).map(fn(_) { () })
    },
  )
  let child : @Ui.UiComp[Unit, Int32, Unit, @Effect.Provided[Db]] = @Ui.UiComp::make(
    "BoundNeedsDb",
    init=fn(ctx) { ctx.set(0).run_one(load.issue(())) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, m) { h.text(m.to_string()) },
  )
  let slot = child.bind_child("db", props=fn(_m : Int32, _p : Unit) { () })
  @Ui.UiComp::make(
    "ParentWithBoundDb",
    children=[slot.decl()],
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, _m) { h.text("hidden") },
  )
}

///|
fn mounted_unprovided() -> @Effect.Effect[
  @UiTesting.TestRoot[Int32, Unit],
  Error,
  @UiTesting.TestHostEnv,
] {
  @UiTesting.mount_test_root(parent_with_unplaced_db_bound_child(), ())
}
