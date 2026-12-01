///|
enum NativeMsg {
  Inc
}

///|
async test "UiNative component mounts and renders view/text/scroll/input on TestHost" {
  let inp_ref : @Ui.ElemRef[@UiNative.NativeNode] = @Ui.elem_ref("search")
  let comp : @Ui.UiComp[Unit, Int32, NativeMsg, @Effect.NoEnv] = @UiNative.component(
    "NativeCounter",
    init=fn(ctx) { ctx.set(1) },
    update=fn(ctx, msg) {
      match msg {
        Inc => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiNative.view(h).children([
        @UiNative.text(h).text_child("Native:\{count}"),
        @UiNative.scroll(h).children([
          @UiNative.input(h).ref_(inp_ref).attr("value", "hi").to_node(),
        ]),
      ])
    },
  )
  let prog : @Effect.Effect[(Int32, String), Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(comp, ()).bind(g)
      root.send(Inc)
      @UiTesting.test_host_settle().bind(g)
      (root.model(), root.text())
    },
  )
  let (count, txt) = @Async.wait(@UiTesting.run_in_test_host(prog))
  assert_eq(count, 2)
  assert_true(txt.contains("Native:2"))
}
