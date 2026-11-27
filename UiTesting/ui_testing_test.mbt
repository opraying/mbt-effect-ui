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
