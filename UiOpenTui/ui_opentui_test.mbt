///|
enum TuiMsg {
  Up
}

///|
struct TuiEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
}

///|
impl @Effect.HasScope for TuiEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for TuiEnv with fn test_host_cap(self) {
  self.host
}

///|
async test "OpenTui component mounts and renders box/text on TestHost" {
  let _quit_cmd : @Ui.UiAny = @ffi.js(@UiOpenTui.open_tui_command_quit()).cast()
  ignore(_quit_cmd)
  let comp : @Ui.UiComp[Unit, Int32, TuiMsg, @Effect.NoEnv] = @UiOpenTui.opentui_make_component(
    "TuiCounter",
    init=fn(ctx) { ctx.set(10) },
    update=fn(ctx, msg) {
      match msg {
        Up => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiOpenTui.ot_box(h).children([
        @UiOpenTui.ot_text(h).text_child("TUI:" + count.to_string()),
        @UiOpenTui.ot_scrollbox(h).children([
          @UiOpenTui.ot_input(h).attr("value", "ready").to_node(),
        ]),
      ])
    },
  )
  let prog : @Effect.Effect[(Int32, String), Error, TuiEnv] = @Effect.gen(g => {
    let root = @UiTesting.mount_test_root(comp, ()).bind(g)
    root.send(Up)
    @UiTesting.test_host_settle().bind(g)
    (root.model(), root.text())
  })
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (count, text) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(count, 11)
  assert_true(text.contains("TUI:11"))
}
