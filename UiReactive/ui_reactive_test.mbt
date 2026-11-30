///|
enum ReactiveSubMsg {
  CountChanged(Int32)
  FieldChanged(String)
}

///|
struct ReactiveTestEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
}

///|
impl @Effect.HasScope for ReactiveTestEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for ReactiveTestEnv with fn test_host_cap(self) {
  self.host
}

///|
async test "sub_from_signal, sub_select pruning, SubItem::map, Unit msg soundness, and zero-leak disposal" {
  let g = @Reactive.Graph::new()
  let count_sig = g.signal(1)
  let record_sig = g.signal(("Ada", 0))
  let ping_sig = g.signal(0)
  let base_slots = g.topology().slots().0
  let update_calls = Ref(0)
  let last_label = Ref("")

  let comp : @Ui.UiComp[Unit, Int32, ReactiveSubMsg, @Effect.NoEnv] = @Ui.UiComp::make(
    "ReactiveCounter",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      update_calls.val += 1
      match msg {
        CountChanged(n) => ctx.set(n)
        FieldChanged(name) => {
          last_label.val = name
          ctx.set(ctx.model() + 100)
        }
      }
    },
    view=fn(h, n) { h.text("n=" + n.to_string()) },
    subscriptions=fn(_props, _model) {
      [
        @UiReactive.sub_from_signal(
          "count",
          count_sig,
          fn(v) { v * 10 },
          graph=g,
        ).map(fn(scaled) { CountChanged(scaled) }),
        @UiReactive.sub_select(
          "record-name",
          record_sig,
          fn(r) { r.0 },
          fn(name) { FieldChanged(name) },
          graph=g,
        ),
      ]
    },
  )

  let prog : @Effect.Effect[Int32, Error, ReactiveTestEnv] = @Effect.gen(g_eff => {
    let root = @UiTesting.mount_test_root(comp, ()).bind(g_eff)
    @UiTesting.test_host_settle().bind(g_eff)
    assert_eq(root.model(), 0)
    assert_eq(update_calls.val, 0)

    // Mutate count_sig -> mapped through SubItem::map -> update receives CountChanged(20)
    ignore(count_sig.set(2))
    @UiTesting.test_host_settle().bind(g_eff)
    assert_eq(root.model(), 20)
    assert_eq(update_calls.val, 1)

    // Mutate unrelated field .1 on record_sig -> pruned at signal edge, zero updates!
    ignore(record_sig.set(("Ada", 1)))
    ignore(record_sig.set(("Ada", 2)))
    @UiTesting.test_host_settle().bind(g_eff)
    assert_eq(update_calls.val, 1)
    assert_eq(root.model(), 20)

    // Mutate projected field .0 -> wakes update once!
    ignore(record_sig.set(("Grace", 2)))
    @UiTesting.test_host_settle().bind(g_eff)
    assert_eq(update_calls.val, 2)
    assert_eq(last_label.val, "Grace")
    root.model()
  })

  let with_scope : @Effect.Effect[
    Int32,
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let th_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let clock_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @Testing.test_clock_layer()
  let combined = th_layer.provide_merge(clock_layer, fn(r, _clock) { r })
  let final_model = @Async.wait(
    with_scope.provide_layer_some(combined, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(final_model, 120)

  // Scope closed -> component unmounted -> reactive subscriptions disposed cleanly!
  assert_eq(g.topology().slots().0, base_slots)

  // Verify Msg = Unit boxing invariant: emitted () is never dropped as undefined!
  let unit_hits = Ref(0)
  let unit_comp : @Ui.UiComp[Unit, Int32, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "UnitMsgComp",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _u) {
      unit_hits.val += 1
      ctx.set(ctx.model() + 1)
    },
    view=fn(h, n) { h.text(n.to_string()) },
    subscriptions=fn(_props, _model) {
      [
        @UiReactive.sub_from_signal(
          "ping",
          ping_sig,
          fn(_) { () },
          emit_initial=true,
          graph=g,
        ),
      ]
    },
  )
  let unit_prog : @Effect.Effect[Int32, Error, ReactiveTestEnv] = @Effect.gen(g_eff => {
    let root = @UiTesting.mount_test_root(unit_comp, ()).bind(g_eff)
    @UiTesting.test_host_settle().bind(g_eff)
    ignore(ping_sig.set(1))
    ignore(ping_sig.set(2))
    @UiTesting.test_host_settle().bind(g_eff)
    root.model()
  })
  let unit_scoped : @Effect.Effect[
    Int32,
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = unit_prog.scoped_some(fn(host, scope) { { scope, host, } })
  let unit_final = @Async.wait(
    unit_scoped.provide_layer_some(combined, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(unit_final, 3)
  assert_eq(unit_hits.val, 3)
  assert_eq(g.topology().slots().0, base_slots)
}

///|
async test "bypass-VDOM Mount DOM bindings patch text/style/attr/class in O(1) with zero VDOM re-renders and SSR safety" {
  let g = @Reactive.Graph::new()
  let fps_sig = g.signal("60fps")
  let tx_sig = g.signal("translate3d(0px,0,0)")
  let badge_sig : @Reactive.Signal[String?] = g.signal(Some("idle"))
  let drag_sig = g.signal(false)
  let side_effect_hits = Ref(0)
  let base_slots = g.topology().slots().0
  let view_renders = Ref(0)

  let comp : @Ui.UiComp[Unit, Int32, Unit, @Effect.NoEnv] = @UiHtml.html_component(
    "HudMeter",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg) { ctx.set(ctx.model() + 1) },
    view=fn(h, _m) {
      view_renders.val += 1
      @UiReactive.bind_elem(
        @UiHtml.html_div(h).id("hud-box"),
        "hud-box",
        fn(el, gr) {
          ignore(
            gr.render_effect(fn() {
              @UiReactive.set_style_property(el, "transform", tx_sig.get())
            }),
          )
          ignore(
            gr.render_effect(fn() {
              match badge_sig.get() {
                Some(v) => el.set_attribute("data-state", v)
                None => @UiReactive.remove_attribute(el, "data-state")
              }
            }),
          )
          ignore(
            gr.render_effect(fn() {
              @UiReactive.toggle_class(el, "is-dragging", drag_sig.get())
            }),
          )
        },
        graph=g,
      ).children([
        @UiReactive.bind_text(
          @UiHtml.html_span(h).id("hud-fps"),
          "hud-fps",
          fps_sig.read_only(),
          graph=g,
        ).text_child("ssr-init"),
        @UiReactive.bind_style(
          @UiHtml.html_span(h).id("hud-style"),
          "hud-style",
          "opacity",
          drag_sig.read_only().map(fn(on) { if on { "1" } else { "0.5" } }),
          graph=g,
        ).text_child(""),
        @UiReactive.bind_attr(
          @UiHtml.html_span(h).id("hud-attr"),
          "hud-attr",
          "data-badge",
          badge_sig.read_only(),
          graph=g,
        ).text_child(""),
        @UiReactive.bind_class(
          @UiHtml.html_span(h).id("hud-cls"),
          "hud-cls",
          "active",
          drag_sig.read_only(),
          graph=g,
        ).text_child(""),
      ])
    },
    subscriptions=fn(_props, _model) {
      [
        @UiReactive.effect_sub(
          "hud-effect",
          fn() {
            ignore(fps_sig.get())
            side_effect_hits.val += 1
          },
          graph=g,
        ),
      ]
    },
  )

  // SSR stays 100% pure and never invokes client-only reactive Mounts or Subscriptions
  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[Int32],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, ())
  let ssr_res = @Async.wait(ssr_eff)
  assert_true(ssr_res.html().contains("ssr-init"))
  assert_eq(side_effect_hits.val, 0)
  assert_eq(g.topology().slots().0, base_slots)

  // Mount in live HappyDomWindow and drive 50 rapid signal updates bypassing VDOM
  view_renders.val = 0
  let dom_prog : @Effect.Effect[
    (String, String?, String?, String?, String?, String?, String?, Int32),
    Error,
    @Effect.ScopeOnly,
  ] = @Effect.gen(g_eff => {
    let win = @UiHtmlTesting.open_happy_dom().bind(g_eff)
    let container = win.mount_root("app")
    @UiHtml.mount_in_element(comp, (), container).bind(g_eff)
    @Effect.yield_now().bind(g_eff)

    // Initial mount ran beforeCommit mounts synchronously
    let doc = win.document()
    let span_el = doc.get_element_by_id("hud-fps").unwrap()
    let box_el = doc.get_element_by_id("hud-box").unwrap()
    let style_el = doc.get_element_by_id("hud-style").unwrap()
    let attr_el = doc.get_element_by_id("hud-attr").unwrap()
    let cls_el = doc.get_element_by_id("hud-cls").unwrap()
    assert_eq(span_el.text_content(), "60fps")
    assert_eq(box_el.get_attribute("data-state"), Some("idle"))
    assert_eq(attr_el.get_attribute("data-badge"), Some("idle"))

    for i in 1..<=50 {
      ignore(fps_sig.set(i.to_string() + "fps"))
      ignore(tx_sig.set("translate3d(" + i.to_string() + "px,0,0)"))
    }
    ignore(badge_sig.set(None))
    ignore(drag_sig.set(true))

    (
      span_el.text_content(),
      box_el.get_attribute("style"),
      box_el.get_attribute("data-state"),
      box_el.get_attribute("class"),
      style_el.get_attribute("style"),
      attr_el.get_attribute("data-badge"),
      cls_el.get_attribute("class"),
      view_renders.val,
    )
  })
  let (
    fps_text,
    style_attr,
    state_attr,
    cls_attr,
    op_style,
    badge_attr,
    cls2_attr,
    renders,
  ) = @Async.wait(
    @Effect.Scheduler::provide(
      dom_prog.scoped(),
      @Effect.Scheduler::make_mixed(),
    ),
  )
  assert_eq(fps_text, "50fps")
  assert_true(style_attr.unwrap_or("").contains("translate3d(50px,0,0)"))
  assert_eq(state_attr, None)
  assert_true(cls_attr.unwrap_or("").contains("is-dragging"))
  assert_true(op_style.unwrap_or("").contains("opacity"))
  assert_eq(badge_attr, None)
  assert_true(cls2_attr.unwrap_or("").contains("active"))
  assert_eq(renders, 1)
  assert_true(side_effect_hits.val >= 51)
  assert_eq(g.topology().slots().0, base_slots)
}

///|
async test "stream_from_signal and scoped_owner tie reactive lifecycle to Effect Scope" {
  let g = @Reactive.Graph::new()
  let sig = g.signal(10)
  let base_slots = g.topology().slots().0
  let observed : Array[Int32] = []

  let scope_prog : @Effect.Effect[Unit, @Effect.NoError, @Effect.ScopeOnly] = @Effect.gen(g_eff => {
      let _owner = @UiReactive.scoped_owner(
        fn(_o) { ignore(g.render_effect(fn() { observed.push(sig.get()) })) },
        graph=g,
      ).bind_ok(g_eff)
      ignore(sig.set(20))
      ignore(sig.set(30))
    },
  )
  @Async.wait(scope_prog.scoped())
  assert_eq(observed, [10, 20, 30])
  assert_eq(g.topology().slots().0, base_slots)

  // Subsequent writes after Scope closed do not fire disposed render_effect
  ignore(sig.set(40))
  assert_eq(observed, [10, 20, 30])

  // Stream bridge emits initial value and disposes cleanly when stream completes
  let first_val = @Async.wait(
    @UiReactive.stream_from_signal(sig, emit_initial=true, graph=g)
    .take(1)
    .run_collect(),
  )
  assert_eq(first_val, [40])
  assert_eq(g.topology().slots().0, base_slots)
}
