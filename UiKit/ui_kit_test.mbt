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

///|
#derive(Eq)
struct KitSuiteState {
  cb : Bool
  sw : Bool
  tab : String
  dlg : Bool
}

///|
enum KitSuiteMsg {
  SetCheckbox(Bool)
  SetSwitch(Bool)
  SetTab(String)
  SetDialog(Bool)
}

///|
async test "kit_checkbox, kit_switch, kit_tabs, kit_dialog render SSR ARIA roles and toggle in TestHost" {
  let comp : @Ui.UiComp[Unit, KitSuiteState, KitSuiteMsg, @Effect.NoEnv] = @UiHtml.html_component(
    "KitSuite",
    init=fn(ctx) { ctx.set({ cb: false, sw: false, tab: "a", dlg: true, }) },
    update=fn(ctx, msg) {
      let st = ctx.model()
      match msg {
        SetCheckbox(c) => ctx.set({ ..st, cb: c, })
        SetSwitch(s) => ctx.set({ ..st, sw: s, })
        SetTab(t) => ctx.set({ ..st, tab: t, })
        SetDialog(d) => ctx.set({ ..st, dlg: d, })
      }
    },
    view=fn(h, st) {
      @UiHtml.html_div(h).children([
        @UiKit.kit_checkbox(
          h,
          checked=st.cb,
          on_toggle=fn(c) { SetCheckbox(c) },
          view=fn(parts) {
            parts
            .root(@UiHtml.html_button(h))
            .children([
              parts.indicator(@UiHtml.html_span(h)).text_child("*"),
              h.text("ToggleCB"),
            ])
          },
        ),
        @UiKit.kit_switch(h, checked=st.sw, on_toggle=fn(s) { SetSwitch(s) }, view=fn(
          parts,
        ) {
          parts
          .root(@UiHtml.html_button(h))
          .children([
            parts.thumb(@UiHtml.html_span(h)).text_child(""),
            h.text("ToggleSW"),
          ])
        }),
        @UiKit.kit_tabs(
          h,
          value=Some(st.tab),
          tabs=[("a", false), ("b", false)],
          on_select=fn(t) { SetTab(t) },
          view=fn(parts) {
            let panel = match parts.panel(@UiHtml.html_div(h), "b") {
              Some(p) => p.text_child("PanelB")
              None => @Ui.ViewNode::empty()
            }
            parts
            .root(@UiHtml.html_div(h))
            .children([
              parts
              .list(@UiHtml.html_div(h))
              .children([
                parts.tab(@UiHtml.html_button(h), "a").text_child("TabA"),
                parts.tab(@UiHtml.html_button(h), "b").text_child("TabB"),
              ]),
              panel,
            ])
          },
        ),
        @UiKit.kit_dialog(
          h,
          open=st.dlg,
          top_layer=false,
          on_open_change=fn(o) { SetDialog(o) },
          view=fn(parts) {
            let portal = match parts.portal(@UiHtml.html_dialog(h)) {
              Some(p) =>
                p.children([
                  parts
                  .popup(@UiHtml.html_div(h))
                  .children([
                    parts.title(@UiHtml.html_h2(h)).text_child("DlgTitle"),
                    parts.close(@UiHtml.html_button(h)).text_child("CloseDlg"),
                  ]),
                ])
              None => @Ui.ViewNode::empty()
            }
            @UiHtml.html_div(h).children([
              parts.trigger(@UiHtml.html_button(h)).text_child("OpenDlg"),
              portal,
            ])
          },
        ),
      ])
    },
  )
  let ssr_res = @Async.wait(
    (
      @UiHtml.render_to_html(comp, ()) :
      @Effect.Effect[
        @UiHtml.SsrResult[KitSuiteState],
        @Effect.NoError,
        @Effect.NoEnv,
      ]),
  )
  let html = ssr_res.html()
  assert_true(html.contains("role=\"checkbox\""))
  assert_true(html.contains("role=\"switch\""))
  assert_true(html.contains("role=\"tablist\""))
  assert_true(html.contains("<dialog"))

  let prog : @Effect.Effect[(Bool, Bool, String, Bool, String), Error, KitEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(comp, ()).bind(g)
      root.click_text("ToggleCB")
      root.click_text("ToggleSW")
      root.click_text("TabB")
      root.click_text("CloseDlg")
      @UiTesting.test_host_settle().bind(g)
      let st = root.model()
      (st.cb, st.sw, st.tab, st.dlg, root.text())
    },
  )
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (c, s, t, d, txt) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_true(c)
  assert_true(s)
  assert_eq(t, "b")
  assert_false(d)
  assert_true(txt.contains("PanelB"))
}
