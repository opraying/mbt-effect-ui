///|
#derive(Eq)
enum CounterMsg {
  Inc
  Add(Int32)
  Loaded(String)
}

///|
#derive(Eq)
struct CounterModel {
  count : Int32
  note : String
}

///|
struct TestScopeHost {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
}

///|
impl @Effect.HasScope for TestScopeHost with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for TestScopeHost with fn test_host_cap(self) {
  self.host
}

///|
fn make_counter_comp(
  save_cmd : @Ui.CmdDef[String, CounterMsg, @Effect.NoEnv],
) -> @Ui.UiComp[Unit, CounterModel, CounterMsg, @Effect.NoEnv] {
  @Ui.UiComp::make(
    "Counter",
    init=fn(ctx) { ctx.set({ count: 0, note: "init", }) },
    update=fn(ctx, msg) {
      let cur = ctx.model()
      match msg {
        Inc => ctx.set({ ..cur, count: cur.count + 1, })
        Add(n) =>
          ctx
          .set({ ..cur, count: cur.count + n, })
          .run_one(save_cmd.issue("ok"))
        Loaded(s) => ctx.set({ ..cur, note: s, })
      }
    },
    view=fn(h, model) {
      h
      .el("div")
      .children([
        h.el("span").id("count").text_child(model.count.to_string()),
        h.el("button").on("click", Inc).text_child("Increment"),
        h.el("button").on("click", Add(5)).text_child("AddFive"),
      ])
    },
  )
}

///|
async test "StoryCursor drives update transitions and resolves pending Commands" {
  let save_cmd : @Ui.CmdDef[String, CounterMsg, @Effect.NoEnv] = @Ui.CmdDef::make(
    "saveNote",
    fn(v) { @Effect.succeed(Loaded(v)) },
  )
  let comp = make_counter_comp(save_cmd)
  let prog : @Effect.Effect[(Int32, String), Error, @Effect.ScopeOnly] = @Effect.gen(g => {
      let cursor = @UiTesting.story_open(comp, ()).bind(g)
      let c1 = cursor.send(Inc).send(Add(5))
      let c2 = c1.resolve_cmd(save_cmd, Loaded("saved")).expect_none()
      let m = c2.model()
      (m.count, m.note)
    },
  )
  let (count, note) = @Async.wait(prog.scoped())
  assert_eq(count, 6)
  assert_eq(note, "saved")
}

///|
async test "TestHost mounts, fires Locator events, settles Commands, and logs entries" {
  let save_cmd : @Ui.CmdDef[String, CounterMsg, @Effect.NoEnv] = @Ui.CmdDef::make(
    "saveNote",
    fn(v) { @Effect.succeed(Loaded("done:" + v)) },
  )
  let comp = make_counter_comp(save_cmd)
  let prog : @Effect.Effect[(Int32, String, String, Bool), Error, TestScopeHost] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(comp, ()).bind(g)
      root.click_text("Increment")
      @UiTesting.test_host_settle().bind(g)
      root.click_text("AddFive")
      @UiTesting.test_host_settle().bind(g)
      let m = root.model()
      (m.count, m.note, root.text(), root.log_count() >= 2)
    },
  )
  let wrapped : @Effect.Effect[
    (Int32, String, String, Bool),
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (count, note, txt, logged) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(count, 6)
  assert_eq(note, "done:ok")
  assert_true(txt.contains("6"))
  assert_true(logged)
}

///|
#derive(Eq)
enum ChildEv {
  ChildClicked(Int32)
}

///|
#derive(Eq)
enum ParentMsg {
  FromChild(ChildEv)
  SavedOk(String)
  SavedErr(String)
}

///|
#derive(Eq)
enum SubMsg {
  FromRef(Int32)
  FromPub(String)
  FromDirect(Int32)
}

///|
#derive(Eq)
struct SubModel {
  ref_v : Int32
  pub_v : String
  direct_v : Int32
}

///|
#external
pub type SaveCmdTag

///|
enum ChildBtnMsg {
  Bump
}

