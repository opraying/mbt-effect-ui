/// - **Overlay**: builder-values — Typed HTML element builders and Html.component helpers over @effect/ui/html/Html without opraying/js.

///|
/// Build an HTML-vocabulary Elm-Architecture component (`Html.component(...).make(...)`).
///
/// - **Extension**: Typed HTML component constructor over `@effect/ui/html/Html.component`.
pub fn[Props, Model, Msg, R] html_component(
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
  props_schema? : @Ui.AnySchema[Props],
  model_schema? : @Ui.AnySchema[Model],
  msg_schema? : @Ui.AnySchema[Msg],
) -> @Ui.UiComp[Props, Model, Msg, R] {
  let wrapped_init = fn(ctx : @ffi.Js) -> @ffi.Js { @ffi.js(init(ctx.cast())) }
  let wrapped_update = fn(ctx : @ffi.Js, msg : @ffi.Js) -> @ffi.Js {
    @ffi.js(update(ctx.cast(), @ffi.ffi_unbox_msg(msg).cast()))
  }
  let wrapped_view = fn(h : @ffi.Js, model : @ffi.Js) -> @ffi.Js {
    @ffi.js(view(h.cast(), model.cast()))
  }
  let wrapped_subs = match subscriptions {
    Some(sfn) =>
      ffi_html_wrap_subs(fn(
        model : @ffi.Js,
        props : @ffi.Js,
      ) -> FixedArray[@ffi.Js] {
        let arr = sfn(model.cast(), props.cast())
        FixedArray::makei(arr.length(), fn(i) { @ffi.js(arr[i]) })
      })
    None => @ffi.ffi_undefined()
  }
  let any_s = @ffi.ffi_schema_any()
  let ps = match props_schema {
    Some(s) => @ffi.js(s)
    None => any_s
  }
  let ms = match model_schema {
    Some(s) => @ffi.js(s)
    None => any_s
  }
  let mgs = match msg_schema {
    Some(s) => @ffi.js(s)
    None => any_s
  }
  let qs = match queries {
    Some(list) => @ffi.js(@Ui.CompQuery::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_html_component(
    ffi_html_def_opts(name, ps, ms, mgs, @ffi.ffi_undefined(), qs),
  )
  ffi_make_html_comp(
    comp_def, wrapped_init, wrapped_update, wrapped_view, wrapped_subs,
  ).cast()
}

///|
/// Build an event-emitting HTML component (`Html.component(...).make(...)`) for parent `ViewCtx::child_on`.
///
/// - **Extension**: Typed HTML component with `Events` over `@effect/ui/html/Html.component`.
pub fn[Props, Model, Msg, Ev, R] html_emit_component(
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
  props_schema? : @Ui.AnySchema[Props],
  model_schema? : @Ui.AnySchema[Model],
  msg_schema? : @Ui.AnySchema[Msg],
  events_schema? : @Ui.AnySchema[Ev],
) -> @Ui.UiEmitComp[Props, Model, Msg, Ev, R] {
  let wrapped_init = fn(ctx : @ffi.Js) -> @ffi.Js { @ffi.js(init(ctx.cast())) }
  let wrapped_update = fn(ctx : @ffi.Js, msg : @ffi.Js) -> @ffi.Js {
    @ffi.js(update(ctx.cast(), @ffi.ffi_unbox_msg(msg).cast()))
  }
  let wrapped_view = fn(h : @ffi.Js, model : @ffi.Js) -> @ffi.Js {
    @ffi.js(view(h.cast(), model.cast()))
  }
  let wrapped_subs = match subscriptions {
    Some(sfn) =>
      ffi_html_wrap_subs(fn(
        model : @ffi.Js,
        props : @ffi.Js,
      ) -> FixedArray[@ffi.Js] {
        let arr = sfn(model.cast(), props.cast())
        FixedArray::makei(arr.length(), fn(i) { @ffi.js(arr[i]) })
      })
    None => @ffi.ffi_undefined()
  }
  let any_s = @ffi.ffi_schema_any()
  let ps = match props_schema {
    Some(s) => @ffi.js(s)
    None => any_s
  }
  let ms = match model_schema {
    Some(s) => @ffi.js(s)
    None => any_s
  }
  let mgs = match msg_schema {
    Some(s) => @ffi.js(s)
    None => any_s
  }
  let es = match events_schema {
    Some(s) => @ffi.js(s)
    None => any_s
  }
  let qs = match queries {
    Some(list) => @ffi.js(@Ui.CompQuery::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_html_component(
    ffi_html_def_opts(name, ps, ms, mgs, es, qs),
  )
  ffi_make_html_comp(
    comp_def, wrapped_init, wrapped_update, wrapped_view, wrapped_subs,
  ).cast()
}

///|
/// Focus the element identified by `el_ref` after commit and emit `on_done(found)`.
///
/// - **Extension**: Typed `IssuedCmd` wrapper over `@effect/ui/html/HtmlCommand.focus`.
pub fn[N, Msg, R] html_focus(
  el_ref : @Ui.ElemRef[N],
  on_done : (Bool) -> Msg,
  prevent_scroll? : Bool,
) -> @Ui.IssuedCmd[Msg, R] {
  let issued = match prevent_scroll {
    Some(p) =>
      html_command_focus(
        el_ref,
        fn(f) { on_done(ffi_found_flag(@ffi.js(f))) },
        prevent_scroll=p,
      )
    None =>
      html_command_focus(el_ref, fn(f) { on_done(ffi_found_flag(@ffi.js(f))) })
  }
  @ffi.js(issued).cast()
}

///|
/// Blur the element identified by `el_ref` after commit and emit `on_done(found)`.
///
/// - **Extension**: Typed `IssuedCmd` wrapper over `@effect/ui/html/HtmlCommand.blur`.
pub fn[N, Msg, R] html_blur(
  el_ref : @Ui.ElemRef[N],
  on_done : (Bool) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  @ffi.js(
    html_command_blur(el_ref, fn(f) { on_done(ffi_found_flag(@ffi.js(f))) }),
  ).cast()
}

///|
/// Measure the bounding `Rect?` of the element identified by `el_ref` after commit.
///
/// - **Extension**: Typed `IssuedCmd` wrapper over `@effect/ui/html/HtmlCommand.measure`.
pub fn[N, Msg, R] html_measure(
  el_ref : @Ui.ElemRef[N],
  on_rect : (Rect?) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  @ffi.js(html_command_measure(el_ref, on_rect)).cast()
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
pub fn[Msg, R] html_pick(
  on_picked : (Picked) -> Msg,
  accept? : ArrayView[String],
  multiple? : Bool,
  capture? : String,
) -> @Ui.IssuedCmd[Msg, R] {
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
extern "js" fn ffi_html_def_opts(
  name : String,
  props_schema : @ffi.Js,
  model_schema : @ffi.Js,
  msg_schema : @ffi.Js,
  events_schema : @ffi.Js,
  queries : @ffi.Js,
) -> @ffi.Js =
  #| (name, propsSchema, modelSchema, msgSchema, eventsSchema, queries) => {
  #|   const o = { name, props: propsSchema, model: modelSchema, message: msgSchema };
  #|   if (eventsSchema !== undefined) o.events = eventsSchema;
  #|   if (queries !== undefined) o.queries = queries;
  #|   return o;
  #| }

///|
#module("@effect/ui/html/Html")
extern "js" fn ffi_html_component(opts : @ffi.Js) -> @ffi.Js = "component"

///|
extern "js" fn ffi_html_wrap_subs(
  f : (@ffi.Js, @ffi.Js) -> FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (f) => ({ model, props }) => f(model, props)

///|
extern "js" fn ffi_make_html_comp(
  comp_def : @ffi.Js,
  init_fn : (@ffi.Js) -> @ffi.Js,
  update_fn : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  view_fn : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  subs_fn : @ffi.Js,
) -> @ffi.Js =
  #| (compDef, initFn, updateFn, viewFn, subsFn) => {
  #|   const opts = { init: initFn, update: updateFn, view: viewFn };
  #|   if (subsFn !== undefined) opts.subscriptions = subsFn;
  #|   return compDef.make(opts);
  #| }

///|
extern "js" fn ffi_html_tag(h : @ffi.Js, tag : String) -> @ffi.Js =
  #| (h, tag) => (h && tag in h) ? h[tag] : h.el(tag)

///|
/// Start an HTML `<div>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<div>` element builder over `@effect/ui/html/Html.Elements.div`.
pub fn[Props, Msg, R] html_div(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "div").cast()
}

///|
/// Start an HTML `<span>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<span>` element builder over `@effect/ui/html/Html.Elements.span`.
pub fn[Props, Msg, R] html_span(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "span").cast()
}

///|
/// Start an HTML `<p>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<p>` element builder over `@effect/ui/html/Html.Elements.p`.
pub fn[Props, Msg, R] html_p(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "p").cast()
}

///|
/// Start an HTML `<h1>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<h1>` element builder over `@effect/ui/html/Html.Elements.h1`.
pub fn[Props, Msg, R] html_h1(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "h1").cast()
}

///|
/// Start an HTML `<h2>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<h2>` element builder over `@effect/ui/html/Html.Elements.h2`.
pub fn[Props, Msg, R] html_h2(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "h2").cast()
}

///|
/// Start an HTML `<h3>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<h3>` element builder over `@effect/ui/html/Html.Elements.h3`.
pub fn[Props, Msg, R] html_h3(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "h3").cast()
}

///|
/// Start an HTML `<button>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<button>` element builder over `@effect/ui/html/Html.Elements.button`.
pub fn[Props, Msg, R] html_button(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "button").cast()
}

