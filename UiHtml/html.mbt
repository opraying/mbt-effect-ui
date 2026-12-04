/// - **Overlay**: builder-values — Typed HTML element builders and Html.component helpers over @effect/ui/html/Html without opraying/js.

///|
/// Build an HTML-vocabulary Elm-Architecture component (`Html.component(...).make(...)`).
///
/// - **Extension**: Typed HTML component constructor over `@effect/ui/html/Html.component`.
pub fn[Props, Model, Msg, R] component(
  name : String,
  init~ : (@Ui.InitCtx[Props, Model, Msg, R]) -> @Ui.UpdateStep[Model, Msg, R],
  update~ : (@Ui.UpdateCtx[Props, Model, Msg, R], Msg) -> @Ui.UpdateStep[
    Model,
    Msg,
    R,
  ],
  view~ : (@Ui.ViewCtx[Props], Model) -> @Ui.ViewNode[Msg, R],
  subscriptions? : (Model, Props) -> Array[@Ui.SubItem[Msg, R]],
  queries? : ArrayView[@Ui.CompQuery[Props, Model]],
  reads? : ArrayView[@Ui.CompRead[Props, Model]],
  children? : ArrayView[@Ui.CompChild[Props, Model, Msg, R]],
  props_schema? : @Ui.AnySchema[Props],
  model_schema? : @Ui.AnySchema[Model],
  msg_schema? : @Ui.AnySchema[Msg],
) -> @Ui.UiComp[Props, Model, Msg, R] {
  let qs = match queries {
    Some(list) => @ffi.js(@Ui.CompQuery::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let rds = match reads {
    Some(list) => @ffi.js(@Ui.CompRead::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let ch = match children {
    Some(list) => @ffi.js(@Ui.CompChild::to_fn_raw(list))
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_html_component(
    @ffi.ffi_component_def_attach_ext(
      @ffi.ffi_component_def_opts(
        name,
        @ffi.ffi_props_schema_or_data(props_schema),
        @ffi.ffi_model_schema_or_unshipped(model_schema),
        @ffi.ffi_schema_or_any(msg_schema),
        @ffi.ffi_undefined(),
        @ffi.ffi_undefined(),
        qs,
      ),
      rds,
      ch,
    ),
  )
  @ffi.ffi_component_make(
    comp_def,
    @ffi.ffi_component_make_opts(init, update, view, subscriptions),
  ).cast()
}

///|
/// Build an event-emitting HTML component (`Html.component(...).make(...)`) for parent `ViewCtx::child_on`.
///
/// - **Extension**: Typed HTML component with `Events` over `@effect/ui/html/Html.component`.
pub fn[Props, Model, Msg, Ev, R] emit_component(
  name : String,
  init~ : (@Ui.EmitInitCtx[Props, Model, Msg, Ev, R]) -> @Ui.EmitStep[
    Model,
    Msg,
    Ev,
    R,
  ],
  update~ : (@Ui.EmitUpdateCtx[Props, Model, Msg, Ev, R], Msg) -> @Ui.EmitStep[
    Model,
    Msg,
    Ev,
    R,
  ],
  view~ : (@Ui.ViewCtx[Props], Model) -> @Ui.ViewNode[Msg, R],
  subscriptions? : (Model, Props) -> Array[@Ui.SubItem[Msg, R]],
  queries? : ArrayView[@Ui.CompQuery[Props, Model]],
  reads? : ArrayView[@Ui.CompRead[Props, Model]],
  children? : ArrayView[@Ui.CompChild[Props, Model, Msg, R]],
  props_schema? : @Ui.AnySchema[Props],
  model_schema? : @Ui.AnySchema[Model],
  msg_schema? : @Ui.AnySchema[Msg],
  events_schema? : @Ui.AnySchema[Ev],
) -> @Ui.UiEmitComp[Props, Model, Msg, Ev, R] {
  let qs = match queries {
    Some(list) => @ffi.js(@Ui.CompQuery::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let rds = match reads {
    Some(list) => @ffi.js(@Ui.CompRead::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let ch = match children {
    Some(list) => @ffi.js(@Ui.CompChild::to_fn_raw(list))
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_html_component(
    @ffi.ffi_component_def_attach_ext(
      @ffi.ffi_component_def_opts(
        name,
        @ffi.ffi_props_schema_or_data(props_schema),
        @ffi.ffi_model_schema_or_unshipped(model_schema),
        @ffi.ffi_schema_or_any(msg_schema),
        @ffi.ffi_schema_or_any(events_schema),
        @ffi.ffi_undefined(),
        qs,
      ),
      rds,
      ch,
    ),
  )
  @ffi.ffi_component_make(
    comp_def,
    @ffi.ffi_component_make_opts(init, update, view, subscriptions),
  ).cast()
}

///|
/// Focus the element identified by `el_ref` after commit and emit `on_done(found)`.
///
/// - **Extension**: Typed `IssuedCmd` wrapper over `@effect/ui/html/HtmlCommand.focus`.
pub fn[N, Msg, R] focus(
  el_ref : @Ui.ElemRef[N],
  on_done : (Bool) -> Msg,
  prevent_scroll? : Bool,
) -> @Ui.IssuedCmd[Msg, R] {
  let issued = match prevent_scroll {
    Some(p) =>
      html_command_focus(
        el_ref,
        fn(f) { @ffi.box_value(on_done(ffi_found_flag(@ffi.js(f)))) },
        prevent_scroll=p,
      )
    None =>
      html_command_focus(el_ref, fn(f) {
        @ffi.box_value(on_done(ffi_found_flag(@ffi.js(f))))
      })
  }
  @ffi.js(issued).cast()
}

///|
/// Blur the element identified by `el_ref` after commit and emit `on_done(found)`.
///
/// - **Extension**: Typed `IssuedCmd` wrapper over `@effect/ui/html/HtmlCommand.blur`.
pub fn[N, Msg, R] blur(
  el_ref : @Ui.ElemRef[N],
  on_done : (Bool) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  @ffi.js(
    html_command_blur(el_ref, fn(f) {
      @ffi.box_value(on_done(ffi_found_flag(@ffi.js(f))))
    }),
  ).cast()
}

///|
/// Measure the bounding `Rect?` of the element identified by `el_ref` after commit.
///
/// - **Extension**: Typed `IssuedCmd` wrapper over `@effect/ui/html/HtmlCommand.measure`.
pub fn[N, Msg, R] measure(
  el_ref : @Ui.ElemRef[N],
  on_rect : (Rect?) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  @ffi.js(html_command_measure(el_ref, fn(r) { @ffi.box_value(on_rect(r)) })).cast()
}

///|
/// Return whether the browser opened the file picker for a `Picked` result.
///
/// - **Extension**: Safe accessor for `@effect/ui/html/HtmlFiles.Picked.opened`.
pub fn Picked::opened(self : Picked) -> Bool {
  ffi_picked_opened(self)
}

///|
/// Return the files chosen by the user in a `Picked` result (`[]` when dismissed or blocked).
///
/// - **Extension**: Safe accessor for `@effect/ui/html/HtmlFiles.Picked.files`.
pub fn Picked::files(self : Picked) -> Array[WebFile] {
  let raw : FixedArray[WebFile] = ffi_picked_files(self).cast()
  Array::from_fixed_array(raw)
}

///|
/// Open the browser file picker as a typed `IssuedCmd` and dispatch `on_picked`.
///
/// - **Extension**: Typed `IssuedCmd` wrapper over `@effect/ui/html/HtmlFiles.pick`.
pub fn[Msg, R] pick(
  on_picked : (Picked) -> Msg,
  accept? : ArrayView[String],
  multiple? : Bool,
  capture? : String,
) -> @Ui.IssuedCmd[Msg, R] {
  let on_picked = fn(p) { @ffi.box_value(on_picked(p)) }
  let issued = match (accept, multiple, capture) {
    (Some(a), Some(m), Some(c)) =>
      html_files_pick(on_picked, accept=a, multiple=m, capture=c)
    (Some(a), Some(m), None) => html_files_pick(on_picked, accept=a, multiple=m)
    (Some(a), None, Some(c)) => html_files_pick(on_picked, accept=a, capture=c)
    (Some(a), None, None) => html_files_pick(on_picked, accept=a)
    (None, Some(m), Some(c)) =>
      html_files_pick(on_picked, multiple=m, capture=c)
    (None, Some(m), None) => html_files_pick(on_picked, multiple=m)
    (None, None, Some(c)) => html_files_pick(on_picked, capture=c)
    (None, None, None) => html_files_pick(on_picked)
  }
  @ffi.js(issued).cast()
}

///|
extern "js" fn ffi_found_flag(f : @ffi.Js) -> Bool =
  #| (f) => Boolean(f && f.found)

///|
#module("effect/ui/html/Html")
extern "js" fn ffi_html_component(opts : @ffi.Js) -> @ffi.Js = "component"

///|
extern "js" fn ffi_html_tag(h : @ffi.Js, tag : String) -> @ffi.Js =
  #| (h, tag) => (h && tag in h) ? h[tag] : h.el(tag)

///|
/// Start an HTML `<section>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<section>` element builder over `@effect/ui/html/Html.Elements.section`.
pub fn[Props, Msg, R] section(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "section").cast()
}

///|
/// Start an HTML `<main>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<main>` element builder over `@effect/ui/html/Html.Elements.main`.
pub fn[Props, Msg, R] main_el(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "main").cast()
}

///|
/// Start an HTML `<header>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<header>` element builder over `@effect/ui/html/Html.Elements.header`.
pub fn[Props, Msg, R] header(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "header").cast()
}

///|
/// Start an HTML `<footer>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<footer>` element builder over `@effect/ui/html/Html.Elements.footer`.
pub fn[Props, Msg, R] footer(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "footer").cast()
}

///|
/// Start an HTML `<nav>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<nav>` element builder over `@effect/ui/html/Html.Elements.nav`.
pub fn[Props, Msg, R] nav(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "nav").cast()
}

///|
/// Start an HTML `<article>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<article>` element builder over `@effect/ui/html/Html.Elements.article`.
pub fn[Props, Msg, R] article(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "article").cast()
}

///|
/// Start an HTML `<aside>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<aside>` element builder over `@effect/ui/html/Html.Elements.aside`.
pub fn[Props, Msg, R] aside(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "aside").cast()
}

///|
/// Start an HTML `<div>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<div>` element builder over `@effect/ui/html/Html.Elements.div`.
pub fn[Props, Msg, R] div(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "div").cast()
}

///|
/// Start an HTML `<span>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<span>` element builder over `@effect/ui/html/Html.Elements.span`.
pub fn[Props, Msg, R] span(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "span").cast()
}

///|
/// Start an HTML `<p>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<p>` element builder over `@effect/ui/html/Html.Elements.p`.
pub fn[Props, Msg, R] p(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "p").cast()
}