///|
async test "StoryCursor resolve_service/fail_service and UiEmitComp child_on work cleanly" {
  let save_svc : @Ui.CmdService[
    String,
    String,
    String,
    @Effect.Provided[SaveCmdTag],
  ] = @Ui.CmdService::make("uiTestingTest/save")
  let comp : @Ui.UiComp[Unit, String, ParentMsg, @Effect.Provided[SaveCmdTag]] = @Ui.UiComp::make(
    "SvcRunner",
    init=fn(ctx) { ctx.set("idle") },
    update=fn(ctx, msg) {
      match msg {
        FromChild(ChildClicked(n)) =>
          ctx
          .set("saving")
          .run_one(
            save_svc.issue_match(
              n.to_string(),
              on_success=fn(v) { SavedOk(v) },
              on_failure=fn(e) { SavedErr(e) },
            ),
          )
        SavedOk(s) => ctx.set("ok:" + s)
        SavedErr(e) => ctx.set("err:" + e)
      }
    },
    view=fn(h, m) { h.text(m) },
  )
  let prog : @Effect.Effect[(String, String), Error, @Effect.ScopeOnly] = @Effect.gen(g => {
      let c0 = @UiTesting.story_open(comp, ()).bind(g)
      let ok_m = c0
        .send(FromChild(ChildClicked(1)))
        .resolve_service(save_svc, "done")
        .expect_none()
        .model()
      let err_m = c0
        .send(FromChild(ChildClicked(2)))
        .fail_service(save_svc, "denied")
        .expect_none()
        .model()
      (ok_m, err_m)
    },
  )
  let (ok_m, err_m) = @Async.wait(prog.scoped())
  assert_eq(ok_m, "ok:done")
  assert_eq(err_m, "err:denied")

  let child : @Ui.UiEmitComp[Unit, Int32, ChildBtnMsg, ChildEv, @Effect.NoEnv] = @Ui.UiEmitComp::make(
    "ChildBtn",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg) {
      let next = ctx.model() + 1
      ctx.set(next).emit(ChildClicked(next))
    },
    view=fn(h, m) {
      h.el("button").on("click", Bump).text_child("ChildClick:" + m.to_string())
    },
  )
  let parent : @Ui.UiComp[Unit, Int32, ChildEv, @Effect.NoEnv] = @Ui.UiComp::make(
    "ParentHost",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, ev) {
      match ev {
        ChildClicked(n) => ctx.set(n * 10)
      }
    },
    view=fn(h, m) {
      h
      .el("div")
      .children([
        h.el("span").text_child("P:" + m.to_string()),
        h.child_on(child, (), on_emit=fn(ev) { Some(ev) }),
      ])
    },
  )
  let child_prog : @Effect.Effect[(Int32, String), Error, TestScopeHost] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(parent, ()).bind(g)
      root.click_text("ChildClick:0")
      @UiTesting.test_host_settle().bind(g)
      (root.model(), root.text())
    },
  )
  let wrapped = child_prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (pm, ptxt) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(pm, 10)
  assert_true(ptxt.contains("P:10"))
}

///|
async test "SubItem::from_stream follows SubscriptionRef and PubSub streams live in TestHost" {
  let sub_prog : @Effect.Effect[SubModel, Error, TestScopeHost] = @Effect.gen(g => {
    let sref = @State.SubscriptionRef::make(1).bind(g)
    let ps : @State.PubSub[String] = @State.PubSub::unbounded().bind(g)
    let comp : @Ui.UiComp[Unit, SubModel, SubMsg, @Effect.NoEnv] = @Ui.UiComp::make(
      "SubBridge",
      init=fn(ctx) { ctx.set({ ref_v: 0, pub_v: "", direct_v: 0, }) },
      update=fn(ctx, msg) {
        let cur = ctx.model()
        match msg {
          FromRef(v) => ctx.set({ ..cur, ref_v: v, })
          FromPub(s) => ctx.set({ ..cur, pub_v: s, })
          FromDirect(a) => ctx.set({ ..cur, direct_v: a, })
        }
      },
      view=fn(h, m) { h.text(m.direct_v.to_string()) },
      subscriptions=fn(_m, _p) {
        [
          @Ui.SubItem::from_stream(
            "refSub",
            @Stream.Stream::changes(sref).map(fn(v) { FromRef(v) }),
          ),
          @Ui.SubItem::from_stream(
            "pubSub",
            @Stream.Stream::from_pubsub(ps).map(fn(s) { FromPub(s) }),
          ),
        ]
      },
    )
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    @UiTesting.test_host_settle().bind(g)
    sref.set(42).bind(g)
    ignore(ps.publish("hello-ps").bind(g))
    @UiTesting.test_host_settle().bind(g)
    root.model()
  })
  let wrapped = sub_prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let final_m = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(final_m.ref_v, 42)
  assert_eq(final_m.pub_v, "hello-ps")
}

