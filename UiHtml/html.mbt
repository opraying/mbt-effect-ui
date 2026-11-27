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
) -> @Ui.UiComp[Props, Model, Msg, R] {
  let wrapped_init = fn(ctx : @ffi.Js) -> @ffi.Js { @ffi.js(init(ctx.cast())) }
  let wrapped_update = fn(ctx : @ffi.Js, msg : @ffi.Js) -> @ffi.Js {
    @ffi.js(update(ctx.cast(), msg.cast()))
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
  let comp_def = ffi_html_component(
    ffi_html_def_opts(name, ffi_html_schema_any()),
  )
  ffi_make_html_comp(
    comp_def, wrapped_init, wrapped_update, wrapped_view, wrapped_subs,
  ).cast()
}

///|
extern "js" fn ffi_html_def_opts(
  name : String,
  any_schema : @ffi.Js,
) -> @ffi.Js =
  #| (name, anySchema) => ({ name, props: anySchema, model: anySchema, message: anySchema })

///|
#module("@effect/ui/html/Html")
extern "js" fn ffi_html_component(opts : @ffi.Js) -> @ffi.Js = "component"

///|
#module("effect/SchemaRepresentation")
extern "js" fn ffi_html_schema_from_repr(
  doc : @ffi.Js,
  rev : @ffi.Js,
) -> @ffi.Js = "fromRepresentation"

///|
extern "js" fn ffi_html_any_doc() -> @ffi.Js =
  #| () => ({ representation: { _tag: "Any", checks: [] }, references: {} })

///|
extern "js" fn ffi_html_empty_rev() -> @ffi.Js =
  #| () => ({ revivers: [] })

///|
fn ffi_html_schema_any() -> @ffi.Js {
  ffi_html_schema_from_repr(ffi_html_any_doc(), ffi_html_empty_rev())
}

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
/// Start an HTML `<div>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<div>` element builder over `@effect/ui/html/Html.Elements.div`.
pub fn[Props, Msg, R] html_div(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("div")
}

///|
/// Start an HTML `<span>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<span>` element builder over `@effect/ui/html/Html.Elements.span`.
pub fn[Props, Msg, R] html_span(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("span")
}

///|
/// Start an HTML `<p>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<p>` element builder over `@effect/ui/html/Html.Elements.p`.
pub fn[Props, Msg, R] html_p(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  h.el("p")
}

///|
/// Start an HTML `<h1>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<h1>` element builder over `@effect/ui/html/Html.Elements.h1`.
pub fn[Props, Msg, R] html_h1(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("h1")
}

///|
/// Start an HTML `<button>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<button>` element builder over `@effect/ui/html/Html.Elements.button`.
pub fn[Props, Msg, R] html_button(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("button")
}

///|
/// Start an HTML `<input>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<input>` element builder over `@effect/ui/html/Html.Elements.input`.
pub fn[Props, Msg, R] html_input(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("input")
}

///|
/// Start an HTML `<label>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<label>` element builder over `@effect/ui/html/Html.Elements.label`.
pub fn[Props, Msg, R] html_label(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("label")
}

///|
/// Start an HTML `<form>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<form>` element builder over `@effect/ui/html/Html.Elements.form`.
pub fn[Props, Msg, R] html_form(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("form")
}

///|
/// Start an HTML `<ul>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<ul>` element builder over `@effect/ui/html/Html.Elements.ul`.
pub fn[Props, Msg, R] html_ul(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("ul")
}

///|
/// Start an HTML `<li>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<li>` element builder over `@effect/ui/html/Html.Elements.li`.
pub fn[Props, Msg, R] html_li(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("li")
}

///|
/// Start an HTML `<a>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<a>` element builder over `@effect/ui/html/Html.Elements.a`.
pub fn[Props, Msg, R] html_a(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  h.el("a")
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
