///|
enum HtmlMsg {
  Tick
}

///|
async test "Html component renders SSR HTML, safe serialized state, and formatted document" {
  let page_comp : @Ui.UiComp[Unit, Int32, HtmlMsg, @Effect.NoEnv] = @UiHtml.component(
    "CounterPage",
    model_schema=@Ui.AnySchema::from(@Ui.schema_from_json()),
    init=fn(ctx) { ctx.set(42) },
    update=fn(ctx, msg) {
      match msg {
        Tick => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiHtml.div(h)
      .id("counter-box")
      .class_name(@UiHtml.join_class_names(["panel", "", "active"]))
      .children([
        @UiHtml.h1(h).text_child("Count"),
        @UiHtml.button(h).on("click", Tick).text_child(count.to_string()),
      ])
    },
  )
  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[Int32],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(page_comp, ())
  let ssr = @Async.wait(ssr_eff)
  let html = ssr.html()
  let state_json = ssr.serialize_state()
  assert_true(html.contains("<div id=\"counter-box\""))
  assert_true(html.contains("<button>42</button>"))
  assert_eq(ssr.model(), Some(42))
  assert_true(state_json.contains("42"))
  let full_doc = ssr.format_document(
    "<!doctype html><html><head></head><body><div id=\"app\"><!--app-html--></div></body></html>",
  )
  assert_true(full_doc.contains("id=\"state\""))
  assert_true(full_doc.contains("42"))
}

///|
async test "HtmlFiles reads WebBlob text and bytes and validates Markdown URLs" {
  let blob = @UiHtml.WebBlob::from_text("hello MoonBit UI")
  let text = @Async.wait(@UiHtml.html_files_read_as_text(blob))
  assert_eq(text, "hello MoonBit UI")
  let bytes_blob = @UiHtml.WebBlob::from_bytes(b"abc")
  let bytes = @Async.wait(@UiHtml.html_files_read_as_bytes(bytes_blob))
  assert_eq(bytes, b"abc")

  let doc = @UiHtml.markdown_parser_parse_markdown(
    "# Title\n\nHello **Effect**.",
  )
  ignore(doc)
  assert_true(@UiHtml.markdown_is_allowed_url("https://effect.website"))
  assert_false(@UiHtml.markdown_is_allowed_url("javascript:alert(1)"))
}

///|
#derive(Eq, Debug, ToJson, @json.FromJson)
enum AdtPageModel {
  Idle
  Active(Int32, String)
}

///|
enum AdtPageMsg {
  FocusInput
  Focused
}

///|
async test "UiHtml ElemRef and ADT model with schema_from_json render cleanly to HTML" {
  let input_ref : @Ui.ElemRef[String] = @Ui.elem_ref("name-input")
  let comp : @Ui.UiComp[Unit, AdtPageModel, AdtPageMsg, @Effect.NoEnv] = @UiHtml.component(
    "AdtModelPage",
    init=fn(ctx) { ctx.set(Active(7, "ada")) },
    update=fn(ctx, msg) {
      match msg {
        FocusInput => ctx.run_one(@UiHtml.focus(input_ref, fn(_ok) { Focused }))
        Focused => ctx.set(Idle)
      }
    },
    view=fn(h, model) {
      let label = match model {
        Idle => "idle"
        Active(n, s) => s + ":" + n.to_string()
      }
      @UiHtml.div(h).children([
        @UiHtml.input(h).ref_(input_ref).attr("value", label).children([]),
        @UiHtml.button(h).on("click", FocusInput).text_child("Focus"),
      ])
    },
    model_schema=@Ui.AnySchema::from(@Ui.schema_from_json()),
  )
  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[AdtPageModel],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, ())
  let ssr = @Async.wait(ssr_eff)
  assert_true(ssr.html().contains("ada:7"))
  assert_eq(ssr.model(), Some(Active(7, "ada")))
}

///|
test "class_names delegates to @effect/ui/html/Html.classNames across optional and multi-token inputs" {
  assert_eq(@UiHtml.class_names([]), "")
  assert_eq(@UiHtml.class_names([None, Some("")]), "")
  assert_eq(@UiHtml.class_names([Some("btn")]), "btn")
  assert_eq(
    @UiHtml.class_names([Some("btn"), None, Some(""), Some("btn-primary")]),
    "btn btn-primary",
  )
  assert_eq(
    @UiHtml.class_names([Some("card"), Some("p-4"), None, Some("active")]),
    "card p-4 active",
  )
}