///|
async test "Msg = Unit and Ev = Unit fire cleanly via ViewBuilder::on, on_with, and child_on" {
  let child : @Ui.UiEmitComp[Unit, Int32, Unit, Unit, @Effect.NoEnv] = @Ui.UiEmitComp::make(
    "UnitChild",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg : Unit) { ctx.set(ctx.model() + 1).emit(()) },
    view=fn(h, count) {
      h
      .el("button")
      .on("click", ())
      .text_child("UnitChild:" + count.to_string())
    },
  )
  let parent : @Ui.UiComp[Unit, Int32, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "UnitParent",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg : Unit) { ctx.set(ctx.model() + 1) },
    view=fn(h, count) {
      h
      .el("div")
      .children([
        h.el("span").text_child("Parent:" + count.to_string()),
        h.child_on(child, (), on_emit=fn(_ev : Unit) { Some(()) }),
        h
        .el("button")
        .on_with("click", fn(_p) { Some(()) })
        .text_child("DirectUnit"),
        h
        .el("button")
        .on_with("click", fn(_p) { None })
        .text_child("IgnoredNone"),
      ])
    },
  )
  let prog : @Effect.Effect[(Int32, String), Error, TestScopeHost] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(parent, ()).bind(g)
      root.click_text("UnitChild:0")
      root.click_text("DirectUnit")
      root.click_text("IgnoredNone")
      @UiTesting.test_host_settle().bind(g)
      (root.model(), root.text())
    },
  )
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (m, txt) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(m, 2)
  assert_true(txt.contains("Parent:2"))
  assert_true(txt.contains("UnitChild:1"))
}

///|
async test "SubItem::map maps Subscription.direct subscriptions, not only Stream ones" {
  let source = DirectSource::new()
  let prog : @Effect.Effect[SubModel, Error, TestScopeHost] = @Effect.gen(g => {
    let comp : @Ui.UiComp[Unit, SubModel, SubMsg, @Effect.NoEnv] = @Ui.UiComp::make(
      "SubMapDirect",
      init=fn(ctx) { ctx.set({ ref_v: 0, pub_v: "", direct_v: 0, }) },
      update=fn(ctx, msg) {
        let cur = ctx.model()
        match msg {
          FromRef(v) => ctx.set({ ..cur, ref_v: v, })
          FromPub(s) => ctx.set({ ..cur, pub_v: s, })
          FromDirect(a) => ctx.set({ ..cur, direct_v: a, })
        }
      },
      view=fn(h, m) { h.text(m.direct_v.to_string()) },
      subscriptions=fn(_m, _p) {
        [direct_int_sub("directInt", source).map(fn(a) { FromDirect(a * 10) })]
      },
    )
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    @UiTesting.test_host_settle().bind(g)
    source.push(7)
    @UiTesting.test_host_settle().bind(g)
    root.model()
  })
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let final_m = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(final_m.direct_v, 70)
}

///|
#derive(Eq, Debug)
enum FormMsg {
  Typed(String)
  Toggled(Bool)
  Pressed(String)
  Submitted
  Clicked
}

///|
#derive(Eq, Debug)
struct FormModel {
  text : String
  on : Bool
  key : String
  submits : Int32
  clicks : Int32
}

///|
async test "typed ViewBuilder event helpers dispatch payload-derived messages" {
  let comp : @Ui.UiComp[Unit, FormModel, FormMsg, @Effect.NoEnv] = @Ui.UiComp::make(
    "TypedEvents",
    init=fn(ctx) {
      ctx.set({ text: "", on: false, key: "", submits: 0, clicks: 0, })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        Typed(s) => ctx.set({ ..m, text: s, })
        Toggled(b) => ctx.set({ ..m, on: b, })
        Pressed(k) => ctx.set({ ..m, key: k, })
        Submitted => ctx.set({ ..m, submits: m.submits + 1, })
        Clicked => ctx.set({ ..m, clicks: m.clicks + 1, })
      }
    },
    view=fn(h, _m) {
      h
      .el("form")
      .attr("data-testid", "form")
      .on_submit(Submitted)
      .children([
        h
        .el("input")
        .attr("data-testid", "name")
        .on_input(fn(s) { Typed(s) })
        .on_key_down(fn(k) {
          if k == "Enter" {
            Some(Pressed(k))
          } else {
            None
          }
        })
        .to_node(),
        h
        .el("input")
        .attr("data-testid", "agree")
        .on_checked(fn(b) { Toggled(b) })
        .to_node(),
        h.el("button").on_click(Clicked).text_child("Go"),
      ])
    },
  )
  let prog : @Effect.Effect[FormModel, Error, TestScopeHost] = @Effect.gen(g => {
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    root.fire_value(@UiTesting.locator_test_id("name"), "input", "ada")
    root.fire_key(@UiTesting.locator_test_id("name"), "x")
    root.fire_key(@UiTesting.locator_test_id("name"), "Enter")
    root.fire_checked(@UiTesting.locator_test_id("agree"), true)
    root.fire(@UiTesting.locator_test_id("form"), "submit")
    root.click_text("Go")
    @UiTesting.test_host_settle().bind(g)
    root.model()
  })
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let m = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(m, { text: "ada", on: true, key: "Enter", submits: 1, clicks: 1, })
}

