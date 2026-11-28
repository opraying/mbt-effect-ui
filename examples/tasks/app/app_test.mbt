///|
fn seeded() -> @app.TasksApp {
  @app.TasksApp::new(
    @app.TaskStore::new(["Buy milk", "Ship release", "Call Ada"]),
  )
}

///|
test "routes round-trip and reject malformed ids" {
  let app = seeded()
  assert_eq(app.route_of("/"), @app.List(@app.All))
  assert_eq(app.route_of("/done"), @app.List(@app.Completed))
  assert_eq(app.route_of("/tasks/42"), @app.Detail(42))
  assert_eq(app.route_of("/tasks/abc"), @app.List(@app.All))
  assert_eq(app.route_of("/tasks/0"), @app.List(@app.All))
  assert_eq(app.route_of("/nowhere"), @app.List(@app.All))
  assert_eq(app.href(@app.Detail(7)), "/tasks/7")
  assert_eq(app.href(@app.List(@app.Active)), "/active")
}

///|
async test "SSR renders the list from one query fetch" {
  let app = seeded()
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(app.component(), app.route_of("/")) :
      @Effect.Effect[
        @UiHtml.SsrResult[@app.Model],
        @Effect.NoError,
        @Effect.NoEnv,
      ]),
  )
  let html = ssr.html()
  assert_true(html.contains("Buy milk"))
  assert_true(html.contains("Call Ada"))
  assert_true(html.contains("3 left"))
  assert_true(html.contains("role=\"tablist\""))
  assert_eq(app.store.fetches(), 1)
  // The dehydrated cache carries the list, so the client does not refetch on hydrate.
  assert_true(ssr.serialize_state().contains("Ship release"))
  // The Model ships through its derived JSON codec, not raw JS objects (enum tags survive).
  let state = ssr.serialize_state()
  assert_false(state.contains("\"_0\""))
  assert_true(state.contains("\"route\""))
}

///|
async test "SSR of a missing task renders the typed API error" {
  let app = seeded()
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(app.component(), app.route_of("/tasks/99")) :
      @Effect.Effect[
        @UiHtml.SsrResult[@app.Model],
        @Effect.NoError,
        @Effect.NoEnv,
      ]),
  )
  assert_true(ssr.html().contains("Task #99 no longer exists"))
}

///|
async test "create, validate, toggle, filter, open, and delete in TestHost" {
  let app = seeded()
  let tid = @UiTesting.locator_test_id
  let prog : @Effect.Effect[Array[String], Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let log : Array[String] = []
      let root = @UiTesting.mount_test_root(app.component(), app.route_of("/")).bind(
        g,
      )
      @UiTesting.test_host_settle().bind(g)
      log.push("loaded:" + root.text().contains("Buy milk").to_string())
      // Validation runs locally; nothing reaches the API.
      root.fire(tid("new-task"), "submit")
      @UiTesting.test_host_settle().bind(g)
      log.push(
        "empty:" + root.text().contains("Give the task a title").to_string(),
      )
      root.fire_value(tid("title"), "input", "ab")
      root.fire(tid("title"), "blur")
      @UiTesting.test_host_settle().bind(g)
      log.push(
        "short:" + root.text().contains("Use at least 3 characters").to_string(),
      )
      root.fire_value(tid("title"), "input", "Write docs")
      root.fire(tid("new-task"), "submit")
      @UiTesting.test_host_settle().bind(g)
      let m1 = root.model()
      log.push(
        "created:" +
        root.text().contains("Write docs").to_string() +
        " flash=" +
        m1.flash.unwrap_or("") +
        " pushes=" +
        m1.pushes.to_string() +
        " draft='" +
        m1.draft +
        "'",
      )
      // Same title again: the API's typed error becomes a flash, the list is untouched.
      root.fire_value(tid("title"), "input", "write DOCS")
      root.fire(tid("new-task"), "submit")
      @UiTesting.test_host_settle().bind(g)
      log.push("duplicate:" + root.model().flash.unwrap_or(""))
      root.fire(
        @UiTesting.locator_attr("aria-label", value="Mark Buy milk done"),
        "click",
      )
      @UiTesting.test_host_settle().bind(g)
      log.push("toggled:" + root.text().contains("3 left").to_string())
      root.fire(@UiTesting.locator_text("Done", exact=true), "click")
      @UiTesting.test_host_settle().bind(g)
      log.push(
        "done-filter:" +
        root.text().contains("Buy milk").to_string() +
        "," +
        root.text().contains("Call Ada").to_string(),
      )
      root.fire(@UiTesting.locator_text("All", exact=true), "click")
      @UiTesting.test_host_settle().bind(g)
      root.fire(tid("delete-2"), "click")
      @UiTesting.test_host_settle().bind(g)
      log.push("confirm-open:" + (root.model().confirm == Some(2)).to_string())
      root.fire(tid("confirm-delete"), "click")
      @UiTesting.test_host_settle().bind(g)
      log.push(
        "deleted:" +
        (!root.text().contains("Ship release")).to_string() +
        " flash=" +
        root.model().flash.unwrap_or(""),
      )
      root.fire(tid("open-3"), "click")
      @UiTesting.test_host_settle().bind(g)
      log.push(
        "detail:" +
        root.text().contains("Status: to do").to_string() +
        " route=" +
        (root.model().route == @app.Detail(3)).to_string(),
      )
      root.fire(tid("back"), "click")
      @UiTesting.test_host_settle().bind(g)
      log.push(
        "back:" + (root.model().route == @app.List(@app.All)).to_string(),
      )
      log
    },
  )
  let log = @Async.wait(@UiTesting.run_in_test_host(prog))
  inspect(
    log.join("\n"),
    content=(
      #|loaded:true
      #|empty:true
      #|short:true
      #|created:true flash=Added "Write docs" pushes=1 draft=''
      #|duplicate:A task named "write DOCS" already exists
      #|toggled:true
      #|done-filter:true,false
      #|confirm-open:true
      #|deleted:true flash=Deleted task #2
      #|detail:true route=true
      #|back:true
    ),
  )
}

///|
async test "Story drives update logic with resolved and failed services" {
  let app = seeded()
  let planned : @app.Task = { id: 9, title: "Plan sprint", status: @app.Todo, }
  let prog : @Effect.Effect[(String?, String?), Error, @Effect.ScopeOnly] = @Effect.gen(g => {
      let seed : Array[@app.Task] = [
        { id: 1, title: "Buy milk", status: @app.Todo, },
      ]
      let c = @UiTesting.story_open(app.component(), @app.List(@app.All))
        .bind(g)
        .loaded(app.tasks_slot, seed)
      let failed = c
        .send(@app.DraftChanged("Plan sprint"))
        .send(@app.Submit)
        .fail_service(app.create_svc, @app.Duplicate("Plan sprint"))
        .model()
      let ok = c
        .send(@app.DraftChanged("Plan sprint"))
        .send(@app.Submit)
        .resolve_service(app.create_svc, planned)
        .model()
      (failed.flash, ok.flash)
    },
  )
  let (failed, ok) = @Async.wait(prog.scoped())
  assert_eq(failed, Some("A task named \"Plan sprint\" already exists"))
  assert_eq(ok, Some("Added \"Plan sprint\""))
}
