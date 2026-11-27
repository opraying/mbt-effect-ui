/// - **Overlay**: builder-values — Ergonomic MoonBit constructors and headless UI parts wrappers over @effect/ui-kit.

///|
/// Parts handle passed to the `view` closure of `kit_checkbox`.
#external
pub type CheckboxParts

///|
/// Parts handle passed to the `view` closure of `kit_switch`.
#external
pub type SwitchParts

///|
/// Parts handle passed to the `view` closure of `kit_tabs`.
#external
pub type TabsParts

///|
/// Parts handle passed to the `view` closure of `kit_dialog`.
#external
pub type DialogParts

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

///|
/// Whether the Checkbox is currently checked.
///
/// - **Extension**: Resolved state accessor on `CheckboxParts`.
pub fn CheckboxParts::checked(self : CheckboxParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "checked")
}

///|
/// Whether the Checkbox is currently in mixed/indeterminate state.
///
/// - **Extension**: Resolved state accessor on `CheckboxParts`.
pub fn CheckboxParts::indeterminate(self : CheckboxParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "indeterminate")
}

///|
/// Whether the Checkbox is disabled.
///
/// - **Extension**: Resolved state accessor on `CheckboxParts`.
pub fn CheckboxParts::disabled(self : CheckboxParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Enhance an HTML `<button>` builder with Checkbox ARIA attributes, keyboard handling, and toggle click.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Checkbox` root button.
pub fn[Msg, R] CheckboxParts::root(
  self : CheckboxParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(button)).cast()
}

///|
/// Enhance an HTML `<span>` builder with Checkbox indicator state attributes (`aria-hidden="true"`).
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Checkbox` indicator span.
pub fn[Msg, R] CheckboxParts::indicator(
  self : CheckboxParts,
  span : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "indicator", @ffi.js(span)).cast()
}