///|
/// Start an HTML `<h1>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<h1>` element builder over `@effect/ui/html/Html.Elements.h1`.
pub fn[Props, Msg, R] h1(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "h1").cast()
}

///|
/// Start an HTML `<h2>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<h2>` element builder over `@effect/ui/html/Html.Elements.h2`.
pub fn[Props, Msg, R] h2(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "h2").cast()
}

///|
/// Start an HTML `<h3>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<h3>` element builder over `@effect/ui/html/Html.Elements.h3`.
pub fn[Props, Msg, R] h3(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "h3").cast()
}

///|
/// Start an HTML `<button>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<button>` element builder over `@effect/ui/html/Html.Elements.button`.
pub fn[Props, Msg, R] button(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "button").cast()
}

///|
/// Start an HTML `<input>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<input>` element builder over `@effect/ui/html/Html.Elements.input`.
pub fn[Props, Msg, R] input(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "input").cast()
}

///|
/// Start an HTML `<label>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<label>` element builder over `@effect/ui/html/Html.Elements.label`.
pub fn[Props, Msg, R] label(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "label").cast()
}

///|
/// Start an HTML `<form>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<form>` element builder over `@effect/ui/html/Html.Elements.form`.
pub fn[Props, Msg, R] form(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "form").cast()
}