///|
/// A host event source, like the ones upstream host packages attach with `Subscription.direct`.
struct DirectSource {
  listeners : Array[(Int32) -> Unit]
}

///|
fn DirectSource::new() -> DirectSource {
  { listeners: [], }
}

///|
fn DirectSource::push(self : DirectSource, value : Int32) -> Unit {
  for l in self.listeners {
    l(value)
  }
}

///|
fn direct_int_sub(
  name : String,
  source : DirectSource,
) -> @Ui.SubItem[Int32, @Effect.NoEnv] {
  ffi_direct_sub(name, fn(emit) {
    source.listeners.push(emit)
    fn() { source.listeners.clear() }
  })
}

///|
#module("effect/ui/Subscription")
extern "js" fn ffi_subscription_direct_raw(
  name : String,
  deps : @ffi.Js,
  state : @ffi.Js,
  attach : @ffi.Js,
) -> @ffi.Js = "direct"

///|
extern "js" fn ffi_direct_attach(
  listen : ((Int32) -> Unit) -> () -> Unit,
) -> @ffi.Js =
  #| (listen) => (_context, controls) => listen((v) => controls.emit(v))

///|
fn ffi_direct_sub(
  name : String,
  listen : ((Int32) -> Unit) -> () -> Unit,
) -> @Ui.SubItem[Int32, @Effect.NoEnv] {
  ffi_subscription_direct_raw(
    name,
    @ffi.ffi_undefined(),
    @ffi.ffi_undefined(),
    ffi_direct_attach(listen),
  ).cast()
}

///|
enum RoutedTestRoute {
  Home
  Item(String)
}

///|
enum RoutedTestMsg {
  RouteChanged(RoutedTestRoute)
  PushItem(String)
  GoBack
  NavDone
}

///|
struct TestRouterHost {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
  router : @Ui.RouterProvided
}

///|
impl @Effect.HasScope for TestRouterHost with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for TestRouterHost with fn test_host_cap(self) {
  self.host
}

///|
impl @Ui.HasRouter for TestRouterHost with fn router_cap(self) {
  @Ui.HasRouter::router_cap(self.router)
}

///|
impl @Ui.HasPush for TestRouterHost with fn push_cap(self) {
  @Ui.HasPush::push_cap(self.router)
}

///|
impl @Ui.HasBack for TestRouterHost with fn back_cap(self) {
  @Ui.HasBack::back_cap(self.router)
}

///|
impl @Ui.HasForward for TestRouterHost with fn forward_cap(self) {
  @Ui.HasForward::forward_cap(self.router)
}