///|
/// Render a headless `@effect/ui-kit/Checkbox` inside an HTML `ViewCtx` (`html_component`).
///
/// - **Extension**: Headless `@effect/ui-kit/Checkbox` component wrapper.
pub fn[Props, Msg, R] kit_checkbox(
  h : @Ui.ViewCtx[Props],
  checked~ : Bool,
  on_toggle~ : (Bool) -> Msg,
  indeterminate~ : Bool = false,
  disabled~ : Bool = false,
  read_only~ : Bool = false,
  required~ : Bool = false,
  name? : String,
  key? : String,
  view~ : (CheckboxParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_checkbox_opts(
    checked,
    indeterminate,
    disabled,
    read_only,
    required,
    match name {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(c : Bool) -> @ffi.Js { @ffi.js(on_toggle(c)) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_checkbox(@ffi.js(h), opts).cast()
}

///|
#module("@effect/ui-kit/Checkbox")
extern "js" fn ffi_kit_checkbox(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Checkbox"

///|
extern "js" fn ffi_checkbox_opts(
  checked : Bool,
  indeterminate : Bool,
  disabled : Bool,
  read_only : Bool,
  required : Bool,
  name : @ffi.Js,
  key : @ffi.Js,
  on_toggle : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (checked, indeterminate, disabled, readOnly, required, name, key, onToggle, view) => {
  #|   const props = { checked, indeterminate, disabled, readOnly, required };
  #|   if (name !== undefined) props.name = name;
  #|   const opts = { props, onEmit: { Toggled: (ev) => onToggle(Boolean(ev && ev.checked)) }, view };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Whether the Switch is currently checked.
///
/// - **Extension**: Resolved state accessor on `SwitchParts`.
pub fn SwitchParts::checked(self : SwitchParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "checked")
}

///|
/// Whether the Switch is disabled.
///
/// - **Extension**: Resolved state accessor on `SwitchParts`.
pub fn SwitchParts::disabled(self : SwitchParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Enhance an HTML `<button>` builder with Switch `role="switch"` ARIA, state attributes, and click toggle.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Switch` root button.
pub fn[Msg, R] SwitchParts::root(
  self : SwitchParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(button)).cast()
}

///|
/// Enhance an HTML `<span>` builder with Switch thumb state attributes (`aria-hidden="true"`).
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Switch` thumb span.
pub fn[Msg, R] SwitchParts::thumb(
  self : SwitchParts,
  span : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "thumb", @ffi.js(span)).cast()
}

///|
/// Render a headless `@effect/ui-kit/Switch` inside an HTML `ViewCtx` (`html_component`).
///
/// - **Extension**: Headless `@effect/ui-kit/Switch` view helper.
pub fn[Props, Msg, R] kit_switch(
  h : @Ui.ViewCtx[Props],
  checked~ : Bool,
  on_toggle~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  read_only~ : Bool = false,
  required~ : Bool = false,
  name? : String,
  view~ : (SwitchParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_switch_opts(
    checked,
    disabled,
    read_only,
    required,
    match name {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
    fn(c : Bool) -> @ffi.Js { @ffi.js(on_toggle(c)) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_switch(@ffi.js(h), opts).cast()
}

///|
#module("@effect/ui-kit/Switch")
extern "js" fn ffi_kit_switch(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Switch"

///|
extern "js" fn ffi_switch_opts(
  checked : Bool,
  disabled : Bool,
  read_only : Bool,
  required : Bool,
  name : @ffi.Js,
  on_toggle : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (checked, disabled, readOnly, required, name, onToggle, view) => {
  #|   const props = { checked, disabled, readOnly, required };
  #|   if (name !== undefined) props.name = name;
  #|   return { props, onToggle: (ev) => onToggle(Boolean(ev && ev.checked)), view };
  #| }

///|
/// Return the currently selected tab value, if any.
///
/// - **Extension**: Active tab accessor on `TabsParts`.
pub fn TabsParts::value(self : TabsParts) -> String? {
  let raw = ffi_part_prop(@ffi.js(self), "value")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Enhance a container builder enclosing the tablist and panels.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tabs` root element.
pub fn[Msg, R] TabsParts::root(
  self : TabsParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Enhance a builder with `role="tablist"` and roving focus keyboard wiring.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tabs` list element.
pub fn[Msg, R] TabsParts::list(
  self : TabsParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "list", @ffi.js(el)).cast()
}

///|
/// Enhance a `<button>` or `<a>` builder for tab `value` with `role="tab"`, ARIA selection, and click handlers.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tabs` tab trigger element.
pub fn[Msg, R] TabsParts::tab(
  self : TabsParts,
  button : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_tabs_tab(@ffi.js(self), @ffi.js(button), value).cast()
}

///|
/// Enhance a panel container builder for `value`; returns `None` while the panel is hidden unless kept mounted.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tabs` panel element.
pub fn[Msg, R] TabsParts::panel(
  self : TabsParts,
  div : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_tabs_panel(@ffi.js(self), @ffi.js(div), value)
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Render headless `@effect/ui-kit/Tabs` inside an HTML `ViewCtx` (`tabs` entries are `(value, disabled)`).
///
/// - **Extension**: Headless `@effect/ui-kit/Tabs` component wrapper.
pub fn[Props, Msg, R] kit_tabs(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  tabs~ : ArrayView[(String, Bool)],
  on_select~ : (String) -> Msg,
  orientation~ : String = "horizontal",
  key? : String,
  view~ : (TabsParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(tabs.length(), fn(i) { tabs[i].0 })
  let disableds = FixedArray::makei(tabs.length(), fn(i) { tabs[i].1 })
  let opts = ffi_tabs_opts(
    match value {
      Some(v) => @ffi.js(v)
      None => @ffi.ffi_null()
    },
    vals,
    disableds,
    orientation,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(v : String) -> @ffi.Js { @ffi.js(on_select(v)) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_tabs(@ffi.js(h), opts).cast()
}

///|
#module("@effect/ui-kit/Tabs")
extern "js" fn ffi_kit_tabs(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Tabs"

///|
extern "js" fn ffi_tabs_tab(
  parts : @ffi.Js,
  el : @ffi.Js,
  val : String,
) -> @ffi.Js =
  #| (p, element, value) => p.tab({ element, value })

///|
extern "js" fn ffi_tabs_panel(
  parts : @ffi.Js,
  el : @ffi.Js,
  val : String,
) -> @ffi.Js =
  #| (p, element, value) => p.panel({ element, value })

///|
extern "js" fn ffi_tabs_opts(
  value : @ffi.Js,
  tab_vals : FixedArray[String],
  tab_disableds : FixedArray[Bool],
  orientation : String,
  key : @ffi.Js,
  on_select : (String) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, tabVals, tabDisableds, orientation, key, onSelect, view) => {
  #|   const tabs = [];
  #|   for (let i = 0; i < tabVals.length; i++) {
  #|     tabs.push({ value: tabVals[i], disabled: tabDisableds[i] });
  #|   }
  #|   const opts = {
  #|     props: { value, tabs, orientation },
  #|     onEmit: { Selected: (ev) => onSelect(String(ev && ev.value !== undefined ? ev.value : "")) },
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Whether the Dialog is currently requested open.
///
/// - **Extension**: Resolved state accessor on `DialogParts`.
pub fn DialogParts::open(self : DialogParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Whether the Dialog portal is mounted in the DOM (including exit transition frames).
///
/// - **Extension**: Mounted state accessor on `DialogParts`.
pub fn DialogParts::mounted(self : DialogParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "mounted")
}

///|
/// Enhance a trigger `<button>` builder with dialog opener semantics and ARIA attributes.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` trigger button.
pub fn[Msg, R] DialogParts::trigger(
  self : DialogParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(button)).cast()
}

///|
/// Enhance a `<dialog>` portal builder; returns `None` while the dialog is unmounted.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` portal `<dialog>`.
pub fn[Msg, R] DialogParts::portal(
  self : DialogParts,
  dialog_el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_call_part(@ffi.js(self), "portal", @ffi.js(dialog_el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Enhance a backdrop `<div>` builder; returns `None` when backdrop is omitted (e.g. nested dialogs).
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` backdrop element.
pub fn[Msg, R] DialogParts::backdrop(
  self : DialogParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_call_part(@ffi.js(self), "backdrop", @ffi.js(div))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Enhance a popup `<div>` builder holding the dialog's main content.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` popup container.
pub fn[Msg, R] DialogParts::popup(
  self : DialogParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "popup", @ffi.js(div)).cast()
}

///|
/// Enhance a heading (`<h1>`..`<h6>`) builder wiring `aria-labelledby` onto the dialog.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` title element.
pub fn[Msg, R] DialogParts::title(
  self : DialogParts,
  heading : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "title", @ffi.js(heading)).cast()
}

///|
/// Enhance a `<p>` builder wiring `aria-describedby` onto the dialog.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` description element.
pub fn[Msg, R] DialogParts::description(
  self : DialogParts,
  p_el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "description", @ffi.js(p_el)).cast()
}

///|
/// Enhance a close `<button>` builder that triggers `on_open_change(false)` on press.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` close button.
pub fn[Msg, R] DialogParts::close(
  self : DialogParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "close", @ffi.js(button)).cast()
}

///|
/// Render a headless `@effect/ui-kit/Dialog` inside an HTML `ViewCtx` (`html_component`).
///
/// - **Extension**: Headless `@effect/ui-kit/Dialog` component wrapper.
pub fn[Props, Msg, R] kit_dialog(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  modal~ : Bool = true,
  top_layer~ : Bool = true,
  key? : String,
  view~ : (DialogParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_dialog_opts(
    open,
    modal,
    top_layer,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(next_open : Bool) -> @ffi.Js { @ffi.js(on_open_change(next_open)) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_dialog(@ffi.js(h), opts).cast()
}

///|
#module("@effect/ui-kit/Dialog")
extern "js" fn ffi_kit_dialog(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Dialog"

///|
extern "js" fn ffi_dialog_opts(
  open : Bool,
  modal : Bool,
  top_layer : Bool,
  key : @ffi.Js,
  on_open_change : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, modal, topLayer, key, onOpenChange, view) => {
  #|   const opts = {
  #|     props: { open, modal, topLayer },
  #|     onEmit: {
  #|       RequestedOpen: () => onOpenChange(true),
  #|       RequestedClose: () => onOpenChange(false),
  #|     },
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
extern "js" fn ffi_part_bool(p : @ffi.Js, k : String) -> Bool =
  #| (p, k) => Boolean(p && p[k])

///|
extern "js" fn ffi_part_prop(p : @ffi.Js, k : String) -> @ffi.Js =
  #| (p, k) => p ? p[k] : undefined

///|
extern "js" fn ffi_call_part(
  p : @ffi.Js,
  method_name : String,
  el : @ffi.Js,
) -> @ffi.Js =
  #| (p, m, el) => p[m](el)