///|
/// Start an HTML `<dialog>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<dialog>` element builder over `@effect/ui/html/Html.Elements.dialog`.
pub fn[Props, Msg, R] dialog(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "dialog").cast()
}

///|
/// Start an HTML `<ul>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<ul>` element builder over `@effect/ui/html/Html.Elements.ul`.
pub fn[Props, Msg, R] ul(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "ul").cast()
}

///|
/// Start an HTML `<li>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<li>` element builder over `@effect/ui/html/Html.Elements.li`.
pub fn[Props, Msg, R] li(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "li").cast()
}

///|
/// Start an HTML `<a>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<a>` element builder over `@effect/ui/html/Html.Elements.a`.
pub fn[Props, Msg, R] a(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "a").cast()
}

///|
/// Start an HTML `<output>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<output>` element builder over `@effect/ui/html/Html.Elements.output`.
pub fn[Props, Msg, R] output(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "output").cast()
}

///|
/// Start an HTML `<img>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<img>` element builder over `@effect/ui/html/Html.Elements.img`.
pub fn[Props, Msg, R] img(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "img").cast()
}

///|
/// Start an HTML `<fieldset>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<fieldset>` element builder over `@effect/ui/html/Html.Elements.fieldset`.
pub fn[Props, Msg, R] fieldset(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "fieldset").cast()
}

