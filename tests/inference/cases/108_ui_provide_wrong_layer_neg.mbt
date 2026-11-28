// expect: error 4014 Mismatch
// import: Ui
// Component.provide must cover the component's requirement: a Log layer cannot discharge Db.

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
fn provided() -> @Ui.UiComp[Unit, Int32, Unit, @Effect.NoEnv] {
  let log_layer : @Effect.Layer[@Effect.Provided[Log], Error, @Effect.NoEnv] = @Effect.Layer::succeed(
    ({ lines: [], } : Log),
  )
  needs_db_comp().provide(log_layer)
}
