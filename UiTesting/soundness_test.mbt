// Runtime soundness at the MoonBit <-> JS boundary.
//
// MoonBit `()` is JS `undefined`, which @effect/ui treats as "no message" in event handlers
// (upstream design, not a bug). These tests pin that a `Unit` value survives every path a value
// can take: events, Commands, Subscriptions, direct sends, query args/values, and Story steps.

///|
#external
type UnitApi

///|
fn unit_component(
  hub : @State.PubSub[Unit],
) -> (
  @Ui.UiComp[Unit, Int32, Unit, @Effect.NoEnv],
  @Ui.CmdService[Unit, Unit, @Effect.NoError, @Effect.Provided[UnitApi]],
  @Ui.QuerySlot[Unit, Int32, Unit, @Effect.NoError],
) {
  let svc : @Ui.CmdService[
    Unit,
    Unit,
    @Effect.NoError,
    @Effect.Provided[UnitApi],
  ] = @Ui.CmdService::make("soundness/unit")
  let q : @Ui.BoundQuery[Unit, Unit, @Effect.NoError] = @Ui.BoundQuery::make(
    "soundness/unitQuery",
    fn(_) { @Effect.succeed(()) },
  )
  let slot : @Ui.QuerySlot[Unit, Int32, Unit, @Effect.NoError] = q.slot("u", fn(
    _,
    _,
  ) {
    Some(())
  })
  let comp : @Ui.UiComp[Unit, Int32, Unit, @Effect.Provided[UnitApi]] = @Ui.UiComp::make(
    "UnitEverywhere",
    init=fn(ctx) {
      ctx
      .set(0)
      .run_one(
        svc.issue_match((), on_success=fn(_) { () }, on_failure=fn(_) { () }),
      )
    },
    update=fn(ctx, _) { ctx.set(ctx.model() + 1) },
    view=fn(h, n) {
      let q_text = match slot.read(h).view() {
        @Atom.Success(_) => "q:ok"
        @Atom.Initial => "q:loading"
        @Atom.Failure(_, ..) => "q:failed"
      }
      h
      .el("div")
      .children([
        h.el("button").on_click(()).text_child("tap"),
        h.el("span").text_child("n=\{n} \{q_text}"),
      ])
    },
    queries=[slot.decl()],
    subscriptions=fn(_, _) {
      [
        @Ui.SubItem::from_stream(
          "unit/pubsub",
          @Stream.Stream::from_pubsub(hub),
        ),
      ]
    },
  )
  (
    comp.provide(svc.to_layer(fn(_) { @Effect.succeed(()) })).provide_query(q),
    svc,
    slot,
  )
}

///|
async test "Unit messages reach update from commands, events, subscriptions, and sends" {
  let prog : @Effect.Effect[Array[String], Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let hub : @State.PubSub[Unit] = @State.PubSub::unbounded().bind(g)
      let (comp, _, _) = unit_component(hub)
      let log = []
      let root = @UiTesting.mount_test_root(comp, ()).bind(g)
      @UiTesting.test_host_settle().bind(g)
      log.push("command: " + root.text())
      root.click_text("tap")
      @UiTesting.test_host_settle().bind(g)
      log.push("event: " + root.text())
      hub.publish(()).bind(g) |> ignore
      @UiTesting.test_host_settle().bind(g)
      log.push("subscription: " + root.text())
      root.send(())
      @UiTesting.test_host_settle().bind(g)
      log.push("send: " + root.text())
      log
    },
  )
  let log = @Async.wait(@UiTesting.run_in_test_host(prog))
  inspect(
    log.join("\n"),
    content=(
      #|command: tapn=1 q:ok
      #|event: tapn=2 q:ok
      #|subscription: tapn=3 q:ok
      #|send: tapn=4 q:ok
    ),
  )
}

///|
async test "Story settles Unit-valued queries and Unit service results" {
  let prog : @Effect.Effect[(Int32, Int32, Int32), Error, @Effect.ScopeOnly] = @Effect.gen(g => {
      let hub : @State.PubSub[Unit] = @State.PubSub::unbounded().bind(g)
      let (comp, svc, slot) = unit_component(hub)
      let c0 = @UiTesting.story_open(comp, ()).bind(g).loaded(slot, ())
      let a = c0.model()
      let c1 = c0.resolve_service(svc, ())
      let b = c1.model()
      let c = c1.send(()).model()
      (a, b, c)
    },
  )
  assert_eq(@Async.wait(prog.scoped()), (0, 1, 2))
}

///|
#external
type BumpApi

