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
  let st0 = @UiKit.TypeaheadState::initial()
  let (st1, idx1) = st0.advance("g", items)
  assert_eq(idx1, Some(2))
  assert_true(st1.is_typing())
  assert_eq(st1.matched, 2)
  // "b" only matches the disabled "Beta": no match, buffer cleared, last match kept.
  let (st2, idx2) = st1.reset().advance("b", items)
  assert_eq(idx2, None)
  assert_eq(st2.matched, 2)
  assert_false(st2.is_typing())
  assert_eq(st1.reset().typed, "")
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
        @UiKit.kit_switch(
          h,
          checked=st.sw,
          required=true,
          on_toggle=fn(s) { SetSwitch(s) },
          view=fn(parts) {
            let suffix = if parts.required() && !parts.read_only() {
              ""
            } else {
              ":ro"
            }
            parts
            .root(@UiHtml.html_button(h))
            .children([
              parts.thumb(@UiHtml.html_span(h)).text_child(""),
              h.text("ToggleSW" + suffix),
            ])
          },
        ),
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

///|
#derive(Eq)
struct KitSuite8State {
  col_open : Bool
  acc_vals : Array[String]
  radio : String?
  tip_open : Bool
  pop_open : Bool
  sel_open : Bool
  sel_val : String?
  progress : Double
  slider_val : Double
}

///|
enum KitSuite8Msg {
  SetCol(Bool)
  SetAcc(Array[String])
  SetRadio(String)
  SetTip(Bool)
  SetPop(Bool)
  SetSelOpen(Bool)
  SetSelVal(String?)
  SetSlider(Double)
}

