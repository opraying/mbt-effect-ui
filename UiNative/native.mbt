/// - **Overlay**: builder-values — Typed React Native / Fabric components (`component`, `emit_component`, `view`, `text`, `scroll`, `input`) over @effect/ui-native.

///|
#module("@effect/ui-native/Native")
extern "js" fn ffi_ov_native_component(opts : @ffi.Js) -> @ffi.Js = "component"

///|
#module("@effect/ui-native/Native")
extern "js" fn ffi_ov_native_clear(host : @ffi.Js, node : @ffi.Js) -> Unit = "clear"

///|
#module("@effect/ui-native/Native")
extern "js" fn ffi_ov_native_set_selection(
  host : @ffi.Js,
  node : @ffi.Js,
  start : Int32,
  end : @ffi.Js,
) -> Unit = "setSelection"

///|
extern "js" fn ffi_ov_native_tag(h : @ffi.Js, tag : String) -> @ffi.Js =
  #| (h, tag) => h[tag] !== undefined ? h[tag] : h.el(tag)

///|
/// Build a React Native / Fabric Elm-Architecture component (`Native.component(...).make(...)`).
///
/// - **Upstream**: `@effect/ui-native/Native.component`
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
  let comp_def = ffi_ov_native_component(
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
/// Build an event-emitting React Native / Fabric component (`Native.component(...).make(...)`).
///
/// - **Upstream**: `@effect/ui-native/Native.component`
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
  let comp_def = ffi_ov_native_component(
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
/// Start a native `<view>` layout builder inside `ViewCtx` (`h.view`).
///
/// - **Upstream**: `@effect/ui-native/Native.Elements.view`
pub fn[Props, Msg, R] view(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_native_tag(@ffi.js(h), "view").cast()
}

///|
/// Start a native `<text>` builder inside `ViewCtx` (`h.text`).
///
/// - **Upstream**: `@effect/ui-native/Native.Elements.text`
pub fn[Props, Msg, R] text(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_native_tag(@ffi.js(h), "text").cast()
}

///|
/// Start a native `<scroll>` (ScrollView) builder inside `ViewCtx` (`h.scroll`).
///
/// - **Upstream**: `@effect/ui-native/Native.Elements.scroll`
pub fn[Props, Msg, R] scroll(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_native_tag(@ffi.js(h), "scroll").cast()
}

///|
/// Start a native `<input>` (TextInput) builder inside `ViewCtx` (`h.input`).
///
/// - **Upstream**: `@effect/ui-native/Native.Elements.input`
pub fn[Props, Msg, R] input(h : @Ui.ViewCtx[Props]) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_native_tag(@ffi.js(h), "input").cast()
}

///|
/// Clear the text of a native `<input>` node on `host` (`Native.clear`).
///
/// - **Upstream**: `@effect/ui-native/Native.clear`
pub fn clear_input(host : Host, node : NativeNode) -> Unit {
  ffi_ov_native_clear(@ffi.js(host), @ffi.js(node))
}

///|
/// Move the caret or selection range `[start, end)` on a native `<input>` node (`Native.setSelection`).
///
/// - **Upstream**: `@effect/ui-native/Native.setSelection`
pub fn set_input_selection(
  host : Host,
  node : NativeNode,
  start~ : Int32,
  end? : Int32,
) -> Unit {
  ffi_ov_native_set_selection(
    @ffi.js(host),
    @ffi.js(node),
    start,
    match end {
      Some(e) => @ffi.js(e)
      None => @ffi.ffi_undefined()
    },
  )
}

///|
/// Look up the live `NativeNode` currently bound to `ref_` inside an effect with `@Ui.Refs`.
///
/// - **Extension**: Typed `NativeNode` lookup over `@Ui.refs` and `@Ui.Refs::lookup`.
pub fn[E, R : @Ui.HasRefs] lookup_node(
  ref_ : @Ui.ElemRef[NativeNode],
) -> @Effect.Effect[NativeNode?, E, R] {
  @Ui.refs().flat_map(fn(rs) { rs.lookup(ref_) })
}
