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
  let _quit_cmd : @Ui.IssuedCmd[TuiMsg, @Effect.NoEnv] = @UiOpenTui.quit_cmd()
  ignore(_quit_cmd)
  let comp : @Ui.UiComp[Unit, Int32, TuiMsg, @Effect.NoEnv] = @UiOpenTui.component(
    "TuiCounter",
    init=fn(ctx) { ctx.set(10) },
    update=fn(ctx, msg) {
      match msg {
        Up => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiOpenTui.box(h).children([
        @UiOpenTui.text(h).text_child("TUI:" + count.to_string()),
        @UiOpenTui.scrollbox(h).children([
          @UiOpenTui.input(h).attr("value", "ready").to_node(),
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

  let pos_xy = @UiOpenTui.ScrollPosition::make(x=0, y=5)
  let pos_num = @UiOpenTui.ScrollPosition::from_int(12)
  let sbox_ref : @Ui.ElemRef[@UiOpenTui.ScrollBoxRenderable] = @Ui.elem_ref(
    "scroll-main",
  )
  let _scroll1 = @UiOpenTui.open_tui_command_scroll_to(sbox_ref, pos_xy, fn(
    _f,
  ) {
    Up
  })
  let _scroll2 = @UiOpenTui.open_tui_command_scroll_by(sbox_ref, pos_num, fn(
    _f,
  ) {
    Up
  })
  let _h1 = @UiOpenTui.Handler::from_msg(Up)
  let _h2 = @UiOpenTui.Handler::from_fn(fn(ev) {
    if ev.key() == "k" {
      Some(Up)
    } else {
      None
    }
  })
  let _sub = @UiOpenTui.open_tui_subscription_on_key_press(_h2)
  let _cw : @Ui.IssuedCmd[TuiMsg, @Effect.NoEnv] = @UiOpenTui.write_clipboard_text(
    "copied",
    fn(_status) { Up },
  )
  let _cr : @Ui.IssuedCmd[TuiMsg, @Effect.NoEnv] = @UiOpenTui.read_clipboard_text(fn(
      _status,
      _txt,
    ) {
      Up
    },
  )
  let _cc : @Ui.IssuedCmd[TuiMsg, @Effect.NoEnv] = @UiOpenTui.clear_clipboard(fn(
    _status,
  ) {
    Up
  })
  let _qc : @Ui.IssuedCmd[TuiMsg, @Effect.NoEnv] = @UiOpenTui.quit_cmd()
}
