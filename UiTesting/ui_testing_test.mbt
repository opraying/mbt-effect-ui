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
#module("@effect/ui/Subscription")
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
