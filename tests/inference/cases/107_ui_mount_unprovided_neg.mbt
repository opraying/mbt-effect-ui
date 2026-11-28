// expect: error 4014 Mismatch
// import: Ui UiTesting
// Mounting requires a NoEnv component: a component that still needs Db is rejected at compile time
// (upstream would only fail at run time with "Service not found").

///|
fn needs_db_comp() -> @Ui.UiComp[Unit, Int32, Unit, @Effect.Provided[Db]] {
  let load : @Ui.CmdDef[Unit, Unit, @Effect.Provided[Db]] = @Ui.CmdDef::make(
    "infer/load",
    fn(_u) {
      @Effect.service(fn(p : @Effect.Provided[Db]) { p }).map(fn(_) { () })
    },
  )
  @Ui.UiComp::make(
    "NeedsDb",
    init=fn(ctx) { ctx.set(0).run_one(load.issue(())) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, m) { h.text(m.to_string()) },
  )
}

///|
fn mounted() -> @Effect.Effect[
  @UiTesting.TestRoot[Int32, Unit],
  Error,
  @UiTesting.TestHostEnv,
] {
  @UiTesting.mount_test_root(needs_db_comp(), ())
}