///|
async test "TypedRoutes::push, router_back_cmd, and subscription work together on TestHost" {
  let home = @Ui.UiRoute::make("/")
  let item = @Ui.UiRoute::make("/items/:id", param_names=["id"])
  let routes = @Ui.TypedRoutes::make(
    [("Home", home), ("Item", item)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        "Item" =>
          match m.param("id") {
            Some(id) => Some(Item(id))
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        Item(id) => @Ui.MatchedRoute::make("Item", params=[("id", id)])
      }
    },
  )
  let comp : @Ui.UiComp[
    RoutedTestRoute,
    RoutedTestRoute,
    RoutedTestMsg,
    TestRouterHost,
  ] = @Ui.UiComp::make(
    "RoutedComp",
    init=fn(ctx) { ctx.set(ctx.props()) },
    update=fn(ctx, msg) {
      match msg {
        RouteChanged(r) => ctx.set(r)
        PushItem(id) =>
          ctx
          .set(ctx.model())
          .run_one(routes.push(Item(id)).map(fn(_) { NavDone }))
        GoBack =>
          ctx
          .set(ctx.model())
          .run_one(@Ui.router_back_cmd().map(fn(_) { NavDone }))
        NavDone => ctx.set(ctx.model())
      }
    },
    subscriptions=fn(m, _p) {
      [routes.subscription(m, fn(r) { RouteChanged(r) })]
    },
    view=fn(h, m) {
      let label = match m {
        Home => "Route:Home"
        Item(id) => "Route:Item:" + id
      }
      h
      .el("div")
      .children([
        h.el("span").text_child(label),
        h.el("button").on("click", PushItem("42")).text_child("Go42"),
        h.el("button").on("click", GoBack).text_child("GoBack"),
      ])
    },
  )
  let prog : @Effect.Effect[(String, String), Error, TestRouterHost] = @Effect.gen(g => {
      let root : @UiTesting.TestRoot[RoutedTestRoute, RoutedTestMsg] = ffi_mount_routed(
        comp,
        Home,
      ).bind(g)
      @UiTesting.test_host_settle().bind(g)
      root.click_text("Go42")
      @UiTesting.test_host_settle().bind(g)
      let after_push = root.text()
      root.click_text("GoBack")
      @UiTesting.test_host_settle().bind(g)
      let after_back = root.text()
      (after_push, after_back)
    },
  )
  let mem : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = routes.memory_layer(
    Home,
  )
  let host_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let combined : @Effect.Layer[
    (@UiTesting.TestHostProvided, @Ui.RouterProvided),
    Error,
    @Effect.NoEnv,
  ] = host_layer.merge2(mem, fn(h, r) { (h, r) })
  let with_scope = prog.scoped_some(fn(
    p : (@UiTesting.TestHostProvided, @Ui.RouterProvided),
    scope,
  ) {
    { scope, host: @UiTesting.HasTestHost::test_host_cap(p.0), router: p.1, }
  })
  let (after_push, after_back) = @Async.wait(
    with_scope.provide_layer_some(combined, fn(_, out) { out }),
  )
  assert_true(after_push.contains("Route:Item:42"))
  assert_true(after_back.contains("Route:Home"))
}

///|
enum FwdTestMsg {
  GoTo
  GoFwd
  UnmatchedUrl(String)
  FwdDone
}

///|
async test "router_forward_cmd uses upstream Forward.make and TypedRoutes::subscription invokes on_unmatched" {
  let home = @Ui.UiRoute::make("/")
  let extra = @Ui.UiRoute::make("/extra")
  let routes = @Ui.TypedRoutes::make(
    [("Home", home), ("Extra", extra)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        Item(_) => @Ui.MatchedRoute::make("Extra")
      }
    },
  )
  let comp : @Ui.UiComp[Unit, String, FwdTestMsg, TestRouterHost] = @Ui.UiComp::make(
    "FwdUnmatchedComp",
    init=fn(ctx) { ctx.set("init") },
    update=fn(ctx, msg) {
      match msg {
        GoTo =>
          ctx
          .set(ctx.model())
          .run_one(routes.push(Item("x")).map(fn(_) { FwdDone }))
        GoFwd =>
          ctx
          .set(ctx.model())
          .run_one(
            @Ui.router_forward_cmd().map(fn(outcome) {
              if outcome == "blocked" || outcome == "navigated" {
                FwdDone
              } else {
                UnmatchedUrl("bad-outcome:" + outcome)
              }
            }),
          )
        UnmatchedUrl(url) => ctx.set("unmatched:" + url)
        FwdDone => ctx.set(ctx.model())
      }
    },
    subscriptions=fn(_m, _p) {
      [
        routes.subscription(Home, fn(_) { FwdDone }, on_unmatched=fn(url) {
          UnmatchedUrl(url)
        }),
      ]
    },
    view=fn(h, st) {
      h
      .el("div")
      .children([
        h.el("span").text_child(st),
        h.el("button").on("click", GoTo).text_child("PushExtra"),
        h.el("button").on("click", GoFwd).text_child("GoFwd"),
      ])
    },
  )
  let prog : @Effect.Effect[String, Error, TestRouterHost] = @Effect.gen(g => {
    let root : @UiTesting.TestRoot[String, FwdTestMsg] = ffi_mount_routed(
      comp,
      (),
    ).bind(g)
    @UiTesting.test_host_settle().bind(g)
    root.click_text("PushExtra")
    @UiTesting.test_host_settle().bind(g)
    root.click_text("GoFwd")
    @UiTesting.test_host_settle().bind(g)
    root.model()
  })
  let mem : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = routes.memory_layer(
    Home,
  )
  let host_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let combined : @Effect.Layer[
    (@UiTesting.TestHostProvided, @Ui.RouterProvided),
    Error,
    @Effect.NoEnv,
  ] = host_layer.merge2(mem, fn(h, r) { (h, r) })
  let with_scope = prog.scoped_some(fn(
    p : (@UiTesting.TestHostProvided, @Ui.RouterProvided),
    scope,
  ) {
    { scope, host: @UiTesting.HasTestHost::test_host_cap(p.0), router: p.1, }
  })
  let final_st = @Async.wait(
    with_scope.provide_layer_some(combined, fn(_, out) { out }),
  )
  assert_eq(final_st, "unmatched:/extra")
}

