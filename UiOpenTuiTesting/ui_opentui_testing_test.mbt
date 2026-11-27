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
  ] = @UiOpenTuiTesting.opentui_test_layer(width=80, height=24)
  ignore(ot_layer)
}
