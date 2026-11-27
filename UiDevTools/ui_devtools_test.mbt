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
  let insp = @UiDevTools.inspector_make(size=100.0, exclude=["Tick"])
  ignore(insp)
  let url_eff : @Effect.Effect[String, @Effect.NoError, @Effect.NoEnv] = @UiDevTools.server_url(
    port=4999,
  )
  let url = @Async.wait(url_eff)
  assert_eq(url, "http://127.0.0.1:4999")
  let headless : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @UiDevTools.dev_tools_headless_layer(
    server=url,
    host="terminal",
    size=50.0,
  )
  ignore(headless)
}
