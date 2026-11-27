///|
enum KitMsg {
  Pressed
}

///|
struct KitEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
}

///|
impl @Effect.HasScope for KitEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for KitEnv with fn test_host_cap(self) {
  self.host
}

///|
test "Typeahead search steps match prefix, disabled skipping, and VirtualList window bounds" {
  let items = [
    @UiKit.typeahead_item("a", "Alpha"),
    @UiKit.typeahead_item("b", "Beta", disabled=true),
    @UiKit.typeahead_item("g", "Gamma"),
  ]
  let st0 = @UiKit.typeahead_initial()
  let (st1, idx1) = @UiKit.typeahead_advance(st0, "g", items)
  assert_eq(idx1, 2)
  assert_true(
    @UiKit.typeahead_is_typing(typed=st1.0, typed_from=st1.1, matched=st1.2),
  )
  let reset_st = @UiKit.typeahead_reset(
    typed=st1.0,
    typed_from=st1.1,
    matched=st1.2,
  )
  assert_eq(reset_st.typed(), "")
  let (win_start, win_end) = @UiKit.virtual_list_window(
    100,
    20.0,
    200.0,
    100.0,
    overscan=1,
  )
  assert_eq(win_start, 9)
  assert_eq(win_end, 16)
}

///|
async test "kit_button_view renders and fires click inside TestHost" {
  let comp : @Ui.UiComp[Unit, Int32, KitMsg, @Effect.NoEnv] = @Ui.UiComp::make(
    "KitBtn",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      match msg {
        Pressed => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      h
      .el("div")
      .children([
        @UiKit.kit_button_view(
          h,
          "Click:" + count.to_string(),
          on_press=Pressed,
        ),
        @UiKit.kit_button_view(h, "Locked", disabled=true),
      ])
    },
  )
  let prog : @Effect.Effect[(Int32, String), Error, KitEnv] = @Effect.gen(g => {
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    root.click_text("Click:0")
    @UiTesting.test_host_settle().bind(g)
    (root.model(), root.text())
  })
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (count, txt) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(count, 1)
  assert_true(txt.contains("Click:1"))
}
