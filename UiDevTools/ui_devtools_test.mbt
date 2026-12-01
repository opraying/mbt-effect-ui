///|
async test "Inspector diff compares JSON models and DevToolsServer constructs loopback url" {
  let before : Json = {
    "count": Json::number(1.0),
    "status": Json::string("idle"),
  }
  let after : Json = {
    "count": Json::number(2.0),
    "status": Json::string("done"),
  }
  let diffs = @UiDevTools.diff_models(before, after)
  assert_eq(diffs.length(), 2)
  let insp = @UiDevTools.inspector_make_excluding(
    [
      @UiDevTools.Exclusion::tag("Tick"),
      @UiDevTools.Exclusion::component("Clock"),
      @UiDevTools.Exclusion::subtree("/App/0"),
    ],
    size=100,
  )
  ignore(insp)
  assert_eq(@UiDevTools.Exclusion::tag("Tick"), {
    tag: Some("Tick"),
    component: None,
    path: None,
  })
  let url_eff : @Effect.Effect[String, @Effect.NoError, @Effect.NoEnv] = @UiDevTools.server_url(
    port=4999,
  )
  let url = @Async.wait(url_eff)
  assert_eq(url, "http://127.0.0.1:4999")
  let headless : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @UiDevTools.headless_layer(
    server=url,
    host="terminal",
    size=50,
    max_entry_bytes=4096,
  )
  ignore(headless)
  let headless_ws : @Effect.Layer[
    @Effect.NoEnv,
    Error,
    @Effect.Provided[@Socket.WebSocketConstructor],
  ] = @UiDevTools.headless_layer_websocket(
    server=url,
    host="native",
    size=64,
    max_entry_bytes=8192,
  )
  ignore(headless_ws)
}