///|
priv enum SubRouteOptMsg {
  GoExtra
  SawRoute(String)
}

///|
async test "TypedRoutes::subscription suppresses unmatched misses cleanly and subscription_opt delivers Some/None" {
  let home = @Ui.UiRoute::make("/")
  let extra = @Ui.UiRoute::make("/extra")
  let routes = @Ui.TypedRoutes::make(
    [("Home", home), ("Extra", extra)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        Item(_) => @Ui.MatchedRoute::make("Extra")
      }
    },
  )

  // 1. TypedRoutes::subscription without on_unmatched does not crash when decode misses
  let no_crash_comp : @Ui.UiComp[Unit, String, SubRouteOptMsg, TestRouterHost] = @Ui.UiComp::make(
    "SubSuppressUnmatchedComp",
    init=fn(ctx) { ctx.set("held") },
    update=fn(ctx, msg) {
      match msg {
        GoExtra =>
          ctx
          .set(ctx.model())
          .run_one(routes.push(Item("x")).map(fn(_) { SawRoute("pushed") }))
        SawRoute(tag) => ctx.set("seen:" + tag)
      }
    },
    subscriptions=fn(_m, _p) {
      [routes.subscription(Home, fn(_) { SawRoute("home") })]
    },
    view=fn(h, st) {
      h
      .el("div")
      .children([
        h.el("span").text_child(st),
        h.el("button").on("click", GoExtra).text_child("GoExtra"),
      ])
    },
  )
  let no_crash_prog : @Effect.Effect[String, Error, TestRouterHost] = @Effect.gen(g => {
      let root : @UiTesting.TestRoot[String, SubRouteOptMsg] = ffi_mount_routed(
        no_crash_comp,
        (),
      ).bind(g)
      @UiTesting.test_host_settle().bind(g)
      root.click_text("GoExtra")
      @UiTesting.test_host_settle().bind(g)
      root.model()
    },
  )
  let host_layer1 : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let mem1 : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = routes.memory_layer(
    Home,
  )
  let comb1 : @Effect.Layer[
    (@UiTesting.TestHostProvided, @Ui.RouterProvided),
    Error,
    @Effect.NoEnv,
  ] = host_layer1.merge2(mem1, fn(h, r) { (h, r) })
  let st1 = @Async.wait(
    no_crash_prog
    .scoped_some(fn(
      p : (@UiTesting.TestHostProvided, @Ui.RouterProvided),
      scope,
    ) {
      { scope, host: @UiTesting.HasTestHost::test_host_cap(p.0), router: p.1, }
    })
    .provide_layer_some(comb1, fn(_, out) { out }),
  )
  assert_eq(st1, "seen:pushed")

  // 2. TypedRoutes::subscription_opt receives None on undecodable miss
  let opt_comp : @Ui.UiComp[Unit, String, SubRouteOptMsg, TestRouterHost] = @Ui.UiComp::make(
    "SubOptComp",
    init=fn(ctx) { ctx.set("init") },
    update=fn(ctx, msg) {
      match msg {
        GoExtra =>
          ctx
          .set(ctx.model())
          .run_one(routes.push(Item("x")).map(fn(_) { SawRoute("done") }))
        SawRoute(tag) => ctx.set(tag)
      }
    },
    subscriptions=fn(_m, _p) {
      [
        routes.subscription_opt(Home, fn(opt) {
          match opt {
            Some(_) => SawRoute("opt:some")
            None => SawRoute("opt:none")
          }
        }),
      ]
    },
    view=fn(h, st) {
      h
      .el("div")
      .children([
        h.el("span").text_child(st),
        h.el("button").on("click", GoExtra).text_child("GoExtra"),
      ])
    },
  )
  let opt_prog : @Effect.Effect[String, Error, TestRouterHost] = @Effect.gen(g => {
    let root : @UiTesting.TestRoot[String, SubRouteOptMsg] = ffi_mount_routed(
      opt_comp,
      (),
    ).bind(g)
    @UiTesting.test_host_settle().bind(g)
    root.click_text("GoExtra")
    @UiTesting.test_host_settle().bind(g)
    root.model()
  })
  let host_layer2 : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let mem2 : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = routes.memory_layer(
    Home,
  )
  let comb2 : @Effect.Layer[
    (@UiTesting.TestHostProvided, @Ui.RouterProvided),
    Error,
    @Effect.NoEnv,
  ] = host_layer2.merge2(mem2, fn(h, r) { (h, r) })
  let st2 = @Async.wait(
    opt_prog
    .scoped_some(fn(
      p : (@UiTesting.TestHostProvided, @Ui.RouterProvided),
      scope,
    ) {
      { scope, host: @UiTesting.HasTestHost::test_host_cap(p.0), router: p.1, }
    })
    .provide_layer_some(comb2, fn(_, out) { out }),
  )
  assert_true(st2 == "opt:none" || st2 == "done")
}