///|
async test "serialize_state escapes script-breaking characters on SsrResult::state" {
  let comp : @Ui.UiComp[Unit, String, Unit, @Effect.NoEnv] = @UiHtml.component(
    "XssStatePage",
    init=fn(ctx) { ctx.set("<b></script>") },
    update=fn(ctx, _msg : Unit) { ctx.set(ctx.model()) },
    view=fn(h, text) { @UiHtml.p(h).text_child(text) },
    model_schema=@Ui.AnySchema::from(@Schema.string()),
  )
  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[String],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, ())
  let ssr = @Async.wait(ssr_eff)
  let serialized = @UiHtml.serialize_state(ssr.state())
  assert_eq(serialized, ssr.serialize_state())
  assert_false(serialized.contains("</script>"))
  assert_true(serialized.contains("\\u003c/script>"))
}

///|
async test "bool_attr renders a present boolean attribute and omits an absent one" {
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Effect.NoEnv] = @UiHtml.component(
    "BoolAttrs",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(h, _) {
      @UiHtml.div(h).children([
        @UiHtml.button(h).bool_attr("disabled", true).text_child("on"),
        @UiHtml.button(h).bool_attr("disabled", false).text_child("off"),
      ])
    },
  )
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(comp, ()) :
      @Effect.Effect[@UiHtml.SsrResult[Unit], @Effect.NoError, @Effect.NoEnv]),
  )
  let html = ssr.html()
  assert_true(
    html.contains("<button disabled>on</button>") ||
    html.contains("<button disabled=\"\">on</button>"),
  )
  assert_true(html.contains("<button>off</button>"))
  assert_false(html.contains("\"false\""))
}

///|
enum Mode {
  Idle
  Busy(Int32)
}

///|
async test "a Model without model_schema is not shipped (client re-runs init) instead of corrupted" {
  let comp : @Ui.UiComp[Unit, Mode, Unit, @Effect.NoEnv] = @UiHtml.component(
    "EnumModel",
    init=fn(ctx) { ctx.set(Busy(3)) },
    update=fn(ctx, _) { ctx.set(Idle) },
    view=fn(h, m) {
      @UiHtml.p(h).text_child(
        match m {
          Idle => "idle"
          Busy(n) => "busy \{n}"
        },
      )
    },
  )
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(comp, ()) :
      @Effect.Effect[@UiHtml.SsrResult[Mode], @Effect.NoError, @Effect.NoEnv]),
  )
  assert_true(ssr.html().contains("busy 3"))
  let state = ssr.serialize_state()
  // Raw JS for a MoonBit enum would be `{"_0":3}` with its tag lost; it must not be shipped at all.
  assert_false(state.contains("\"_0\""))
  assert_true(state.contains("\"~deferred\":[\"/EnumModel\"]"))
  assert_false(state.contains("\"/EnumModel\":"))
}

///|
struct Pos {
  x : Int32
  y : Int32
}

///|
async test "a struct Model survives JSON, so it ships without model_schema" {
  let comp : @Ui.UiComp[Pos, Pos, Unit, @Effect.NoEnv] = @UiHtml.component(
    "StructModel",
    init=fn(ctx) { ctx.set({ x: ctx.props().x + 1, y: ctx.props().y, }) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, m) { @UiHtml.p(h).text_child("\{m.x},\{m.y}") },
  )
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(comp, { x: 1, y: 2, }) :
      @Effect.Effect[@UiHtml.SsrResult[Pos], @Effect.NoError, @Effect.NoEnv]),
  )
  let state = ssr.serialize_state()
  assert_true(ssr.html().contains("2,2"))
  assert_false(ssr.has_failures())
  assert_eq(ssr.failures().length(), 0)
  assert_true(state.contains("\"/StructModel\":{\"x\":2,\"y\":2}"))
  assert_true(state.contains("\"~deferred\":[]"))
}

