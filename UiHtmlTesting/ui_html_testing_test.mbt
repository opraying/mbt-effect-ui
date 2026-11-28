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
  let comp : @Ui.UiComp[Unit, Int32, HydrateMsg, @Effect.NoEnv] = @UiHtml.html_component(
    "HydratedCounter",
    model_schema=@Ui.AnySchema::from(@Ui.schema_from_json()),
    init=fn(ctx) { ctx.set(5) },
    update=fn(ctx, msg) {
      match msg {
        Bump => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiHtml.html_div(h)
      .id("ssr-root")
      .children([
        @UiHtml.html_button(h)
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
  let adt_comp : @Ui.UiComp[Unit, SsrAdtModel, SsrAdtMsg, @Effect.NoEnv] = @UiHtml.html_component(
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
      @UiHtml.html_button(h).on("click", AdtBump).text_child(txt)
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
  let base_comp : @Ui.UiComp[String, Int32, Unit, @Effect.NoEnv] = @UiHtml.html_component(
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
      @UiHtml.html_p(h).id("profile-name").text_child(label)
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
async test "TestFiles choose and test_files_dismiss settle pending html_pick commands" {
  let comp : @Ui.UiComp[Unit, String, FilesMsg, @Effect.NoEnv] = @UiHtml.html_component(
    "FilePicker",
    init=fn(ctx) { ctx.set("idle") },
    update=fn(ctx, msg) {
      match msg {
        OpenPicker =>
          ctx.run_one(
            @UiHtml.html_pick(fn(picked) { GotFiles(picked) }, accept=[".txt"]),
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
      @UiHtml.html_div(h).children([
        @UiHtml.html_button(h).on("click", OpenPicker).text_child("Attach"),
        @UiHtml.html_span(h).text_child(status),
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