///|
/// Start an HTML `<legend>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<legend>` element builder over `@effect/ui/html/Html.Elements.legend`.
pub fn[Props, Msg, R] legend(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "legend").cast()
}

///|
/// Join class tokens into one class string, skipping empty ones (`Html.classNames`).
///
/// - **Upstream**: `@effect/ui/html/Html.classNames`
pub fn join_class_names(names : ArrayView[String]) -> String {
  // `classNames` is variadic; folding pairwise keeps its rules (empty tokens are skipped).
  names.fold(init="", fn(acc, name) { ffi_class_names2(acc, name) })
}

///|
#module("effect/ui/html/Html")
extern "js" fn ffi_class_names2(a : String, b : String) -> String = "classNames"

///|
/// Join optional CSS class tokens via `@effect/ui/html/Html.classNames`.
/// `None` and empty strings are omitted; remaining tokens are space-joined verbatim.
///
/// - **Extension**: Typed variadic wrapper over `@effect/ui/html/Html.classNames`.
pub fn class_names(tokens : ArrayView[String?]) -> String {
  let len = tokens.length()
  if len == 0 {
    return ffi_html_class_names_0()
  }
  fn tok(v : String?) -> @ffi.Js {
    match v {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    }
  }

  if len == 1 {
    return ffi_html_class_names_1(tok(tokens[0]))
  }
  let mut acc = ffi_html_class_names_2(tok(tokens[0]), tok(tokens[1]))
  for i = 2; i < len; i = i + 1 {
    acc = ffi_html_class_names_2(@ffi.js(acc), tok(tokens[i]))
  }
  acc
}

///|
/// A typed Custom Element (Web Component) binding (`effect/ui/html/Html.customElement`).
#external
pub type CustomElement

///|
#module("effect/ui/html/Html")
extern "js" fn ffi_ov_html_custom_element(cfg : @ffi.Js) -> @ffi.Js = "customElement"

///|
extern "js" fn ffi_custom_el_cfg(tag : String) -> @ffi.Js =
  #| (tag) => ({ tag })

///|
extern "js" fn ffi_custom_el_invoke(el : @ffi.Js, h : @ffi.Js) -> @ffi.Js =
  #| (el, h) => el(h)

///|
extern "js" fn ffi_custom_el_tag(el : @ffi.Js) -> String =
  #| (el) => String(el && el.tag ? el.tag : "")

///|
/// Bind a Custom Element tag (must be lowercase with a hyphen, e.g. `"my-picker"`) to the HTML vocabulary (`Html.customElement`).
///
/// - **Upstream**: `effect/ui/html/Html.customElement`
pub fn define_element(tag : String) -> CustomElement {
  ffi_ov_html_custom_element(ffi_custom_el_cfg(tag)).cast()
}

///|
/// Return the custom element's HTML tag name.
///
/// - **Upstream**: `effect/ui/html/Html.CustomElementBinding.tag`
pub fn CustomElement::tag(self : CustomElement) -> String {
  ffi_custom_el_tag(@ffi.js(self))
}

///|
/// Start building this custom element inside an HTML `ViewCtx`.
///
/// - **Upstream**: `effect/ui/html/Html.CustomElementBinding`
pub fn[Props, Msg, R] CustomElement::render(
  self : CustomElement,
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_custom_el_invoke(@ffi.js(self), @ffi.js(h)).cast()
}

