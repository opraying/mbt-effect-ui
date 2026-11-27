/// - **Overlay**: builder-values — Typed OpenTUI components (`box`, `text`, `input`, `scrollbox`) and view builders over @effect/ui-opentui.

///|
/// Build an OpenTUI Elm-Architecture component (`OpenTui.component(...).make(...)`).
///
/// - **Extension**: Typed OpenTUI component constructor wrapper over `@effect/ui-opentui/OpenTui.component`.
pub fn[Props, Model, Msg, R] opentui_make_component(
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
      ffi_ot_wrap_subs(fn(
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
  let comp_def = ffi_ot_component(ffi_ot_def_opts(name, ps, ms, mgs, qs))
  ffi_make_ot_comp(
    comp_def, wrapped_init, wrapped_update, wrapped_view, wrapped_subs,
  ).cast()
}

///|
extern "js" fn ffi_ot_def_opts(
  name : String,
  props_schema : @ffi.Js,
  model_schema : @ffi.Js,
  msg_schema : @ffi.Js,
  queries : @ffi.Js,
) -> @ffi.Js =
  #| (name, propsSchema, modelSchema, msgSchema, queries) => {
  #|   const o = { name, props: propsSchema, model: modelSchema, message: msgSchema };
  #|   if (queries !== undefined) o.queries = queries;
  #|   return o;
  #| }

///|
#module("@effect/ui-opentui/OpenTui")
extern "js" fn ffi_ot_component(opts : @ffi.Js) -> @ffi.Js = "component"

///|
extern "js" fn ffi_ot_wrap_subs(
  f : (@ffi.Js, @ffi.Js) -> FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (f) => ({ model, props }) => f(model, props)

///|
extern "js" fn ffi_make_ot_comp(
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
/// Start an OpenTUI `<box>` layout builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<box>` builder over `@effect/ui-opentui/OpenTui.Elements.box`.
pub fn[Props, Msg, R] ot_box(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  h.el("box")
}

///|
/// Start an OpenTUI `<text>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<text>` builder over `@effect/ui-opentui/OpenTui.Elements.text`.
pub fn[Props, Msg, R] ot_text(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("text")
}

///|
/// Start an OpenTUI `<scrollbox>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<scrollbox>` builder over `@effect/ui-opentui/OpenTui.Elements.scrollbox`.
pub fn[Props, Msg, R] ot_scrollbox(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("scrollbox")
}

///|
/// Start an OpenTUI `<input>` builder inside `ViewCtx`.
///
/// - **Extension**: Typed `<input>` builder over `@effect/ui-opentui/OpenTui.Elements.input`.
pub fn[Props, Msg, R] ot_input(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  h.el("input")
}
