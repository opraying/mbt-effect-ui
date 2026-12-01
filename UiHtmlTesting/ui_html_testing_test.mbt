///|
enum HydrateMsg {
  Bump
}

///|
struct SsrEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
}

///|
impl @Effect.HasScope for SsrEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for SsrEnv with fn test_host_cap(self) {
  self.host
}

///|
async test "HappyDomWindow renders SSR HTML and hydrates live container, plus Ssr.ssr verification" {
  let comp : @Ui.UiComp[Unit, Int32, HydrateMsg, @Effect.NoEnv] = @UiHtml.component(
    "HydratedCounter",
    model_schema=@Ui.AnySchema::from(@Ui.schema_from_json()),
    init=fn(ctx) { ctx.set(5) },
    update=fn(ctx, msg) {
      match msg {
        Bump => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiHtml.div(h)
      .id("ssr-root")
      .children([
        @UiHtml.button(h)
        .on("click", Bump)
        .text_child("Val:" + count.to_string()),
      ])
    },
  )
  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[Int32],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, ())
  let ssr_res = @Async.wait(ssr_eff)
  let dom_prog : @Effect.Effect[(String, Bool), Error, @Effect.ScopeOnly] = @Effect.gen(g => {
      let win = @UiHtmlTesting.open_happy_dom().bind(g)
      let _el = win.mount_root("app", initial_html=ssr_res.html())
      let doc = win.document()
      let found = doc.get_element_by_id("app")
      match found {
        Some(container) =>
          (container.inner_html(), container.text_content().contains("Val:5"))
        None => ("", false)
      }
    },
  )
  let (inner, has_text) = @Async.wait(dom_prog.scoped())
  assert_true(inner.contains("Val:5"))
  assert_true(has_text)

  let ssr_verify_prog : @Effect.Effect[Array[String], Error, SsrEnv] = @Effect.gen(g => {
      let ssr_out = @UiHtmlTesting.ssr_verify_typed(comp, ())
        .map_error(fn(e) { (e : Error) })
        .bind(g)
      ssr_out.adopted()
    },
  )
  let with_scope : @Effect.Effect[
    Array[String],
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = ssr_verify_prog.scoped_some(fn(host, scope) { { scope, host, } })
  let th_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let clock_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @Testing.test_clock_layer()
  let combined_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = th_layer.provide_merge(clock_layer, fn(r, _clock) { r })
  let adopted = @Async.wait(
    with_scope.provide_layer_some(combined_layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_true(adopted.length() > 0)

  let mq_layer : @Effect.Layer[
    @Effect.Provided[@UiHtmlTesting.TestMediaQueries],
    Error,
    @Effect.NoEnv,
  ] = @UiHtmlTesting.test_media_queries_layer()
  let set_mq : @Effect.Effect[
    Unit,
    Error,
    @Effect.Provided[@UiHtmlTesting.TestMediaQueries],
  ] = @UiHtmlTesting.test_media_queries().map(fn(mq) {
    mq.set("(min-width: 800px)", true)
  })
  @Async.wait(set_mq.provide_layer(mq_layer))
}

///|
#derive(Eq, ToJson, @json.FromJson)
enum SsrAdtModel {
  Empty
  Counted(Int32)
}

///|
enum SsrAdtMsg {
  AdtBump
}

///|
async test "ssr_verify_typed adopts MoonBit ADT model and mount_by_id returns UiHtmlMountError" {
  let adt_comp : @Ui.UiComp[Unit, SsrAdtModel, SsrAdtMsg, @Effect.NoEnv] = @UiHtml.component(
    "SsrAdtComp",
    init=fn(ctx) { ctx.set(Counted(12)) },
    update=fn(ctx, msg) {
      match msg {
        AdtBump =>
          match ctx.model() {
            Empty => ctx.set(Counted(1))
            Counted(n) => ctx.set(Counted(n + 1))
          }
      }
    },
    view=fn(h, model) {
      let txt = match model {
        Empty => "empty"
        Counted(n) => "adt:" + n.to_string()
      }
      @UiHtml.button(h).on("click", AdtBump).text_child(txt)
    },
    model_schema=@Ui.AnySchema::from(@Ui.schema_from_json()),
  )
  let ssr_prog : @Effect.Effect[Array[String], Error, SsrEnv] = @Effect.gen(g => {
    let ssr_out = @UiHtmlTesting.ssr_verify_typed(adt_comp, ())
      .map_error(fn(e) { (e : Error) })
      .bind(g)
    ssr_out.adopted()
  })
  let with_scope : @Effect.Effect[
    Array[String],
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = ssr_prog.scoped_some(fn(host, scope) { { scope, host, } })
  let th_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let clock_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @Testing.test_clock_layer()
  let combined_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = th_layer.provide_merge(clock_layer, fn(r, _clock) { r })
  let adopted = @Async.wait(
    with_scope.provide_layer_some(combined_layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_true(adopted.length() > 0)

  let miss_prog : @Effect.Effect[Error, Error, @Effect.ScopeOnly] = @Effect.gen(g => {
      let win = @UiHtmlTesting.open_happy_dom().bind(g)
      let doc = win.document()
      @Effect.succeed(())
      .provide_layer(@UiHtml.mount_by_id(doc, "nonexistent-id", adt_comp, ()))
      .flip()
      .map_error(fn(_) {
        (Failure("unexpected success mounting missing id") : Error)
      })
      .relax()
      .bind(g)
    },
  )
  let err_res = @Async.wait(miss_prog.scoped())
  match err_res {
    @UiHtml.ElementNotFound(element_id~) =>
      assert_eq(element_id, "nonexistent-id")
    other => fail("unexpected error: " + other.to_string())
  }
}

///|
async test "Declarative CompQuery + provide_query hydrates SSR query without client refetch" {
  let fetch_count : Ref[Int32] = { val: 0, }
  let profile_q : @Ui.BoundQuery[String, String, @Effect.NoError] = @Ui.BoundQuery::make(
    "uiHtmlTestingTest/profileQuery",
    fn(id : String) {
      @Effect.sync(fn() {
        fetch_count.val = fetch_count.val + 1
        "User:" + id
      })
    },
    args_schema=@Ui.AnySchema::from(@Schema.string()),
    value_schema=@Ui.AnySchema::from(@Schema.string()),
  )
  let base_comp : @Ui.UiComp[String, Int32, Unit, @Effect.NoEnv] = @UiHtml.component(
    "QuerySsrProfile",
    model_schema=@Ui.AnySchema::from(@Ui.schema_from_json()),
    init=fn(ctx) { ctx.set(1) },
    update=fn(ctx, _msg : Unit) { ctx.set(ctx.model()) },
    queries=[
      profile_q.comp_query("profile", fn(p : String, _m : Int32) { Some(p) }),
    ],
    view=fn(h, _m) {
      let res : @Atom.AsyncResult[String, @Effect.NoError] = h.query_result(
        "profile",
      )
      let label = match res.view() {
        @Atom.Initial => "Loading..."
        @Atom.Failure(_) => "Error"
        @Atom.Success(name) => name
      }
      @UiHtml.p(h).id("profile-name").text_child(label)
    },
  )
  let comp = base_comp.provide_query(profile_q)

  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[Int32],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, "ada")
  let ssr_res = @Async.wait(ssr_eff)
  assert_true(ssr_res.html().contains("User:ada"))
  assert_true(ssr_res.serialize_state().contains("~query"))
  assert_eq(fetch_count.val, 1)

  let ssr_prog : @Effect.Effect[Array[String], Error, SsrEnv] = @Effect.gen(g => {
    let ssr_out = @UiHtmlTesting.ssr_verify_typed(comp, "ada")
      .map_error(fn(e) { (e : Error) })
      .bind(g)
    ssr_out.adopted()
  })
  let with_scope : @Effect.Effect[
    Array[String],
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = ssr_prog.scoped_some(fn(host, scope) { { scope, host, } })
  let th_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let clock_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @Testing.test_clock_layer()
  let combined_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = th_layer.provide_merge(clock_layer, fn(r, _clock) { r })
  let adopted = @Async.wait(
    with_scope.provide_layer_some(combined_layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_true(adopted.length() > 0)
  // ssr_verify_typed runs 1 server render and hydrates client from "~query" without a second fetch
  assert_eq(fetch_count.val, 2)
}

///|
enum FilesMsg {
  OpenPicker
  GotFiles(@UiHtml.Picked)
}

///|
struct FilesHostEnv {
  host : @Effect.Provided[@UiTesting.TestHost]
  files : @Effect.Provided[@UiHtmlTesting.TestFiles]
}

///|
struct FilesScopeEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
  files : @Effect.Provided[@UiHtmlTesting.TestFiles]
}

///|
impl @Effect.HasScope for FilesScopeEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for FilesScopeEnv with fn test_host_cap(self) {
  self.host
}

///|
impl @UiHtmlTesting.HasTestFiles for FilesScopeEnv with fn test_files_cap(self) {
  self.files
}

///|
async test "TestFiles choose and test_files_dismiss settle pending pick commands" {
  let comp : @Ui.UiComp[Unit, String, FilesMsg, @Effect.NoEnv] = @UiHtml.component(
    "FilePicker",
    init=fn(ctx) { ctx.set("idle") },
    update=fn(ctx, msg) {
      match msg {
        OpenPicker =>
          ctx.run_one(
            @UiHtml.pick(fn(picked) { GotFiles(picked) }, accept=[".txt"]),
          )
        GotFiles(picked) => {
          let names = picked.files().map(fn(f) { f.name() }).join(",")
          ctx.set(
            "opened=" +
            picked.opened().to_string() +
            ";count=" +
            picked.files().length().to_string() +
            ";names=" +
            names,
          )
        }
      }
    },
    view=fn(h, status) {
      @UiHtml.div(h).children([
        @UiHtml.button(h).on("click", OpenPicker).text_child("Attach"),
        @UiHtml.span(h).text_child(status),
      ])
    },
  )
  let prog : @Effect.Effect[
    (Int32, String, Int32, String, Int32),
    Error,
    FilesScopeEnv,
  ] = @Effect.gen(g => {
    let tf = @UiHtmlTesting.test_files().bind(g)
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    root.click_text("Attach")
    @UiTesting.test_host_settle().bind(g)
    let pending_before_choose = tf.pending().length().to_int()
    @UiHtmlTesting.test_files_choose([
      @UiHtml.WebFile::from_text("notes.txt", "hi"),
    ]).bind(g)
    @UiTesting.test_host_settle().bind(g)
    let after_choose = root.model()

    root.click_text("Attach")
    @UiTesting.test_host_settle().bind(g)
    let pending_before_dismiss = tf.pending().length().to_int()
    @UiHtmlTesting.test_files_dismiss().bind(g)
    @UiTesting.test_host_settle().bind(g)
    let after_dismiss = root.model()
    let pending_after_dismiss = tf.pending().length().to_int()
    (
      pending_before_choose, after_choose, pending_before_dismiss, after_dismiss,
      pending_after_dismiss,
    )
  })
  let with_scope : @Effect.Effect[
    (Int32, String, Int32, String, Int32),
    Error,
    FilesHostEnv,
  ] = prog.scoped_some(fn(hf, scope) {
    { scope, host: hf.host, files: hf.files, }
  })
  let tf_layer : @Effect.Layer[
    @Effect.Provided[@UiHtmlTesting.TestFiles],
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = @UiHtmlTesting.test_files_layer()
  let with_tf : @Effect.Effect[
    (Int32, String, Int32, String, Int32),
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = with_scope.provide_layer_some(tf_layer, fn(host, files) {
    { host, files, }
  })
  let th_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let (p1, m1, p2, m2, p3) = @Async.wait(
    with_tf.provide_layer_some(th_layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(p1, 1)
  assert_eq(m1, "opened=true;count=1;names=notes.txt")
  assert_eq(p2, 1)
  assert_eq(m2, "opened=true;count=0;names=")
  assert_eq(p3, 0)
}

///|
struct Plan {
  name : String
  seats : Int32
}

///|
enum Tier {
  Free
  Pro(Int32)
}

///|
/// Server-renders, then verifies hydration, of a component with one query returning `value`
/// and no `value_schema`. Returns the SSR state and the number of fetches.
async fn[A] query_default_schema_roundtrip(
  name : String,
  value : A,
  label : (A) -> String,
  verify~ : Bool = true,
) -> (String, Int32) {
  let fetches : Ref[Int32] = { val: 0, }
  let q : @Ui.BoundQuery[String, A, @Effect.NoError] = @Ui.BoundQuery::make(
    "uiHtmlTestingTest/" + name,
    fn(_id : String) {
      @Effect.sync(fn() {
        fetches.val += 1
        value
      })
    },
    args_schema=@Ui.AnySchema::from(@Schema.string()),
  )
  let comp : @Ui.UiComp[String, Int32, Unit, @Effect.NoEnv] = @UiHtml.component(
    name,
    init=fn(ctx) { ctx.set(1) },
    update=fn(ctx, _msg : Unit) { ctx.set(ctx.model()) },
    queries=[q.comp_query("q", fn(p : String, _m : Int32) { Some(p) })],
    view=fn(h, _m) {
      let res : @Atom.AsyncResult[A, @Effect.NoError] = h.query_result("q")
      @UiHtml.p(h).text_child(
        match res.view() {
          @Atom.Success(v) => label(v)
          _ => "..."
        },
      )
    },
  ).provide_query(q)
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(comp, "x") :
      @Effect.Effect[@UiHtml.SsrResult[Int32], @Effect.NoError, @Effect.NoEnv]),
  )
  let state = ssr.serialize_state()
  if !verify {
    return (state, fetches.val)
  }
  let verify : @Effect.Effect[Array[String], Error, SsrEnv] = @UiHtmlTesting.ssr_verify_typed(
      comp, "x",
    )
    .map_error(fn(e) { (e : Error) })
    .map(fn(out) { out.adopted() })
  let host_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let clock_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @Testing.test_clock_layer()
  let layer = host_layer.provide_merge(clock_layer, fn(r, _clock) { r })
  let _ = @Async.wait(
    verify
    .scoped_some(fn(host, scope) { { scope, host, } })
    .provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  (state, fetches.val)
}

///|
async test "query values without value_schema: structs hydrate, enums are refetched instead of corrupted" {
  // 1 fetch for render_to_html, 1 for ssr_verify's server render; the client adopts the state.
  let (state, fetches) = query_default_schema_roundtrip(
    "PlanQuery",
    { name: "team", seats: 5, },
    fn(p) { "\{p.name}:\{p.seats}" },
  )
  assert_true(state.contains("{\"name\":\"team\",\"seats\":5}"))
  assert_eq(fetches, 2)
  // An enum would hydrate as {"_0":3} with its tag lost. Upstream leaves the entry out (with a
  // warning) and defers the component, so the client fetches it instead of adopting markup.
  let (state, fetches) = query_default_schema_roundtrip(
    "TierQuery",
    Tier::Pro(3),
    fn(t) {
      match t {
        Free => "free"
        Pro(n) => "pro \{n}"
      }
    },
    verify=false,
  )
  assert_eq(state, "{\"~deferred\":[\"/TierQuery\"],\"~query\":{}}")
  assert_eq(fetches, 1)
  let (state, _) = query_default_schema_roundtrip(
    "FreeTierQuery",
    Tier::Free,
    fn(t) { if t is Free { "free" } else { "pro" } },
    verify=false,
  )
  assert_eq(state, "{\"~deferred\":[\"/FreeTierQuery\"],\"~query\":{}}")
}

///|
priv enum GlobalSubMsg {
  GotKeydown(String)
  GotCustom
}

///|
priv struct GlobalSubEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
  events : @Effect.Provided[@UiHtmlTesting.TestGlobalEvents]
}

///|
impl @Effect.HasScope for GlobalSubEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for GlobalSubEnv with fn test_host_cap(self) {
  self.host
}

///|
impl @UiHtmlTesting.HasTestGlobalEvents for GlobalSubEnv with fn test_global_events_cap(
  self,
) {
  self.events
}

///|
async test "DOM on_document_event and on_custom_event_typed subscriptions dispatch messages into update" {
  let comp : @Ui.UiComp[Unit, Array[String], GlobalSubMsg, @Effect.NoEnv] = @UiHtml.component(
    "GlobalSubComp",
    init=fn(ctx) { ctx.set([]) },
    update=fn(ctx, msg) {
      let next = ctx.model().copy()
      match msg {
        GotKeydown(k) => next.push("key:" + k)
        GotCustom => next.push("custom:ping")
      }
      ctx.set(next)
    },
    subscriptions=fn(_m, _p) {
      [
        @UiHtml.on_document_event("keydown", fn(ev) {
          Some(GotKeydown(ev.key()))
        }),
        @UiHtml.on_custom_event_typed("ping", fn(_) { Some(GotCustom) }),
      ]
    },
    view=fn(h, log) { @UiHtml.div(h).text_child(log.join(",")) },
  )
  let prog : @Effect.Effect[Array[String], Error, GlobalSubEnv] = @Effect.gen(g => {
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    @UiTesting.test_host_settle().bind(g)
    let _ = @UiHtmlTesting.test_global_events_fire("document", "keydown").bind(
      g,
    )
    let _ = @UiHtmlTesting.test_global_events_fire_custom_event("ping").bind(g)
    @UiTesting.test_host_settle().bind(g)
    root.model()
  })
  let host_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let ev_layer : @Effect.Layer[
    @Effect.Provided[@UiHtmlTesting.TestGlobalEvents],
    Error,
    @Effect.NoEnv,
  ] = @UiHtmlTesting.test_global_events_layer()
  let combined : @Effect.Layer[
    (
      @UiTesting.TestHostProvided,
      @Effect.Provided[@UiHtmlTesting.TestGlobalEvents],
    ),
    Error,
    @Effect.NoEnv,
  ] = host_layer.merge2(ev_layer, fn(h, ev) { (h, ev) })
  let events_log = @Async.wait(
    prog
    .scoped_some(fn(
      p : (
        @UiTesting.TestHostProvided,
        @Effect.Provided[@UiHtmlTesting.TestGlobalEvents],
      ),
      scope,
    ) {
      { scope, host: @UiTesting.HasTestHost::test_host_cap(p.0), events: p.1, }
    })
    .provide_layer_some(combined, fn(_, out) { out }),
  )
  assert_true(events_log.iter().any(fn(s) { s.has_prefix("key:") }))
  assert_true(events_log.contains("custom:ping"))
}

///|
test "UiHtmlTesting: HtmlLocator::role(expanded?), HtmlSceneCursor, and BrowserCase" {
  let toggle : @Ui.UiComp[Unit, Bool, Unit, @Effect.NoEnv] = @UiHtml.component(
    "ExpandToggle",
    init=fn(ctx) { ctx.set(false) },
    update=fn(ctx, _m) { ctx.set(!ctx.model()) },
    view=fn(h, open) {
      @UiHtml.button(h)
      .attr("aria-expanded", if open { "true" } else { "false" })
      .on("click", ())
      .text_child(if open { "Close" } else { "Open" })
    },
  )
  let loc_closed = @UiHtmlTesting.HtmlLocator::role(
    "button",
    name="Open",
    expanded=false,
  )
  let loc_open = @UiHtmlTesting.HtmlLocator::role(
    "button",
    name="Close",
    expanded=true,
  )
  let s = @UiHtmlTesting.HtmlSceneCursor::start(toggle, ())
  let _ = s
    .expect_exists(loc_closed)
    .click(loc_closed)
    .expect_exists(loc_open)
    .expect_text(loc_open, "Close")
  let c = @UiTesting.UiCase::make(name="opened", toggle, (), model=true)
  assert_eq(c.name(), "ExpandToggle/opened")
}