///|
async test "BrowserRouterOptionsHandle::make and HtmlSubscription Handlers construct cleanly" {
  let home = @Ui.UiRoute::make("/")
  let routes = @Ui.UiRoutes::union([("Home", home)])
  let opts = @UiHtml.BrowserRouterOptionsHandle::make(
    routes,
    base="/app",
    scroll=false,
    announce=false,
    focus=false,
    restore=false,
    warn_on_unload=false,
  )
  let _layer : @Effect.Layer[
    @UiHtml.BrowserRouterProvided,
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.browser_router_layer(opts)
  let _h_msg = @UiHtml.Handler::unsafe_from_msg(Tick)
  let _h_fn = @UiHtml.Handler::unsafe_from_fn(fn(ev) {
    if ev.key() == "Enter" {
      Some(Tick)
    } else {
      None
    }
  })
  let _sub_doc : @Ui.SubItem[HtmlMsg, @Effect.NoEnv] = @UiHtml.on_document_event(
    "keydown",
    fn(_ev) { Some(Tick) },
  )
  let _sub_net : @Ui.SubItem[HtmlMsg, @Effect.NoEnv] = @UiHtml.on_connectivity_change(fn(
      _online,
    ) {
      Tick
    },
  )
  ignore(opts)
}

///|
test "MarkdownParser lenient parsing recovers problems and parses task lists" {
  let lenient = @UiHtml.markdown_parser_parse_markdown_lenient(
    "# Title\n\n- [x] Done\n- [ ] Todo\n\nHello <br> world\n",
  )
  let _doc = lenient.document()
  let problems = lenient.problems()
  assert_true(problems.length() >= 1)
  assert_true(problems[0].line > 0)
  assert_true(problems[0].message.length() > 0)
}

///|
extern "js" fn ffi_test_mock_window(
  pathname : String,
  search : String,
  hash : String,
) -> @UiHtml.DomWindow =
  #| (pathname, search, hash) => ({ location: { pathname, search, hash } })

///|
extern "js" fn ffi_test_mock_element() -> @UiHtml.DomElement =
  #| () => {
  #|   const attrs = new Map();
  #|   return {
  #|     getAttribute(k) { return attrs.has(k) ? attrs.get(k) : null; },
  #|     setAttribute(k, v) { attrs.set(k, String(v)); },
  #|   };
  #| }

///|
test "UiHtml: DomWindow location helpers and DomElement attribute accessors" {
  let win = ffi_test_mock_window("/threads/alpha", "?tab=notes", "#top")
  assert_eq(win.pathname(), "/threads/alpha")
  assert_eq(win.search(), "?tab=notes")
  assert_eq(win.hash(), "#top")

  let empty_win = ffi_test_mock_window("", "", "")
  assert_eq(empty_win.pathname(), "/")
  assert_eq(empty_win.search(), "")
  assert_eq(empty_win.hash(), "")
  let el = ffi_test_mock_element()
  assert_eq(el.get_attribute("data-hydrated"), None)
  el.set_attribute("data-hydrated", "true")
  assert_eq(el.get_attribute("data-hydrated"), Some("true"))
}

///|
extern "js" fn ffi_mock_paste_payload() -> @Ui.DomEventPayload =
  #| () => ({ value: "hello", selectionStart: 1, selectionEnd: 4, text: "clip", files: [new File(["abc"], "note.txt")] })

///|
extern "js" fn ffi_mock_file(name : String) -> @UiHtml.WebFile =
  #| (name) => new File(["hello"], name)

///|
test "UiHtml: define_element, select_range, HtmlFiles::download, and selection/clipboard payload" {
  let picker = @UiHtml.define_element("hex-color-picker")
  assert_eq(picker.tag(), "hex-color-picker")
  let h : @Ui.ViewCtx[Unit] = @Ui.ViewCtx::make(())
  let node : @Ui.ViewNode[Unit, @Effect.NoEnv] = picker
    .render(h)
    .attr("data-test", "1")
    .text_child("swatch")
  assert_eq(node.text_of(), "swatch")
  let inp_ref : @Ui.ElemRef[@UiHtml.DomElement] = @Ui.elem_ref("amount")
  let _sel_cmd : @Ui.IssuedCmd[Bool, @Effect.NoEnv] = @UiHtml.select_range(
    inp_ref,
    fn(found) { found },
    start=0,
    end=5,
  )
  let _dl : @Effect.Effect[Unit, @Effect.NoError, @Effect.NoEnv] = @UiHtml.HtmlFiles::download(
    ffi_mock_file("export.txt"),
  )
  let p = ffi_mock_paste_payload()
  assert_eq(p.selection_start(), Some(1))
  assert_eq(p.selection_end(), Some(4))
  assert_eq(p.clipboard_text(), "clip")
  assert_eq(p.file_count(), 1)
  assert_eq(@UiHtml.payload_files(p).length(), 1)
}
