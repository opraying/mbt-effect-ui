// expect: ok
// import: Ui
// Component.provide_some: discharge Db from a component needing Db + Log; the proof rebuilds AppDeps.

///|
fn[R2 : HasLog] partially_provided(
  comp : @Ui.UiComp[Unit, Int32, Unit, AppDeps],
) -> @Ui.UiComp[Unit, Int32, Unit, R2] {
  let db_layer : @Effect.Layer[@Effect.Provided[Db], Error, R2] = @Effect.Layer::succeed(
    ({ n: 1, } : Db),
  )
  comp.provide_some(db_layer, fn(rest : R2, db) -> AppDeps {
    { db, log: rest.log_cap(), }
  })
}