///|
fn bump_component(
  run : (Int32) -> @Effect.Effect[Int32, String, @Effect.NoEnv],
) -> @Ui.UiComp[Unit, String, Int32, @Effect.NoEnv] {
  let q : @Ui.BoundQuery[Unit, Int32, @Effect.NoError] = @Ui.BoundQuery::make(
    "soundness/counter",
    fn(_) { @Effect.succeed(10) },
  )
  let slot : @Ui.QuerySlot[Unit, String, Int32, @Effect.NoError] = q.slot(
    "counter",
    fn(_, _) { Some(()) },
  )
  let bump : @Ui.CmdService[Int32, Int32, String, @Effect.Provided[BumpApi]] = @Ui.CmdService::make(
    "soundness/bump",
    optimistic=fn(n) { [q.patch((), fn(v) { v + n })] },
  )
  let comp : @Ui.UiComp[Unit, String, Int32, @Effect.Provided[BumpApi]] = @Ui.UiComp::make(
    "Bump",
    init=fn(ctx) { ctx.set("idle") },
    update=fn(ctx, n) {
      if n > 0 {
        ctx
        .set("pending")
        .run_one(
          bump.issue_match(n, on_success=fn(_) { 0 }, on_failure=fn(_) { -1 }),
        )
      } else if n == 0 {
        ctx.set("saved")
      } else {
        ctx.set("failed")
      }
    },
    view=fn(h, status) {
      let v = match slot.read(h).value() {
        Some(v) => v.to_string()
        None => "-"
      }
      h
      .el("div")
      .children([
        h.el("button").on_click(5).text_child("bump"),
        h.el("span").text_child("v=\{v} \{status}"),
      ])
    },
    queries=[slot.decl()],
  )
  comp.provide(bump.to_layer(run)).provide_query(q)
}

///|
fn bump_session(
  comp : @Ui.UiComp[Unit, String, Int32, @Effect.NoEnv],
) -> @Effect.Effect[Array[String], Error, @UiTesting.TestHostEnv] {
  @Effect.gen(g => {
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    @UiTesting.test_host_settle().bind(g)
    let before = root.text()
    root.click_text("bump")
    @UiTesting.test_host_settle().bind(g)
    [before, root.text()]
  })
}

///|
async test "optimistic patch shows while the command runs" {
  let comp = bump_component(fn(_) { @Effect.never() })
  let log = @Async.wait(@UiTesting.run_in_test_host(bump_session(comp)))
  assert_eq(log, ["bumpv=10 idle", "bumpv=15 pending"])
}

///|
async test "optimistic patch rolls back when the command fails" {
  let comp = bump_component(fn(_) { @Effect.fail("rejected") })
  let log = @Async.wait(@UiTesting.run_in_test_host(bump_session(comp)))
  assert_eq(log, ["bumpv=10 idle", "bumpv=10 failed"])
}

///|
struct Prefix {
  text : String
}

///|
impl @Effect.ServiceTag for Prefix with fn service_id() {
  "soundness/Prefix"
}

///|
async test "to_layer_effect fetcher dependencies become the component's requirement" {
  let q : @Ui.QueryKey[Unit, String, @Effect.NoError] = @Ui.QueryKey::make(
    "soundness/prefixed",
  )
  let slot : @Ui.QuerySlot[Unit, Unit, String, @Effect.NoError] = q.slot("p", fn(
    _,
    _,
  ) {
    Some(())
  })
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "Prefixed",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(h, _) { h.text(slot.read(h).value().unwrap_or("-")) },
    queries=[slot.decl()],
  )
  // The fetcher Layer needs `Prefix`, so the provided component requires `Provided[Prefix]`...
  let needs_prefix : @Ui.UiComp[Unit, Unit, Unit, @Effect.Provided[Prefix]] = comp.provide(
    q.to_layer_effect(
      @Effect.service(fn(p : @Effect.Provided[Prefix]) { p }).map(fn(prefix) {
        fn(_u : Unit) { @Effect.succeed(prefix.text + "ok") }
      }),
    ),
  )
  // ...and only a component with `Prefix` provided can be mounted.
  let ready = needs_prefix.provide(@Effect.Layer::succeed({ text: "prefix:", }))
  let prog : @Effect.Effect[String, Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(ready, ()).bind(g)
      @UiTesting.test_host_settle().bind(g)
      root.text()
    },
  )
  assert_eq(@Async.wait(@UiTesting.run_in_test_host(prog)), "prefix:ok")
}

///|
extern "js" fn ffi_throw_js_view_error(
  msg : String,
) -> @Ui.ViewNode[Unit, @Effect.NoEnv] =
  #| (msg) => { throw new TypeError(msg); }

///|
async test "Error-channel soundness: throwing JS view normalizes to UpstreamError without crashing" {
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "ThrowingViewComp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_h, _) { ffi_throw_js_view_error("raw js view boom") },
  )
  let catch_prog : @Effect.Effect[String, Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let _root = @UiTesting.mount_test_root(comp, ()).bind(g)
      let res = @UiTesting.test_host_settle()
        .map(fn(_) { "unexpected ok" })
        .catch_(fn(
          e : Error,
        ) -> @Effect.Effect[String, Error, @UiTesting.TestHostEnv] {
          @Effect.succeed(e.to_string())
        })
        .bind(g)
      res
    },
  )
  let msg = @Async.wait(@UiTesting.run_in_test_host(catch_prog))
  assert_true(msg.contains("raw js view boom"))

  let wait_prog : @Effect.Effect[Unit, Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let _root = @UiTesting.mount_test_root(comp, ()).bind(g)
      @UiTesting.test_host_settle().bind(g)
    },
  )
  let wait_msg = try {
    @Async.wait(@UiTesting.run_in_test_host(wait_prog))
    "unexpected ok"
  } catch {
    e => e.to_string()
  }
  assert_true(wait_msg.contains("raw js view boom"))
}