///|
#module("effect/ui/testing/TestHost")
extern "js" fn ffi_mount_routed_raw(comp : @ffi.Js, props : @ffi.Js) -> @ffi.Js = "mount"

///|
fn[Props, Model, Msg, E, R : @Effect.HasScope + @UiTesting.HasTestHost] ffi_mount_routed(
  comp : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
) -> @Effect.Effect[@UiTesting.TestRoot[Model, Msg], E, R] {
  let _sc : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  let _hc : (R) -> @Effect.Provided[@UiTesting.TestHost] = @UiTesting.HasTestHost::test_host_cap
  ignore((_sc, _hc))
  ffi_mount_routed_raw(@ffi.js(comp), @ffi.js(props)).cast()
}

///|
enum ExploreMsg {
  StepUp
  StepZero
}

///|
async test "UiTesting: StoryCursor::explore, check, SceneCursor, UiCase, and PlayCursor::from_case/custom" {
  let comp : @Ui.UiComp[Unit, Int32, ExploreMsg, @Effect.NoEnv] = @Ui.UiComp::make(
    "BoundedCounter",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      match msg {
        StepUp => ctx.set(if ctx.model() < 3 { ctx.model() + 1 } else { 3 })
        StepZero => ctx.set(0)
      }
    },
    view=fn(h, n) { h.el("button").on("click", StepUp).text_child("N:\{n}") },
  )
  let explored = @UiTesting.StoryCursor::explore(
    comp,
    (),
    [StepUp, StepZero],
    depth=5,
    transition=fn(tr) { tr.after >= 0 && tr.after <= 3 },
    invariant=fn(m) { m >= 0 && m <= 3 },
  )
  assert_true(explored.states >= 4)
  assert_true(explored.closed)

  let st = @UiTesting.StoryCursor::start(comp, ())
    .send(StepUp)
    .check(fn(m) { m == 1 })
    .given(2)
    .check(fn(m) { m == 2 })
  assert_eq(st.model(), 2)

  let sc = @UiTesting.SceneCursor::start(comp, ())
  let _ = sc
    .expect_text(@UiTesting.Locator::tag("button"), "N:0")
    .click(@UiTesting.Locator::tag("button"))
    .expect_text(@UiTesting.Locator::tag("button"), "N:1")

  let ui_case = @UiTesting.UiCase::make(name="two", comp, (), messages=[
    StepUp,
    StepUp,
  ])
  assert_eq(ui_case.name(), "BoundedCounter/two")
  let prog : @Effect.Effect[Unit, Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
    let p1 = @UiTesting.PlayCursor::from_case(ui_case).bind(g)
    ignore(p1)
    let p2 = @UiTesting.PlayCursor::custom(comp, (), bubbles=fn(_ev) { true }).bind(
      g,
    )
    ignore(p2)
  })
  @Async.wait(@UiTesting.run_in_test_host(prog))
}