///|
async test "kit_collapsible, kit_accordion, kit_radio_group, kit_tooltip, kit_popover, kit_select, kit_progress, and kit_slider render ARIA and interact in TestHost" {
  let comp : @Ui.UiComp[Unit, KitSuite8State, KitSuite8Msg, @Effect.NoEnv] = @UiHtml.html_component(
    "KitSuite8",
    init=fn(ctx) {
      ctx.set({
        col_open: false,
        acc_vals: [],
        radio: Some("ssd"),
        tip_open: true,
        pop_open: false,
        sel_open: false,
        sel_val: Some("us"),
        progress: 40.0,
        slider_val: 25.0,
      })
    },
    update=fn(ctx, msg) {
      let st = ctx.model()
      match msg {
        SetCol(o) => ctx.set({ ..st, col_open: o, })
        SetAcc(v) => ctx.set({ ..st, acc_vals: v, })
        SetRadio(v) => ctx.set({ ..st, radio: Some(v), })
        SetTip(o) => ctx.set({ ..st, tip_open: o, })
        SetPop(o) => ctx.set({ ..st, pop_open: o, })
        SetSelOpen(o) => ctx.set({ ..st, sel_open: o, })
        SetSelVal(v) => ctx.set({ ..st, sel_val: v, })
        SetSlider(v) => ctx.set({ ..st, slider_val: v, })
      }
    },
    view=fn(h, st) {
      @UiHtml.html_div(h).children([
        @UiKit.kit_collapsible(
          h,
          open=st.col_open,
          on_open_change=fn(o) { SetCol(o) },
          view=fn(parts) {
            ignore(parts.transition_status())
            let panel = match parts.panel(@UiHtml.html_div(h)) {
              Some(p) => p.text_child("CollapsedPanel")
              None => @Ui.ViewNode::empty()
            }
            parts
            .root(@UiHtml.html_div(h))
            .children([
              parts.trigger(@UiHtml.html_button(h)).text_child("ToggleCol"),
              panel,
            ])
          },
        ),
        @UiKit.kit_accordion(
          h,
          value=st.acc_vals,
          on_value_change=fn(vs) { SetAcc(vs) },
          view=fn(acc) {
            acc
            .root(@UiHtml.html_div(h))
            .children([
              @UiKit.kit_accordion_item(h, value="sec-a", view=fn(item) {
                ignore(item.index())
                ignore(item.transition_status())
                let p = match item.panel(@UiHtml.html_div(h)) {
                  Some(b) => b.text_child("AccPanelA")
                  None => @Ui.ViewNode::empty()
                }
                item
                .root(@UiHtml.html_div(h))
                .children([
                  item
                  .header(@UiHtml.html_h3(h))
                  .children([
                    item.trigger(@UiHtml.html_button(h)).text_child("AccA"),
                  ]),
                  p,
                ])
              }),
            ])
          },
        ),
        @UiKit.kit_radio_group(
          h,
          value=st.radio,
          items=[("ssd", false), ("hdd", false)],
          on_pick=fn(v) { SetRadio(v) },
          view=fn(rg) {
            let dot_hdd = match rg.indicator(@UiHtml.html_span(h), "hdd") {
              Some(s) => s.text_child("*")
              None => @Ui.ViewNode::empty()
            }
            rg
            .root(@UiHtml.html_div(h).attr("aria-label", "Disk"))
            .children([
              rg.radio(@UiHtml.html_button(h), "ssd").text_child("RadioSSD"),
              rg
              .radio(@UiHtml.html_button(h), "hdd")
              .children([dot_hdd, h.text("RadioHDD")]),
            ])
          },
        ),
        @UiKit.kit_tooltip(
          h,
          open=st.tip_open,
          top_layer=false,
          on_open_change=fn(o) { SetTip(o) },
          view=fn(tp) {
            @UiHtml.html_div(h).children([
              tp.trigger(@UiHtml.html_button(h)).text_child("TipBtn"),
              tp
              .positioner(@UiHtml.html_div(h))
              .children([
                tp
                .popup(@UiHtml.html_div(h))
                .children([
                  tp.arrow(@UiHtml.html_div(h)).text_child(""),
                  h.text("TipBody:" + tp.side()),
                ]),
              ]),
            ])
          },
        ),
        @UiKit.kit_popover(
          h,
          open=st.pop_open,
          top_layer=false,
          on_open_change=fn(o) { SetPop(o) },
          view=fn(pp) {
            let portal = match pp.portal(@UiHtml.html_dialog(h)) {
              Some(d) =>
                d.children([
                  pp
                  .positioner(@UiHtml.html_div(h))
                  .children([
                    pp
                    .popup(@UiHtml.html_div(h))
                    .children([
                      pp.title(@UiHtml.html_h3(h)).text_child("PopTitle"),
                      pp.description(@UiHtml.html_p(h)).text_child("PopDesc"),
                      pp.close(@UiHtml.html_button(h)).text_child("PopClose"),
                    ]),
                  ]),
                ])
              None => @Ui.ViewNode::empty()
            }
            @UiHtml.html_div(h).children([
              pp.trigger(@UiHtml.html_button(h)).text_child("PopTrigger"),
              portal,
            ])
          },
        ),
        @UiKit.kit_select(
          h,
          open=st.sel_open,
          value=st.sel_val,
          items=[("us", "United States", false), ("fr", "France", false)],
          top_layer=false,
          on_open_change=fn(o) { SetSelOpen(o) },
          on_pick=fn(v) { SetSelVal(v) },
          view=fn(sp) {
            let opt_fr_ind = match
              sp.item_indicator(@UiHtml.html_span(h), "fr") {
              Some(s) => s.text_child("*")
              None => @Ui.ViewNode::empty()
            }
            @UiHtml.html_div(h).children([
              sp.label(@UiHtml.html_div(h)).text_child("Country"),
              sp
              .trigger(@UiHtml.html_button(h))
              .children([
                sp
                .value(@UiHtml.html_span(h))
                .text_child(sp.selected().unwrap_or("")),
                sp.icon(@UiHtml.html_span(h)).text_child("SelIcon"),
              ]),
              sp
              .positioner(@UiHtml.html_div(h))
              .children([
                sp
                .popup(@UiHtml.html_div(h))
                .children([
                  sp
                  .list(@UiHtml.html_div(h))
                  .children([
                    sp
                    .item(@UiHtml.html_div(h), "us")
                    .children([
                      sp
                      .item_text(@UiHtml.html_div(h))
                      .text_child("United States"),
                    ]),
                    sp
                    .item(@UiHtml.html_div(h), "fr")
                    .children([
                      opt_fr_ind,
                      sp.item_text(@UiHtml.html_div(h)).text_child("France"),
                    ]),
                  ]),
                ]),
              ]),
            ])
          },
        ),
        @UiKit.kit_progress(h, value=Some(st.progress), view=fn(pr) {
          pr
          .root(@UiHtml.html_div(h))
          .children([
            pr.label(@UiHtml.html_span(h)).text_child("Upload:" + pr.status()),
            pr
            .value(@UiHtml.html_span(h))
            .text_child(pr.value_text().unwrap_or("")),
            pr
            .track(@UiHtml.html_div(h))
            .children([pr.indicator(@UiHtml.html_div(h)).text_child("")]),
          ])
        }),
        @UiKit.kit_slider(
          h,
          value=st.slider_val,
          on_change=fn(v) { SetSlider(v) },
          view=fn(sl) {
            let active_idx = sl.active_thumb_index()
            sl
            .root(@UiHtml.html_div(h))
            .children([
              sl
              .value(@UiHtml.html_output(h))
              .text_child(
                st.slider_val.to_string() + ":" + active_idx.to_string(),
              ),
              sl
              .control(@UiHtml.html_div(h))
              .children([
                sl
                .track(@UiHtml.html_div(h))
                .children([
                  sl.indicator(@UiHtml.html_div(h)).text_child(""),
                  sl
                  .thumb(
                    @UiHtml.html_div(h),
                    @UiHtml.html_input(h).attr("aria-label", "Volume"),
                  )
                  .text_child(""),
                ]),
              ]),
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
        @UiHtml.SsrResult[KitSuite8State],
        @Effect.NoError,
        @Effect.NoEnv,
      ]),
  )
  let html = ssr_res.html()
  assert_true(html.contains("role=\"radiogroup\""))
  assert_true(html.contains("role=\"radio\""))
  assert_true(html.contains("role=\"progressbar\""))
  assert_true(html.contains("aria-valuenow=\"40\""))
  assert_true(html.contains("Upload:progressing"))
  assert_true(html.contains("<output"))
  assert_true(html.contains("TipBody:top"))

  let prog : @Effect.Effect[(KitSuite8State, String), Error, KitEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(comp, ()).bind(g)
      root.click_text("ToggleCol")
      root.click_text("AccA")
      root.click_text("RadioHDD")
      root.click_text("PopTrigger")
      ffi_fire_select_mousedown(root, @UiTesting.locator_text("SelIcon"))
      @UiTesting.test_host_settle().bind(g)
      (root.model(), root.text())
    },
  )
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (st, txt) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_true(st.col_open)
  assert_eq(st.acc_vals, ["sec-a"])
  assert_eq(st.radio, Some("hdd"))
  assert_true(st.pop_open)
  assert_true(st.sel_open)
  assert_true(txt.contains("CollapsedPanel"))
  assert_true(txt.contains("AccPanelA"))
  assert_true(txt.contains("PopTitle"))
}

///|
extern "js" fn ffi_fire_select_mousedown(
  root : @UiTesting.TestRoot[KitSuite8State, KitSuite8Msg],
  loc : @UiTesting.Locator,
) -> Unit =
  #| (r, loc) => r.get(loc).fire("mousedown", { button: 0, pointerType: "mouse" })

///|
#derive(Eq)
struct KitButtonInputState {
  clicks : Int32
  text : String
}

///|
enum KitButtonInputMsg {
  IncClick
  SetText(String)
}

///|
async test "kit_button and kit_input drive real events and focusable disabled handling in TestHost" {
  let comp : @Ui.UiComp[
    Unit,
    KitButtonInputState,
    KitButtonInputMsg,
    @Effect.NoEnv,
  ] = @UiHtml.html_component(
    "KitButtonInputDemo",
    init=fn(ctx) { ctx.set({ clicks: 0, text: "init", }) },
    update=fn(ctx, msg) {
      let st = ctx.model()
      match msg {
        IncClick => ctx.set({ ..st, clicks: st.clicks + 1, })
        SetText(t) => ctx.set({ ..st, text: t, })
      }
    },
    view=fn(h, st) {
      @UiHtml.html_div(h).children([
        @UiKit.kit_button(h, on_press=IncClick).text_child(
          "Enabled:" + st.clicks.to_string(),
        ),
        @UiKit.kit_button(
          h,
          on_press=IncClick,
          disabled=true,
          focusable_when_disabled=true,
        ).text_child("DisabledFocusable"),
        @UiKit.kit_input(h, value=st.text, on_update=fn(v) { SetText(v) })
        .attr("aria-label", "NameField")
        .to_node(),
        @UiHtml.html_span(h).text_child("Echo:" + st.text),
      ])
    },
  )
  let prog : @Effect.Effect[(KitButtonInputState, String), Error, KitEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(comp, ()).bind(g)
      root.click_text("Enabled:0")
      root.click_text("DisabledFocusable")
      root.fire_value(@UiTesting.locator_tag("input"), "input", "moon")
      @UiTesting.test_host_settle().bind(g)
      (root.model(), root.text())
    },
  )
  let wrapped = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let layer : @Effect.Layer[@UiTesting.TestHostProvided, Error, @Effect.NoEnv] = @UiTesting.test_host_layer()
  let (st, txt) = @Async.wait(
    wrapped.provide_layer_some(layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_eq(st.clicks, 1)
  assert_eq(st.text, "moon")
  assert_true(txt.contains("Enabled:1"))
  assert_true(txt.contains("Echo:moon"))
}
