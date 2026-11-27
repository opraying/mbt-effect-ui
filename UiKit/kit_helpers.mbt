/// - **Overlay**: builder-values — Ergonomic MoonBit constructors and utility helpers over @effect/ui-kit headless components.

///|
/// Build a minimal Typeahead `State` positioned at the start of an item list.
///
/// - **Extension**: Constructor for `Typeahead.step` state tuple.
pub fn typeahead_initial() -> (String, Double, Double) {
  ("", -1.0, -1.0)
}

///|
/// Build a selectable Typeahead item (`Typeahead.Item`) from an id and display label.
///
/// - **Extension**: Constructor wrapper for `@effect/ui-kit/Typeahead.Item`.
pub fn typeahead_item(
  value : String,
  label : String,
  disabled~ : Bool = false,
) -> Item {
  ffi_typeahead_item(value, label, disabled).cast()
}

///|
extern "js" fn ffi_typeahead_item(
  id : String,
  label : String,
  disabled : Bool,
) -> @ffi.Js =
  #| (id, label, disabled) => ({ id, label, textValue: label, disabled })

///|
/// Run one typeahead search step using the previous `(typed, typed_from, matched)` state tuple.
///
/// - **Extension**: Tuple-state wrapper delegating to `typeahead_step`.
pub fn typeahead_advance(
  state : (String, Double, Double),
  key : String,
  items : ArrayView[Item],
  from? : Double,
) -> ((String, Double, Double), Int32) {
  let step = match from {
    Some(f) =>
      typeahead_step(
        typed=state.0,
        typed_from=state.1,
        matched=state.2,
        key,
        items,
        from=f,
      )
    None =>
      typeahead_step(
        typed=state.0,
        typed_from=state.1,
        matched=state.2,
        key,
        items,
      )
  }
  let idx = @ffi.ffi_to_int32(ffi_step_index(@ffi.js(step)))
  let next_typed = ffi_step_state_str(@ffi.js(step), "typed")
  let next_from = ffi_step_state_num(@ffi.js(step), "typedFrom")
  let next_matched = ffi_step_state_num(@ffi.js(step), "matched")
  ((next_typed, next_from, next_matched), idx)
}

///|
extern "js" fn ffi_step_index(step : @ffi.Js) -> @ffi.Js =
  #| (s) => s.index

///|
extern "js" fn ffi_step_state_str(step : @ffi.Js, k : String) -> String =
  #| (s, k) => String(s.state?.[k] ?? "")

///|
extern "js" fn ffi_step_state_num(step : @ffi.Js, k : String) -> Double =
  #| (s, k) => Number(s.state?.[k] ?? -1)

///|
/// Build a virtual scroll viewport window range given item count, row height, scroll offset, and viewport height.
///
/// - **Extension**: Viewport range calculation helper matching `@effect/ui-kit/VirtualList`.
pub fn virtual_list_window(
  count : Int32,
  item_height : Double,
  scroll_top : Double,
  viewport_height : Double,
  overscan~ : Int32 = 2,
) -> (Int32, Int32) {
  let start_raw = (scroll_top / item_height).to_int() - overscan
  let start = if start_raw < 0 { 0 } else { start_raw }
  let visible = (viewport_height / item_height).ceil().to_int() + overscan * 2
  let end_raw = start + visible
  let end = if end_raw > count { count } else { end_raw }
  (start, end)
}

///|
/// Render a headless `@effect/ui-kit/Button` wrapping a child label inside `ViewCtx`.
///
/// - **Extension**: Styled/headless button view helper matching `@effect/ui-kit/Button`.
pub fn[Props, Msg, R] kit_button_view(
  h : @Ui.ViewCtx[Props],
  label : String,
  on_press? : Msg,
  disabled~ : Bool = false,
) -> @Ui.ViewNode[Msg, R] {
  let btn = h
    .el("button")
    .attr("type", "button")
    .bool_attr("disabled", disabled)
  let bound = match on_press {
    Some(m) => if disabled { btn } else { btn.on("click", m) }
    None => btn
  }
  bound.text_child(label)
}