///|
#module("effect/ui/html/HtmlCommand")
extern "js" fn ffi_html_cmd_select(
  el_ref : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "select"

///|
extern "js" fn ffi_select_range_opts(
  start : @ffi.Js,
  end : @ffi.Js,
  direction : @ffi.Js,
) -> @ffi.Js =
  #| (start, end, direction) => {
  #|   const o = {};
  #|   if (start !== undefined) o.start = start;
  #|   if (end !== undefined) o.end = end;
  #|   if (direction !== undefined) o.direction = direction;
  #|   return Object.keys(o).length === 0 ? undefined : o;
  #| }

///|
/// Select a UTF-16 character range `[start, end)` in the referenced `<input>` or `<textarea>` after commit (`HtmlCommand.select`).
/// Omitting `start` selects all text; omitting `end` collapses the caret at `start`.
///
/// - **Upstream**: `effect/ui/html/HtmlCommand.select`
pub fn[N, Msg, R] select_range(
  el_ref : @Ui.ElemRef[N],
  on_done : (Bool) -> Msg,
  start? : Int32,
  end? : Int32,
  direction? : String,
) -> @Ui.IssuedCmd[Msg, R] {
  let opts = ffi_select_range_opts(
    match start {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    match end {
      Some(e) => @ffi.js(e)
      None => @ffi.ffi_undefined()
    },
    match direction {
      Some(d) => @ffi.js(d)
      None => @ffi.ffi_undefined()
    },
  )
  ffi_html_cmd_select(
    @ffi.js(el_ref),
    fn(f) { @ffi.box_value(on_done(ffi_found_flag(f))) },
    opts,
  ).cast()
}

///|
#module("effect/ui/html/HtmlFiles")
extern "js" fn ffi_ov_html_files_download(file : @ffi.Js) -> @ffi.Js = "download"

///|
/// Namespace handle for `effect/ui/html/HtmlFiles` typed helpers.
pub(all) struct HtmlFiles {}

///|
/// Request a browser download of `file` under its filename (`HtmlFiles.download`).
///
/// - **Upstream**: `effect/ui/html/HtmlFiles.download`
pub fn[E, R] HtmlFiles::download(file : WebFile) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ov_html_files_download(@ffi.js(file)))
}

///|
extern "js" fn ffi_payload_files_arr(p : @ffi.Js) -> FixedArray[@ffi.Js] =
  #| (p) => (p && Array.isArray(p.files) ? p.files : [])

///|
/// Extract typed `WebFile` entries from an input `change`, clipboard `paste`, or `drop` `DomEventPayload`.
///
/// - **Upstream**: `effect/ui/html/Html.PastePayload.files`
pub fn payload_files(payload : @Ui.DomEventPayload) -> Array[WebFile] {
  let raw = ffi_payload_files_arr(@ffi.js(payload))
  Array::makei(raw.length(), fn(i) { raw[i].cast() })
}

///|
/// One construct recovered as text by `markdown_parser_parse_markdown_lenient` (`effect/ui/html/MarkdownParser.Problem`).
#derive(Eq, Debug)
pub(all) struct MarkdownProblem {
  line : Int32
  message : String
}

///|
extern "js" fn ffi_lenient_problems_arr(
  parsed : @ffi.Js,
) -> FixedArray[@ffi.Js] =
  #| (p) => (p && Array.isArray(p.problems) ? p.problems : [])

///|
extern "js" fn ffi_problem_line(p : @ffi.Js) -> @ffi.Js =
  #| (p) => (p && typeof p.line === "number" ? p.line : 0)

///|
extern "js" fn ffi_problem_message(p : @ffi.Js) -> String =
  #| (p) => String(p && p.message != null ? p.message : "")

///|
/// Read the ordered `MarkdownProblem` diagnostics from a `LenientParsed` result (`LenientParsed.problems`).
///
/// - **Upstream**: `effect/ui/html/MarkdownParser.LenientParsed.problems`
pub fn LenientParsed::problems(self : LenientParsed) -> Array[MarkdownProblem] {
  let raw = ffi_lenient_problems_arr(@ffi.js(self))
  Array::makei(raw.length(), fn(i) {
    let item = raw[i]
    {
      line: @ffi.ffi_to_int32(ffi_problem_line(item)),
      message: ffi_problem_message(item),
    }
  })
}
