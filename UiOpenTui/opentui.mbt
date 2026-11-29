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
  let qs = match queries {
    Some(list) => @ffi.js(@Ui.CompQuery::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_ot_component(
    @ffi.ffi_component_def_opts(
      name,
      @ffi.ffi_props_schema_or_data(props_schema),
      @ffi.ffi_model_schema_or_unshipped(model_schema),
      @ffi.ffi_schema_or_any(msg_schema),
      @ffi.ffi_undefined(),
      @ffi.ffi_undefined(),
      qs,
    ),
  )
  @ffi.ffi_component_make(
    comp_def,
    @ffi.ffi_component_make_opts(init, update, view, subscriptions),
  ).cast()
}

///|
#module("@effect/ui-opentui/OpenTui")
extern "js" fn ffi_ot_component(opts : @ffi.Js) -> @ffi.Js = "component"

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

///|
extern "js" fn ffi_ot_scroll_pos_xy(x : Double, y : Double) -> @ffi.Js =
  #| (x, y) => ({ x, y })

///|
/// Construct a 2D `ScrollPosition` (`{ x, y }`) in terminal cells for OpenTUI scroll commands.
///
/// - **Extension**: 2D coordinate constructor for `@effect/ui-opentui/OpenTui.ScrollPosition`.
pub fn ScrollPosition::make(x~ : Int32 = 0, y~ : Int32 = 0) -> ScrollPosition {
  ffi_ot_scroll_pos_xy(x.to_double(), y.to_double()).cast()
}

///|
/// Construct a 1D `ScrollPosition` (vertical cell offset) for OpenTUI scroll commands.
///
/// - **Extension**: Numeric offset constructor for `@effect/ui-opentui/OpenTui.ScrollPosition`.
pub fn ScrollPosition::from_int(offset : Int32) -> ScrollPosition {
  @ffi.js(offset.to_double()).cast()
}

///|
/// Wrap a constant MoonBit message `Msg` as an OpenTUI Subscription `Handler`.
///
/// - **Extension**: Constant message constructor for `@effect/ui-opentui/OpenTuiSubscription` `Handler`.
pub fn[Msg] Handler::from_msg(msg : Msg) -> Handler {
  @ffi.box_value(msg).cast()
}

///|
/// Wrap an event decoder callback into an OpenTUI Subscription `Handler`.
///
/// - **Extension**: Callback constructor for `@effect/ui-opentui/OpenTuiSubscription` `Handler`.
pub fn[Msg] Handler::from_fn(f : (@Ui.DomEventPayload) -> Msg?) -> Handler {
  @ffi.js(fn(ev : @ffi.Js) -> @ffi.Js {
    match f(ev.cast()) {
      Some(m) => @ffi.box_value(m)
      None => @ffi.ffi_undefined()
    }
  }).cast()
}
