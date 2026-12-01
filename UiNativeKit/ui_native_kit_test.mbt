///|
enum NkMsg {
  Pressed
  Moved(Double)
  Closed
}

///|
async test "UiNativeKit builders and Animation expressions render cleanly on TestHost" {
  let _t0 = @UiNativeKit.anim_immediate()
  let _t1 = @UiNativeKit.anim_timing(duration_ms=200.0)
  let _t2 = @UiNativeKit.anim_spring()
  let a0 = @UiNativeKit.anim_scroll("scrollY", axis="y")
  let a1 = @UiNativeKit.anim_const(10.0)
  let _sum = a0
    .add(a1)
    .multiply(@UiNativeKit.anim_const(2.0))
    .diff_clamp(min=0.0, max=100.0)
    .interpolate(input_range=[0.0, 100.0], output_range=[0.0, 1.0])

  let comp : @Ui.UiComp[Unit, Int32, NkMsg, @Effect.NoEnv] = @UiNative.component(
    "NativeKitShowcase",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      match msg {
        Pressed => ctx.set(ctx.model() + 1)
        Moved(dx) => ctx.set(ctx.model() + dx.to_int())
        Closed => ctx.set(0)
      }
    },
    view=fn(h, n) {
      @UiNativeKit.safe_area(h).children([
        @UiNativeKit.pressable(h, on_press=Pressed).children([
          @UiNative.text(h).text_child("Tap:\{n}"),
        ]),
        @UiNativeKit.pan(h, on_move=fn(p) { Some(Moved(p.dx)) }).children([
          @UiNative.text(h).text_child("DragArea"),
        ]),
        @UiNativeKit.image(h, uri="https://example.com/pic.png").to_node(),
        @UiNativeKit.modal(h, visible=false, on_request_close=Closed).children([
          @UiNative.text(h).text_child("ModalBody"),
        ]),
        @UiNativeKit.drawer(
          h,
          open=false,
          drawer_content=@UiNative.text(h).text_child("Side"),
        ).children([@UiNative.text(h).text_child("Main")]),
        @UiNativeKit.stack(h, entries=[("home", "HomeScreen")], screen=fn(
          s,
          title,
        ) {
          @UiNative.text(s).text_child(title)
        }).to_node(),
        @UiNativeKit.refresh_control(h).to_node(),
        @UiNativeKit.activity_indicator(h, animating=true, size="small").to_node(),
        @UiNativeKit.switch_(h, checked=n > 0, on_toggle=fn(v) {
          if v {
            Some(Pressed)
          } else {
            Some(Closed)
          }
        }).to_node(),
        @UiNativeKit.virtual_list(
          h,
          props=@Ui.VirtualProps::make(
            item_size=44.0,
            count=10,
            initial_count=2,
          ),
          view=fn(p) {
            let rows = p
              .items()
              .map(fn(idx) {
                p
                .item(@UiNative.view(h), idx)
                .children([@UiNative.text(h).text_child("NRow:\{idx}")])
              })
            p.list(@UiNative.scroll(h)).children(rows)
          },
        ),
      ])
    },
  )
  let prog : @Effect.Effect[String, Error, @UiTesting.TestHostEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(comp, ()).bind(g)
      @UiTesting.test_host_settle().bind(g)
      root.text()
    },
  )
  let txt = @Async.wait(@UiTesting.run_in_test_host(prog))
  assert_true(txt.contains("Tap:0"))
  assert_true(txt.contains("HomeScreen"))
  assert_true(txt.contains("NRow:0"))
}

///|
test "UiNativeKit typed Handler, CSS, Dynamic, Extra, Transition constructors" {
  let h_msg = @UiNativeKit.Handler::from_msg(Pressed)
  let _sub1 = @UiNativeKit.app_state_on_change(h_msg)
  let _sub2 = @UiNativeKit.app_state_on_memory_warning(
    @UiNativeKit.AppStateMessage::from_msg(Closed),
  )
  let _dyn = @UiNativeKit.platform_color_dynamic(
    @UiNativeKit.Dynamic::make(light="#ffffff", dark="#000000"),
  )
  let _extra = @UiNativeKit.Extra::make(key="foo", value="bar")
  let _tr = @UiNativeKit.Transition::from_anim(
    @UiNativeKit.anim_timing(duration_ms=150.0),
  )
  let _c = @UiNativeKit.Color::from_string("#007aff")
  let _sh = @UiNativeKit.CssShadow::from_string("0 2px 4px rgba(0,0,0,0.2)")
  let _img = @UiNativeKit.CssImage::from_string("linear-gradient(#f00, #00f)")
  let _flt = @UiNativeKit.CssFilter::from_string("blur(4px)")
}
