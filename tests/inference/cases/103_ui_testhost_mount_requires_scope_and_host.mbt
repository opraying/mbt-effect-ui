// expect: error 4018 does not implement trait
// import: Ui UiTesting

///|
fn missing_test_host() -> @Effect.Effect[
  @UiTesting.TestRoot[Int32, Unit],
  Error,
  @Effect.ScopeOnly,
] {
  let comp : @Ui.UiComp[Unit, Int32, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "NeedsHost",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, m) { h.text(m.to_string()) },
  )
  @UiTesting.mount_test_root(comp, ())
}
