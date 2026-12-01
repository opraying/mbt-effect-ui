///|
async test "TestOpenTuiEvents simulates keypress and integrates with TestOpenTuiHost" {
  let layer : @Effect.Layer[
    @UiOpenTuiTesting.TestOpenTuiEventsProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiOpenTuiTesting.test_open_tui_events_layer()
  let prog : @Effect.Effect[
    Bool,
    Error,
    @UiOpenTuiTesting.TestOpenTuiEventsProvided,
  ] = @Effect.gen(g => {
    let events = @UiOpenTuiTesting.test_open_tui_events().bind(g)
    let _host = @UiOpenTuiTesting.test_open_tui_host().bind(g)
    events.press_key("Enter", ctrl=false, shift=false)
  })
  let prevented = @Async.wait(prog.provide_layer(layer))
  assert_eq(prevented, false)
  let ot_layer : @Effect.Layer[
    @UiOpenTuiTesting.OpenTuiTestProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiOpenTuiTesting.layer(width=80, height=24)
  ignore(ot_layer)
}

///|
async test "OpenTuiPlayCursor drives an OpenTUI component on TestHost" {
  let comp : @Ui.UiComp[Unit, Int32, Unit, @Effect.NoEnv] = @UiOpenTui.component(
    "PlayTuiComp",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _m) { ctx.set(ctx.model() + 1) },
    view=fn(h, n) {
      @UiOpenTui.box(h).children([@UiOpenTui.text(h).text_child("Count:\{n}")])
    },
  )
  let prog : @Effect.Effect[Unit, Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
    let play = @UiOpenTuiTesting.OpenTuiPlayCursor::make(comp, ()).bind(g)
    play.expect_text(@UiTesting.Locator::tag("text"), "Count:0").bind(g)
  })
  @Async.wait(@UiTesting.run_in_test_host(prog))
}