///|
/// Start an HTML `<input>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<input>` element builder over `@effect/ui/html/Html.Elements.input`.
pub fn[Props, Msg, R] html_input(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "input").cast()
}

///|
/// Start an HTML `<label>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<label>` element builder over `@effect/ui/html/Html.Elements.label`.
pub fn[Props, Msg, R] html_label(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "label").cast()
}

///|
/// Start an HTML `<form>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<form>` element builder over `@effect/ui/html/Html.Elements.form`.
pub fn[Props, Msg, R] html_form(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "form").cast()
}

///|
/// Start an HTML `<dialog>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<dialog>` element builder over `@effect/ui/html/Html.Elements.dialog`.
pub fn[Props, Msg, R] html_dialog(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "dialog").cast()
}

///|
/// Start an HTML `<ul>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<ul>` element builder over `@effect/ui/html/Html.Elements.ul`.
pub fn[Props, Msg, R] html_ul(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "ul").cast()
}

///|
/// Start an HTML `<li>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<li>` element builder over `@effect/ui/html/Html.Elements.li`.
pub fn[Props, Msg, R] html_li(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "li").cast()
}

///|
/// Start an HTML `<a>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<a>` element builder over `@effect/ui/html/Html.Elements.a`.
pub fn[Props, Msg, R] html_a(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "a").cast()
}

///|
/// Start an HTML `<output>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<output>` element builder over `@effect/ui/html/Html.Elements.output`.
pub fn[Props, Msg, R] html_output(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_html_tag(@ffi.js(h), "output").cast()
}

///|
/// Join truthy CSS class names into a space-delimited class string.
///
/// - **Extension**: Space-joined CSS class helper matching `@effect/ui/html/Html.classNames`.
pub fn join_class_names(names : ArrayView[String]) -> String {
  let out : Array[String] = []
  for n in names {
    if n != "" {
      out.push(n)
    }
  }
  out.join(" ")
}

///|
/// Join optional CSS class tokens via `@effect/ui/html/Html.classNames`.
/// `None` and empty strings are omitted; remaining tokens are space-joined verbatim.
///
/// - **Extension**: Typed variadic wrapper over `@effect/ui/html/Html.classNames`.
pub fn html_class_names(tokens : ArrayView[String?]) -> String {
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
