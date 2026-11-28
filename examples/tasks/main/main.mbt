///|
let template : String =
  #|<!doctype html>
  #|<html><head><meta charset="utf-8"></head>
  #|<body><div id="app"><!--app-html--></div></body></html>

///|
async fn server_render(app : @app.TasksApp, url : String) -> Unit {
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(app.component(), app.route_of(url)) :
      @Effect.Effect[
        @UiHtml.SsrResult[@app.Model],
        @Effect.NoError,
        @Effect.NoEnv,
      ]),
  )
  let doc = ssr.format_document(template)
  println(
    "ssr \{url}: doctype=\{doc.has_prefix("<!doctype html>")} " +
    "state=\{ssr.serialize_state().length() > 0} " +
    "fetches=\{app.store.fetches()}",
  )
}

///|
async fn main {
  let store = @app.TaskStore::new(["Buy milk", "Ship release", "Call Ada"])
  let app = @app.TasksApp::new(store)
  server_render(app, "/")
  server_render(app, "/tasks/2")
  let tid = @UiTesting.locator_test_id
  let session : @Effect.Effect[Unit, Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(
        app.component(),
        app.route_of("/active"),
      ).bind(g)
      let step = fn(label : String) {
        let m = root.model()
        println(
          "\{label}: route=\{app.href(m.route)} pushes=\{m.pushes} flash=\{m.flash.unwrap_or("-")}",
        )
      }
      @UiTesting.test_host_settle().bind(g)
      step("mounted")
      root.fire_value(tid("title"), "input", "Review PR")
      root.fire(tid("new-task"), "submit")
      @UiTesting.test_host_settle().bind(g)
      step("created")
      root.fire(
        @UiTesting.locator_attr("aria-label", value="Mark Review PR done"),
        "click",
      )
      @UiTesting.test_host_settle().bind(g)
      step("completed")
      root.fire(@UiTesting.locator_text("Done", exact=true), "click")
      @UiTesting.test_host_settle().bind(g)
      step("filtered")
      root.fire(tid("open-4"), "click")
      @UiTesting.test_host_settle().bind(g)
      step("opened")
      println("  " + root.text())
    },
  )
  @Async.wait(@UiTesting.run_in_test_host(session))
}
