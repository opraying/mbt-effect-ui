/// - **Overlay**: builder-values — Ergonomic MoonBit constructors and headless UI parts wrappers over @effect/ui-kit.

///|
/// Render a typed `@effect/ui-kit/Button` inside an HTML `ViewCtx`.
/// Supports `disabled`, `focusable_when_disabled`, custom `button_type`, optional `element` stacking,
/// and typed `on_press` message delivery without unsafe type erasures.
///
/// - **Extension**: Headless `@effect/ui-kit/Button` typed wrapper.
pub fn[Props, Msg, R] button(
  h : @Ui.ViewCtx[Props],
  on_press? : Msg,
  disabled~ : Bool = false,
  pending~ : Bool = false,
  focusable_when_disabled~ : Bool = false,
  button_type~ : String = "button",
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let opts = ffi_button_opts(
    match element {
      Some(el) => @ffi.js(el)
      None => @ffi.ffi_undefined()
    },
    disabled || pending,
    focusable_when_disabled || pending,
    button_type,
    match (on_press, disabled || pending) {
      (Some(msg), false) => @ffi.ffi_box_msg(@ffi.js(msg))
      _ => @ffi.ffi_undefined()
    },
  )
  let b : @Ui.ViewBuilder[Msg, R] = ffi_kit_button(@ffi.js(h), opts).cast()
  if pending {
    b.attr("aria-busy", "true").attr("data-pending", "")
  } else {
    b
  }
}

///|
#module("effect/ui/kit/Button")
extern "js" fn ffi_kit_button(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Button"

///|
extern "js" fn ffi_button_opts(
  element : @ffi.Js,
  disabled : Bool,
  focusable_when_disabled : Bool,
  button_type : String,
  on_press : @ffi.Js,
) -> @ffi.Js =
  #| (element, disabled, focusableWhenDisabled, buttonType, onPress) => {
  #|   const opts = { props: { disabled, focusableWhenDisabled, type: buttonType } };
  #|   if (element !== undefined) opts.element = element;
  #|   if (onPress !== undefined) opts.onPress = onPress;
  #|   return opts;
  #| }

///|
/// Render a controlled `@effect/ui-kit/Input` inside an HTML `ViewCtx`.
/// Binds `value`, `disabled`, optional `element` stacking, and typed `on_update` callbacks
/// without unsafe `%identity` bridges.
///
/// - **Extension**: Headless `@effect/ui-kit/Input` typed wrapper.
pub fn[Props, Msg, R] input(
  h : @Ui.ViewCtx[Props],
  value~ : String,
  on_update? : (String) -> Msg,
  disabled~ : Bool = false,
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let on_update_fn : @ffi.Js = match on_update {
    Some(cb) =>
      @ffi.js(fn(val : String) -> @ffi.Js { @ffi.ffi_box_msg(@ffi.js(cb(val))) })
    None => @ffi.ffi_undefined()
  }
  let opts = ffi_input_opts(
    match element {
      Some(el) => @ffi.js(el)
      None => @ffi.ffi_undefined()
    },
    value,
    disabled,
    on_update_fn,
  )
  ffi_kit_input(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Input")
extern "js" fn ffi_kit_input(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Input"

///|
extern "js" fn ffi_input_opts(
  element : @ffi.Js,
  value : String,
  disabled : Bool,
  on_update : @ffi.Js,
) -> @ffi.Js =
  #| (element, value, disabled, onUpdate) => {
  #|   const opts = { props: { value, disabled } };
  #|   if (element !== undefined) opts.element = element;
  #|   if (onUpdate !== undefined) {
  #|     opts.onUpdate = (ev) => onUpdate(String(ev && ev.value !== undefined ? ev.value : ""));
  #|   }
  #|   return opts;
  #| }

///|
/// Parts handle passed to the `view` closure of `checkbox`.
#external
pub type CheckboxParts

///|
/// Parts handle passed to the `view` closure of `switch`.
#external
pub type SwitchParts

///|
/// Parts handle passed to the `view` closure of `tabs`.
#external
pub type TabsParts

///|
/// Parts handle passed to the `view` closure of `dialog`.
#external
pub type DialogParts

///|
/// Parts handle passed to the `view` closure of `collapsible`.
#external
pub type CollapsibleParts

///|
/// Parts handle passed to the `view` closure of `accordion`.
#external
pub type AccordionParts

///|
/// Parts handle passed to the `view` closure of `accordion_item`.
#external
pub type AccordionItemParts

///|
/// Parts handle passed to the `view` closure of `radio_group`.
#external
pub type RadioGroupParts

///|
/// Parts handle passed to the `view` closure of `tooltip`.
#external
pub type TooltipParts

///|
/// Parts handle passed to the `view` closure of `popover`.
#external
pub type PopoverParts

///|
/// Parts handle passed to the `view` closure of `select`.
#external
pub type SelectParts

///|
/// Parts handle passed to the `view` closure of `progress`.
#external
pub type ProgressParts

///|
/// Parts handle passed to the `view` closure of `slider`.
#external
pub type SliderParts

///|
/// Keyboard typeahead buffer stored in a component `Model` (`@effect/ui-kit/Typeahead.State`).
/// `typed_from` and `matched` are item indices, `-1` meaning "none".
#derive(Eq, Debug)
pub struct TypeaheadState {
  typed : String
  typed_from : Int32
  matched : Int32
}

///|
/// The empty typeahead buffer (`Typeahead.initial`).
///
/// - **Extension**: Typed `Typeahead.initial` constant.
pub fn TypeaheadState::initial() -> TypeaheadState {
  { typed: "", typed_from: -1, matched: -1, }
}

///|
/// Whether the user is mid-word, so a space key extends the search instead of activating (`Typeahead.isTyping`).
///
/// - **Extension**: Pure MoonBit `Typeahead.isTyping`.
pub fn TypeaheadState::is_typing(self : TypeaheadState) -> Bool {
  self.typed != ""
}

///|
/// Clear the typed buffer while keeping the last match (`Typeahead.reset`).
///
/// - **Extension**: Pure MoonBit `Typeahead.reset`.
pub fn TypeaheadState::reset(self : TypeaheadState) -> TypeaheadState {
  if self.typed == "" {
    self
  } else {
    { ..self, typed: "", }
  }
}

///|
/// Append `key` and search `items` (`Typeahead.step`), returning the next state and the matched index.
/// `from` is the currently highlighted index searches start after when the buffer is empty.
///
/// - **Extension**: Typed `Typeahead.step` wrapper returning `(TypeaheadState, Int32?)`.
pub fn TypeaheadState::advance(
  self : TypeaheadState,
  key : String,
  items : ArrayView[Item],
  from? : Int32,
) -> (TypeaheadState, Int32?) {
  let typed_from = self.typed_from.to_double()
  let matched = self.matched.to_double()
  let step = match from {
    Some(f) =>
      typeahead_step(
        typed=self.typed,
        typed_from~,
        matched~,
        key,
        items,
        from=f.to_double(),
      )
    None => typeahead_step(typed=self.typed, typed_from~, matched~, key, items)
  }
  let idx = @ffi.ffi_to_int32(ffi_step_index(@ffi.js(step)))
  let next : TypeaheadState = {
    typed: ffi_step_state_str(@ffi.js(step), "typed"),
    typed_from: ffi_step_state_num(@ffi.js(step), "typedFrom").to_int(),
    matched: ffi_step_state_num(@ffi.js(step), "matched").to_int(),
  }
  (next, if idx < 0 { None } else { Some(idx) })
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
extern "js" fn ffi_step_index(step : @ffi.Js) -> @ffi.Js =
  #| (s) => s.index

///|
extern "js" fn ffi_step_state_str(step : @ffi.Js, k : String) -> String =
  #| (s, k) => String(s.state?.[k] ?? "")

///|
extern "js" fn ffi_step_state_num(step : @ffi.Js, k : String) -> Double =
  #| (s, k) => Number(s.state?.[k] ?? -1)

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
/// Render a headless `@effect/ui-kit/Checkbox` inside an HTML `ViewCtx` (`component`).
///
/// - **Extension**: Headless `@effect/ui-kit/Checkbox` component wrapper.
pub fn[Props, Msg, R] checkbox(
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
    fn(c : Bool) -> @ffi.Js { @ffi.ffi_box_msg(@ffi.js(on_toggle(c))) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_checkbox(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Checkbox")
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
  #|   const opts = { props, onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({ Toggled: (ev) => onToggle(Boolean(ev && ev.checked)) }), view };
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
/// Whether the Switch is read-only.
///
/// - **Extension**: Resolved state accessor on `SwitchParts`.
pub fn SwitchParts::read_only(self : SwitchParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "readOnly")
}

///|
/// Whether the Switch is marked required.
///
/// - **Extension**: Resolved state accessor on `SwitchParts`.
pub fn SwitchParts::required(self : SwitchParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "required")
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
/// Render a headless `@effect/ui-kit/Switch` inside an HTML `ViewCtx` (`component`).
///
/// - **Extension**: Headless `@effect/ui-kit/Switch` view helper.
pub fn[Props, Msg, R] switch(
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
    fn(c : Bool) -> @ffi.Js { @ffi.ffi_box_msg(@ffi.js(on_toggle(c))) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_switch(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Switch")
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
pub fn[Props, Msg, R] tabs(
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
    fn(v : String) -> @ffi.Js { @ffi.ffi_box_msg(@ffi.js(on_select(v))) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_tabs(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Tabs")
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
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({ Selected: (ev) => onSelect(String(ev && ev.value !== undefined ? ev.value : "")) }),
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
/// Enhance a `<div>` portal builder; returns `None` while the dialog is unmounted.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Dialog` portal `<div>`.
pub fn[Msg, R] DialogParts::portal(
  self : DialogParts,
  div_el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_call_part(@ffi.js(self), "portal", @ffi.js(div_el))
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
/// Render a headless `@effect/ui-kit/Dialog` inside an HTML `ViewCtx` (`component`).
///
/// - **Extension**: Headless `@effect/ui-kit/Dialog` component wrapper.
pub fn[Props, Msg, R] dialog(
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
    fn(next_open : Bool) -> @ffi.Js {
      @ffi.ffi_box_msg(@ffi.js(on_open_change(next_open)))
    },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_dialog(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Dialog")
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
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({
  #|       RequestedOpen: () => onOpenChange(true),
  #|       RequestedClose: () => onOpenChange(false),
  #|     }),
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

///|
extern "js" fn ffi_part_str(p : @ffi.Js, k : String) -> String =
  #| (p, k) => String(p && p[k] !== undefined && p[k] !== null ? p[k] : "")

///|
extern "js" fn ffi_part_num(v : @ffi.Js) -> Double =
  #| (v) => Number(v)

///|
extern "js" fn ffi_js_array_len(arr : @ffi.Js) -> @ffi.Js =
  #| (a) => Array.isArray(a) ? a.length : 0

///|
extern "js" fn ffi_js_array_str_at(arr : @ffi.Js, i : Int32) -> String =
  #| (a, i) => String(a[i] ?? "")

///|
extern "js" fn ffi_js_array_num_at(arr : @ffi.Js, i : Int32) -> Double =
  #| (a, i) => Number(a[i] ?? 0)

///|
fn ffi_js_str_array_to_mbt(arr : @ffi.Js) -> Array[String] {
  let len = @ffi.ffi_to_int32(ffi_js_array_len(arr))
  Array::makei(len, fn(i) { ffi_js_array_str_at(arr, i) })
}

///|
fn ffi_js_num_array_to_mbt(arr : @ffi.Js) -> Array[Double] {
  let len = @ffi.ffi_to_int32(ffi_js_array_len(arr))
  Array::makei(len, fn(i) { ffi_js_array_num_at(arr, i) })
}

///|
/// Whether the Collapsible panel is open.
///
/// - **Extension**: Resolved state accessor on `CollapsibleParts`.
pub fn CollapsibleParts::open(self : CollapsibleParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Whether the Collapsible is disabled.
///
/// - **Extension**: Resolved state accessor on `CollapsibleParts`.
pub fn CollapsibleParts::disabled(self : CollapsibleParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Whether the Collapsible panel is currently mounted in the DOM.
///
/// - **Extension**: Mounted state accessor on `CollapsibleParts`.
pub fn CollapsibleParts::mounted(self : CollapsibleParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "mounted")
}

///|
/// Return the Collapsible panel transition status (`Some("starting")`, `Some("ending")`, or `None`).
///
/// - **Extension**: Resolved transition status accessor on `CollapsibleParts`.
pub fn CollapsibleParts::transition_status(self : CollapsibleParts) -> String? {
  let raw = ffi_part_prop(@ffi.js(self), "transitionStatus")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Enhance a container builder enclosing the collapsible trigger and panel.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Collapsible` root element.
pub fn[Msg, R] CollapsibleParts::root(
  self : CollapsibleParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Enhance a `<button>` builder with collapsible ARIA attributes and click toggling.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Collapsible` trigger button.
pub fn[Msg, R] CollapsibleParts::trigger(
  self : CollapsibleParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(button)).cast()
}

///|
/// Enhance a panel builder; returns `None` while closed unless kept mounted.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Collapsible` panel element.
pub fn[Msg, R] CollapsibleParts::panel(
  self : CollapsibleParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_call_part(@ffi.js(self), "panel", @ffi.js(div))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Render a headless `@effect/ui-kit/Collapsible` inside an HTML `ViewCtx`.
///
/// - **Extension**: Headless `@effect/ui-kit/Collapsible` component wrapper.
pub fn[Props, Msg, R] collapsible(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  keep_mounted~ : Bool = false,
  key? : String,
  view~ : (CollapsibleParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_collapsible_opts(
    open,
    disabled,
    keep_mounted,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(next_open : Bool) -> @ffi.Js {
      @ffi.ffi_box_msg(@ffi.js(on_open_change(next_open)))
    },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_collapsible(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Collapsible")
extern "js" fn ffi_kit_collapsible(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Collapsible"

///|
extern "js" fn ffi_collapsible_opts(
  open : Bool,
  disabled : Bool,
  keep_mounted : Bool,
  key : @ffi.Js,
  on_open_change : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, disabled, keepMounted, key, onOpenChange, view) => {
  #|   const opts = {
  #|     props: { open, disabled, keepMounted },
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({ Toggled: (ev) => onOpenChange(Boolean(ev && ev.open)) }),
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Return the currently expanded Accordion item values.
///
/// - **Extension**: Resolved open-item list accessor on `AccordionParts`.
pub fn AccordionParts::value(self : AccordionParts) -> Array[String] {
  ffi_js_str_array_to_mbt(ffi_part_prop(@ffi.js(self), "value"))
}

///|
/// Whether all items in the Accordion are disabled.
///
/// - **Extension**: Resolved state accessor on `AccordionParts`.
pub fn AccordionParts::disabled(self : AccordionParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Whether the Accordion allows multiple items to be open at once.
///
/// - **Extension**: Resolved state accessor on `AccordionParts`.
pub fn AccordionParts::multiple(self : AccordionParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "multiple")
}

///|
/// Return the Accordion layout orientation (`"vertical"` or `"horizontal"`).
///
/// - **Extension**: Resolved state accessor on `AccordionParts`.
pub fn AccordionParts::orientation(self : AccordionParts) -> String {
  ffi_part_str(@ffi.js(self), "orientation")
}

///|
/// Enhance a `<div>` container builder wrapping `AccordionItem` children.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Accordion` root container.
pub fn[Msg, R] AccordionParts::root(
  self : AccordionParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui-kit/Accordion` inside an HTML `ViewCtx`.
///
/// - **Extension**: Headless `@effect/ui-kit/Accordion` component wrapper.
pub fn[Props, Msg, R] accordion(
  h : @Ui.ViewCtx[Props],
  value~ : ArrayView[String],
  on_value_change~ : (Array[String]) -> Msg,
  multiple~ : Bool = false,
  disabled~ : Bool = false,
  keep_mounted~ : Bool = false,
  orientation~ : String = "vertical",
  key? : String,
  view~ : (AccordionParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(value.length(), fn(i) { value[i] })
  let opts = ffi_accordion_opts(
    vals,
    multiple,
    disabled,
    keep_mounted,
    orientation,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(raw_vals : @ffi.Js) -> @ffi.Js {
      @ffi.ffi_box_msg(
        @ffi.js(on_value_change(ffi_js_str_array_to_mbt(raw_vals))),
      )
    },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_accordion(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Accordion")
extern "js" fn ffi_kit_accordion(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Accordion"

///|
extern "js" fn ffi_accordion_opts(
  value : FixedArray[String],
  multiple : Bool,
  disabled : Bool,
  keep_mounted : Bool,
  orientation : String,
  key : @ffi.Js,
  on_value_change : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, multiple, disabled, keepMounted, orientation, key, onValueChange, view) => {
  #|   const opts = {
  #|     props: { value: Array.from(value), multiple, disabled, keepMounted, orientation },
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({ Toggled: (ev) => onValueChange(ev && ev.value ? ev.value : []) }),
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Return the item's `value` identifier.
///
/// - **Extension**: Resolved state accessor on `AccordionItemParts`.
pub fn AccordionItemParts::value(self : AccordionItemParts) -> String {
  ffi_part_str(@ffi.js(self), "value")
}

///|
/// Whether this AccordionItem is currently open.
///
/// - **Extension**: Resolved state accessor on `AccordionItemParts`.
pub fn AccordionItemParts::open(self : AccordionItemParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Whether this AccordionItem is disabled.
///
/// - **Extension**: Resolved state accessor on `AccordionItemParts`.
pub fn AccordionItemParts::disabled(self : AccordionItemParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Whether this AccordionItem panel is currently mounted in the DOM.
///
/// - **Extension**: Mounted state accessor on `AccordionItemParts`.
pub fn AccordionItemParts::mounted(self : AccordionItemParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "mounted")
}

///|
/// Return the resolved orientation inherited from the parent Accordion.
///
/// - **Extension**: Resolved state accessor on `AccordionItemParts`.
pub fn AccordionItemParts::orientation(self : AccordionItemParts) -> String {
  ffi_part_str(@ffi.js(self), "orientation")
}

///|
/// Return the resolved zero-based position of this AccordionItem within its Accordion, if assigned.
///
/// - **Extension**: Resolved index accessor on `AccordionItemParts`.
pub fn AccordionItemParts::index(self : AccordionItemParts) -> Int32? {
  let raw = ffi_part_prop(@ffi.js(self), "index")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(@ffi.ffi_to_int32(raw))
  }
}

///|
/// Return the AccordionItem panel transition status (`Some("starting")`, `Some("ending")`, or `None`).
///
/// - **Extension**: Resolved transition status accessor on `AccordionItemParts`.
pub fn AccordionItemParts::transition_status(
  self : AccordionItemParts,
) -> String? {
  let raw = ffi_part_prop(@ffi.js(self), "transitionStatus")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Enhance a `<div>` container builder for an Accordion item.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/AccordionItem` root container.
pub fn[Msg, R] AccordionItemParts::root(
  self : AccordionItemParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(div)).cast()
}

///|
/// Enhance a heading (`<h1>`..`<h6>`) builder wrapping the item's trigger.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/AccordionItem` header element.
pub fn[Msg, R] AccordionItemParts::header(
  self : AccordionItemParts,
  heading : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "header", @ffi.js(heading)).cast()
}

///|
/// Enhance a `<button>` builder toggling this Accordion item.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/AccordionItem` trigger button.
pub fn[Msg, R] AccordionItemParts::trigger(
  self : AccordionItemParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(button)).cast()
}

///|
/// Enhance a panel `<div>` builder; returns `None` while closed unless kept mounted.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/AccordionItem` panel element.
pub fn[Msg, R] AccordionItemParts::panel(
  self : AccordionItemParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_call_part(@ffi.js(self), "panel", @ffi.js(div))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Render a headless `@effect/ui-kit/AccordionItem` inside `accordion`'s view closure.
///
/// - **Extension**: Headless `@effect/ui-kit/AccordionItem` component wrapper.
pub fn[Props, Msg, R] accordion_item(
  h : @Ui.ViewCtx[Props],
  value~ : String,
  disabled~ : Bool = false,
  keep_mounted? : Bool,
  key? : String,
  view~ : (AccordionItemParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let effective_key = match key {
    Some(k) => k
    None => value
  }
  let opts = ffi_accordion_item_opts(
    value,
    disabled,
    match keep_mounted {
      Some(km) => @ffi.js(km)
      None => @ffi.ffi_undefined()
    },
    effective_key,
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_accordion_item(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Accordion")
extern "js" fn ffi_kit_accordion_item(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "AccordionItem"

///|
extern "js" fn ffi_accordion_item_opts(
  value : String,
  disabled : Bool,
  keep_mounted : @ffi.Js,
  key : String,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, disabled, keepMounted, key, view) => {
  #|   const props = { value, disabled };
  #|   if (keepMounted !== undefined) props.keepMounted = keepMounted;
  #|   return { key, props, view };
  #| }

///|
/// Return the currently selected RadioGroup value, if any.
///
/// - **Extension**: Resolved state accessor on `RadioGroupParts`.
pub fn RadioGroupParts::value(self : RadioGroupParts) -> String? {
  let raw = ffi_part_prop(@ffi.js(self), "value")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Whether the RadioGroup is disabled.
///
/// - **Extension**: Resolved state accessor on `RadioGroupParts`.
pub fn RadioGroupParts::disabled(self : RadioGroupParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Whether the RadioGroup is read-only.
///
/// - **Extension**: Resolved state accessor on `RadioGroupParts`.
pub fn RadioGroupParts::read_only(self : RadioGroupParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "readOnly")
}

///|
/// Whether selection in the RadioGroup is required.
///
/// - **Extension**: Resolved state accessor on `RadioGroupParts`.
pub fn RadioGroupParts::required(self : RadioGroupParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "required")
}

///|
/// Enhance a `<div>` builder with `role="radiogroup"`, roving focus, and arrow navigation.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/RadioGroup` root element.
pub fn[Msg, R] RadioGroupParts::root(
  self : RadioGroupParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(div)).cast()
}

///|
/// Enhance a `<button>` builder for choice `value` with `role="radio"`, ARIA state, and keyboard/click handling.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/RadioGroup` radio button.
pub fn[Msg, R] RadioGroupParts::radio(
  self : RadioGroupParts,
  button : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_radio_part(@ffi.js(self), @ffi.js(button), value).cast()
}

///|
/// Enhance an indicator `<span>` builder for `value`; returns `None` when unchecked unless `keep_mounted=true`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/RadioGroup` indicator span.
pub fn[Msg, R] RadioGroupParts::indicator(
  self : RadioGroupParts,
  span : @Ui.ViewBuilder[Msg, R],
  value : String,
  keep_mounted~ : Bool = false,
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_radio_indicator_part(
    @ffi.js(self),
    @ffi.js(span),
    value,
    keep_mounted,
  )
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_radio_part(
  p : @ffi.Js,
  el : @ffi.Js,
  value : String,
) -> @ffi.Js =
  #| (p, element, value) => p.radio({ element, value })

///|
extern "js" fn ffi_radio_indicator_part(
  p : @ffi.Js,
  el : @ffi.Js,
  value : String,
  keep_mounted : Bool,
) -> @ffi.Js =
  #| (p, element, value, keepMounted) => p.indicator({ element, value, keepMounted })

///|
/// Render a headless `@effect/ui-kit/RadioGroup` inside an HTML `ViewCtx` (`items` entries are `(value, disabled)`).
///
/// - **Extension**: Headless `@effect/ui-kit/RadioGroup` component wrapper.
pub fn[Props, Msg, R] radio_group(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  items~ : ArrayView[(String, Bool)],
  on_pick~ : (String) -> Msg,
  disabled~ : Bool = false,
  read_only~ : Bool = false,
  required~ : Bool = false,
  name? : String,
  key? : String,
  view~ : (RadioGroupParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(items.length(), fn(i) { items[i].0 })
  let disableds = FixedArray::makei(items.length(), fn(i) { items[i].1 })
  let opts = ffi_radio_group_opts(
    match value {
      Some(v) => @ffi.js(v)
      None => @ffi.ffi_null()
    },
    vals,
    disableds,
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
    fn(v : String) -> @ffi.Js { @ffi.ffi_box_msg(@ffi.js(on_pick(v))) },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_radio_group(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/RadioGroup")
extern "js" fn ffi_kit_radio_group(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "RadioGroup"

///|
extern "js" fn ffi_radio_group_opts(
  value : @ffi.Js,
  item_vals : FixedArray[String],
  item_disableds : FixedArray[Bool],
  disabled : Bool,
  read_only : Bool,
  required : Bool,
  name : @ffi.Js,
  key : @ffi.Js,
  on_pick : (String) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, itemVals, itemDisableds, disabled, readOnly, required, name, key, onPick, view) => {
  #|   const items = [];
  #|   for (let i = 0; i < itemVals.length; i++) {
  #|     items.push({ value: itemVals[i], disabled: itemDisableds[i] });
  #|   }
  #|   const props = { value, items, disabled, readOnly, required };
  #|   if (name !== undefined) props.name = name;
  #|   const opts = {
  #|     props,
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({ Picked: (ev) => onPick(String(ev && ev.value !== undefined ? ev.value : "")) }),
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Whether the Tooltip is currently visible (`false` when disabled).
///
/// - **Extension**: Resolved state accessor on `TooltipParts`.
pub fn TooltipParts::open(self : TooltipParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Return the resolved Tooltip placement side (`"top"`, `"bottom"`, `"left"`, `"right"`, etc.).
///
/// - **Extension**: Resolved placement accessor on `TooltipParts`.
pub fn TooltipParts::side(self : TooltipParts) -> String {
  ffi_part_str(@ffi.js(self), "side")
}

///|
/// Return the resolved Tooltip alignment (`"start"`, `"center"`, `"end"`).
///
/// - **Extension**: Resolved placement accessor on `TooltipParts`.
pub fn TooltipParts::align(self : TooltipParts) -> String {
  ffi_part_str(@ffi.js(self), "align")
}

///|
/// Enhance a `<button>` or `<a>` trigger builder with hover/focus listeners and optional `aria-describedby`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tooltip` trigger element.
pub fn[Msg, R] TooltipParts::trigger(
  self : TooltipParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(el)).cast()
}

///|
/// Enhance a `<div>` positioner builder (`popover="manual"`, anchor positioning styles).
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tooltip` positioner element.
pub fn[Msg, R] TooltipParts::positioner(
  self : TooltipParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "positioner", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` popup builder containing the tooltip content.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tooltip` popup element.
pub fn[Msg, R] TooltipParts::popup(
  self : TooltipParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "popup", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` arrow builder inside the tooltip popup.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Tooltip` arrow element.
pub fn[Msg, R] TooltipParts::arrow(
  self : TooltipParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "arrow", @ffi.js(div)).cast()
}

///|
/// Render a headless `@effect/ui-kit/Tooltip` inside an HTML `ViewCtx`.
///
/// - **Extension**: Headless `@effect/ui-kit/Tooltip` component wrapper.
pub fn[Props, Msg, R] tooltip(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  side~ : String = "top",
  align~ : String = "center",
  delay~ : Double = 600.0,
  disabled~ : Bool = false,
  describes_trigger~ : Bool = false,
  top_layer~ : Bool = true,
  key? : String,
  view~ : (TooltipParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_tooltip_opts(
    open,
    side,
    align,
    delay,
    disabled,
    describes_trigger,
    top_layer,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(next_open : Bool) -> @ffi.Js {
      @ffi.ffi_box_msg(@ffi.js(on_open_change(next_open)))
    },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_tooltip(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Tooltip")
extern "js" fn ffi_kit_tooltip(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Tooltip"

///|
extern "js" fn ffi_tooltip_opts(
  open : Bool,
  side : String,
  align : String,
  delay : Double,
  disabled : Bool,
  describes_trigger : Bool,
  top_layer : Bool,
  key : @ffi.Js,
  on_open_change : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, side, align, delay, disabled, describesTrigger, topLayer, key, onOpenChange, view) => {
  #|   const opts = {
  #|     props: { open, side, align, delay, disabled, describesTrigger, topLayer },
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({
  #|       RequestedOpen: () => onOpenChange(true),
  #|       RequestedClose: () => onOpenChange(false),
  #|     }),
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Whether the Popover is currently requested open.
///
/// - **Extension**: Resolved state accessor on `PopoverParts`.
pub fn PopoverParts::open(self : PopoverParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Whether the Popover portal is currently mounted in the DOM.
///
/// - **Extension**: Mounted state accessor on `PopoverParts`.
pub fn PopoverParts::mounted(self : PopoverParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "mounted")
}

///|
/// Return the resolved Popover placement side.
///
/// - **Extension**: Resolved placement accessor on `PopoverParts`.
pub fn PopoverParts::side(self : PopoverParts) -> String {
  ffi_part_str(@ffi.js(self), "side")
}

///|
/// Return the resolved Popover alignment (`"start"`, `"center"`, `"end"`).
///
/// - **Extension**: Resolved placement accessor on `PopoverParts`.
pub fn PopoverParts::align(self : PopoverParts) -> String {
  ffi_part_str(@ffi.js(self), "align")
}

///|
/// Enhance a `<button>` trigger builder with popover opener semantics and optional hover activation.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` trigger element.
pub fn[Msg, R] PopoverParts::trigger(
  self : PopoverParts,
  button : @Ui.ViewBuilder[Msg, R],
  open_on_hover~ : Bool = false,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_popover_part_trigger(@ffi.js(self), @ffi.js(button), open_on_hover).cast()
}

///|
extern "js" fn ffi_popover_part_trigger(
  p : @ffi.Js,
  el : @ffi.Js,
  open_on_hover : Bool,
) -> @ffi.Js =
  #| (p, element, openOnHover) => p.trigger({ element, openOnHover })

///|
/// Enhance a `<div>` portal builder; returns `None` while the popover is unmounted.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` portal `<div>`.
pub fn[Msg, R] PopoverParts::portal(
  self : PopoverParts,
  div_el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_call_part(@ffi.js(self), "portal", @ffi.js(div_el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Enhance a backdrop `<div>` builder; returns `None` when no backdrop is needed.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` backdrop element.
pub fn[Msg, R] PopoverParts::backdrop(
  self : PopoverParts,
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
/// Enhance a `<div>` positioner builder inside the popover portal.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` positioner element.
pub fn[Msg, R] PopoverParts::positioner(
  self : PopoverParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "positioner", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` popup builder containing the popover body.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` popup element.
pub fn[Msg, R] PopoverParts::popup(
  self : PopoverParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "popup", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` arrow builder inside the popover popup.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` arrow element.
pub fn[Msg, R] PopoverParts::arrow(
  self : PopoverParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "arrow", @ffi.js(div)).cast()
}

///|
/// Enhance a heading (`<h1>`..`<h6>`) builder wiring `aria-labelledby` onto the popover.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` title element.
pub fn[Msg, R] PopoverParts::title(
  self : PopoverParts,
  heading : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "title", @ffi.js(heading)).cast()
}

///|
/// Enhance a `<p>` builder wiring `aria-describedby` onto the popover.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` description element.
pub fn[Msg, R] PopoverParts::description(
  self : PopoverParts,
  p_el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "description", @ffi.js(p_el)).cast()
}

///|
/// Enhance a close `<button>` builder that triggers `on_open_change(false)` on press.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Popover` close button.
pub fn[Msg, R] PopoverParts::close(
  self : PopoverParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "close", @ffi.js(button)).cast()
}

///|
/// Render a headless `@effect/ui-kit/Popover` inside an HTML `ViewCtx`.
///
/// - **Extension**: Headless `@effect/ui-kit/Popover` component wrapper.
pub fn[Props, Msg, R] popover(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  side~ : String = "bottom",
  align~ : String = "center",
  modal~ : Bool = false,
  keep_mounted~ : Bool = false,
  top_layer~ : Bool = true,
  key? : String,
  view~ : (PopoverParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_popover_opts(
    open,
    side,
    align,
    modal,
    keep_mounted,
    top_layer,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(next_open : Bool) -> @ffi.Js {
      @ffi.ffi_box_msg(@ffi.js(on_open_change(next_open)))
    },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_popover(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Popover")
extern "js" fn ffi_kit_popover(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Popover"

///|
extern "js" fn ffi_popover_opts(
  open : Bool,
  side : String,
  align : String,
  modal : Bool,
  keep_mounted : Bool,
  top_layer : Bool,
  key : @ffi.Js,
  on_open_change : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, side, align, modal, keepMounted, topLayer, key, onOpenChange, view) => {
  #|   const opts = {
  #|     props: { open, side, align, modal, keepMounted, topLayer },
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({
  #|       RequestedOpen: () => onOpenChange(true),
  #|       RequestedClose: () => onOpenChange(false),
  #|     }),
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Whether the Select popup is requested open.
///
/// - **Extension**: Resolved state accessor on `SelectParts`.
pub fn SelectParts::open(self : SelectParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Whether the Select popup is mounted in the DOM.
///
/// - **Extension**: Mounted state accessor on `SelectParts`.
pub fn SelectParts::mounted(self : SelectParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "mounted")
}

///|
/// Return the currently selected option value, if any.
///
/// - **Extension**: Resolved selection accessor on `SelectParts`.
pub fn SelectParts::selected(self : SelectParts) -> String? {
  let raw = ffi_part_prop(@ffi.js(self), "selected")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Whether the Select is currently showing its placeholder rather than a selected option.
///
/// - **Extension**: Placeholder state accessor on `SelectParts`.
pub fn SelectParts::placeholder(self : SelectParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "placeholder")
}

///|
/// Whether the Select is disabled.
///
/// - **Extension**: Resolved state accessor on `SelectParts`.
pub fn SelectParts::disabled(self : SelectParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Enhance a `<div>` label builder naming the Select trigger.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` label element.
pub fn[Msg, R] SelectParts::label(
  self : SelectParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "label", @ffi.js(div)).cast()
}

///|
/// Enhance a `<button>` trigger builder opening the Select listbox.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` trigger button.
pub fn[Msg, R] SelectParts::trigger(
  self : SelectParts,
  button : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(button)).cast()
}

///|
/// Enhance a `<span>` builder displaying the selected option label or placeholder inside `trigger`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` value span.
pub fn[Msg, R] SelectParts::value(
  self : SelectParts,
  span : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "value", @ffi.js(span)).cast()
}

///|
/// Enhance a `<span>` icon builder inside `trigger`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` icon span.
pub fn[Msg, R] SelectParts::icon(
  self : SelectParts,
  span : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "icon", @ffi.js(span)).cast()
}

///|
/// Enhance a backdrop `<div>` builder beneath the Select positioner.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` backdrop element.
pub fn[Msg, R] SelectParts::backdrop(
  self : SelectParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "backdrop", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` positioner builder (`popover="manual"`) anchoring the Select popup.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` positioner element.
pub fn[Msg, R] SelectParts::positioner(
  self : SelectParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "positioner", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` popup builder inside `positioner`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` popup element.
pub fn[Msg, R] SelectParts::popup(
  self : SelectParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "popup", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` listbox container inside `popup`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` list element.
pub fn[Msg, R] SelectParts::list(
  self : SelectParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "list", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` option item builder for `value`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` item element.
pub fn[Msg, R] SelectParts::item(
  self : SelectParts,
  div : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_select_item(@ffi.js(self), @ffi.js(div), value).cast()
}

///|
/// Enhance a `<div>` label wrapper inside a Select `item`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` itemText element.
pub fn[Msg, R] SelectParts::item_text(
  self : SelectParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "itemText", @ffi.js(div)).cast()
}

///|
/// Enhance a `<span>` selection indicator inside a Select `item`; returns `None` when unselected unless `keep_mounted=true`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Select` itemIndicator span.
pub fn[Msg, R] SelectParts::item_indicator(
  self : SelectParts,
  span : @Ui.ViewBuilder[Msg, R],
  value : String,
  keep_mounted~ : Bool = false,
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_select_indicator(
    @ffi.js(self),
    @ffi.js(span),
    value,
    keep_mounted,
  )
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_select_item(
  p : @ffi.Js,
  el : @ffi.Js,
  value : String,
) -> @ffi.Js =
  #| (p, element, value) => p.item({ element, value })

///|
extern "js" fn ffi_select_indicator(
  p : @ffi.Js,
  el : @ffi.Js,
  value : String,
  keep_mounted : Bool,
) -> @ffi.Js =
  #| (p, element, value, keepMounted) => p.itemIndicator({ element, value, keepMounted })

///|
/// Render a headless `@effect/ui-kit/Select` inside an HTML `ViewCtx` (`items` entries are `(value, label, disabled)`).
///
/// - **Extension**: Headless `@effect/ui-kit/Select` component wrapper.
pub fn[Props, Msg, R] select(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  value~ : String?,
  items~ : ArrayView[(String, String, Bool)],
  on_open_change~ : (Bool) -> Msg,
  on_pick~ : (String?) -> Msg,
  placeholder? : String,
  disabled~ : Bool = false,
  required~ : Bool = false,
  name? : String,
  top_layer~ : Bool = true,
  key? : String,
  view~ : (SelectParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(items.length(), fn(i) { items[i].0 })
  let labels = FixedArray::makei(items.length(), fn(i) { items[i].1 })
  let disableds = FixedArray::makei(items.length(), fn(i) { items[i].2 })
  let opts = ffi_select_opts(
    open,
    match value {
      Some(v) => @ffi.js(v)
      None => @ffi.ffi_null()
    },
    vals,
    labels,
    disableds,
    match placeholder {
      Some(ph) => @ffi.js(ph)
      None => @ffi.ffi_undefined()
    },
    disabled,
    required,
    match name {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
    top_layer,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(next_open : Bool) -> @ffi.Js {
      @ffi.ffi_box_msg(@ffi.js(on_open_change(next_open)))
    },
    fn(raw_val : @ffi.Js) -> @ffi.Js {
      let picked : String? = if @ffi.ffi_is_nullish(raw_val) {
        None
      } else {
        Some(raw_val.cast())
      }
      @ffi.ffi_box_msg(@ffi.js(on_pick(picked)))
    },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_select(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Select")
extern "js" fn ffi_kit_select(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Select"

///|
extern "js" fn ffi_select_opts(
  open : Bool,
  value : @ffi.Js,
  item_vals : FixedArray[String],
  item_labels : FixedArray[String],
  item_disableds : FixedArray[Bool],
  placeholder : @ffi.Js,
  disabled : Bool,
  required : Bool,
  name : @ffi.Js,
  top_layer : Bool,
  key : @ffi.Js,
  on_open_change : (Bool) -> @ffi.Js,
  on_pick : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, value, itemVals, itemLabels, itemDisableds, placeholder, disabled, required, name, topLayer, key, onOpenChange, onPick, view) => {
  #|   const items = [];
  #|   for (let i = 0; i < itemVals.length; i++) {
  #|     items.push({ value: itemVals[i], label: itemLabels[i], disabled: itemDisableds[i] });
  #|   }
  #|   const props = { open, value, items, disabled, required, topLayer };
  #|   if (placeholder !== undefined) props.placeholder = placeholder;
  #|   if (name !== undefined) props.name = name;
  #|   const opts = {
  #|     props,
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })({
  #|       RequestedOpen: () => onOpenChange(true),
  #|       RequestedClose: () => onOpenChange(false),
  #|       Picked: (ev) => onPick(ev && ev.value !== undefined ? ev.value : null),
  #|     }),
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Return the resolved Progress status (`"indeterminate"`, `"progressing"`, or `"complete"`).
///
/// - **Extension**: Resolved state accessor on `ProgressParts`.
pub fn ProgressParts::status(self : ProgressParts) -> String {
  ffi_part_str(@ffi.js(self), "status")
}

///|
/// Return the resolved percentage in `[0, 100]`, or `None` when indeterminate.
///
/// - **Extension**: Resolved percentage accessor on `ProgressParts`.
pub fn ProgressParts::percentage(self : ProgressParts) -> Double? {
  let raw = ffi_part_prop(@ffi.js(self), "percentage")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(ffi_part_num(raw))
  }
}

///|
/// Return the formatted progress value text, if present.
///
/// - **Extension**: Resolved accessible text accessor on `ProgressParts`.
pub fn ProgressParts::value_text(self : ProgressParts) -> String? {
  let raw = ffi_part_prop(@ffi.js(self), "valueText")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Enhance a `<div>` builder with `role="progressbar"` and ARIA range attributes.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Progress` root element.
pub fn[Msg, R] ProgressParts::root(
  self : ProgressParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(div)).cast()
}

///|
/// Enhance a `<span>` label builder naming the Progress bar.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Progress` label span.
pub fn[Msg, R] ProgressParts::label(
  self : ProgressParts,
  span : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "label", @ffi.js(span)).cast()
}

///|
/// Enhance a `<span>` builder displaying formatted progress value text.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Progress` value span.
pub fn[Msg, R] ProgressParts::value(
  self : ProgressParts,
  span : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "value", @ffi.js(span)).cast()
}

///|
/// Enhance a `<div>` track builder containing the indicator bar.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Progress` track element.
pub fn[Msg, R] ProgressParts::track(
  self : ProgressParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "track", @ffi.js(div)).cast()
}

///|
/// Enhance a `<div>` indicator bar builder styled with progress width percentage.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Progress` indicator element.
pub fn[Msg, R] ProgressParts::indicator(
  self : ProgressParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "indicator", @ffi.js(div)).cast()
}

///|
/// Render a headless `@effect/ui-kit/Progress` inside an HTML `ViewCtx`.
/// Pass `value=None` for indeterminate progress.
///
/// - **Extension**: Headless `@effect/ui-kit/Progress` component wrapper.
pub fn[Props, Msg, R] progress(
  h : @Ui.ViewCtx[Props],
  value~ : Double?,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  value_text? : String,
  key? : String,
  view~ : (ProgressParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_progress_opts(
    match value {
      Some(v) => @ffi.js(v)
      None => @ffi.ffi_null()
    },
    min,
    max,
    match value_text {
      Some(vt) => @ffi.js(vt)
      None => @ffi.ffi_undefined()
    },
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_progress(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Progress")
extern "js" fn ffi_kit_progress(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Progress"

///|
extern "js" fn ffi_progress_opts(
  value : @ffi.Js,
  min : Double,
  max : Double,
  value_text : @ffi.Js,
  key : @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, min, max, valueText, key, view) => {
  #|   const props = { value, min, max };
  #|   if (valueText !== undefined) props.valueText = valueText;
  #|   const opts = { props, view };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Return the sorted Slider thumb values.
///
/// - **Extension**: Resolved state accessor on `SliderParts`.
pub fn SliderParts::values(self : SliderParts) -> Array[Double] {
  ffi_js_num_array_to_mbt(ffi_part_prop(@ffi.js(self), "values"))
}

///|
/// Whether a Slider thumb is currently being dragged.
///
/// - **Extension**: Drag state accessor on `SliderParts`.
pub fn SliderParts::dragging(self : SliderParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "dragging")
}

///|
/// Whether the Slider is disabled.
///
/// - **Extension**: Resolved state accessor on `SliderParts`.
pub fn SliderParts::disabled(self : SliderParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "disabled")
}

///|
/// Return the Slider orientation (`"horizontal"` or `"vertical"`).
///
/// - **Extension**: Resolved orientation accessor on `SliderParts`.
pub fn SliderParts::orientation(self : SliderParts) -> String {
  ffi_part_str(@ffi.js(self), "orientation")
}

///|
/// Return the index of the focused Slider thumb, or `-1` when no thumb is focused.
///
/// - **Extension**: Active thumb index accessor on `SliderParts`.
pub fn SliderParts::active_thumb_index(self : SliderParts) -> Int32 {
  @ffi.ffi_to_int32(ffi_part_prop(@ffi.js(self), "activeThumbIndex"))
}

///|
/// Enhance a Slider root container builder (`role="group"`).
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Slider` root element.
pub fn[Msg, R] SliderParts::root(
  self : SliderParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Enhance an `<output>` builder displaying the Slider value.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Slider` value `<output>`.
pub fn[Msg, R] SliderParts::value(
  self : SliderParts,
  output_el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "value", @ffi.js(output_el)).cast()
}

///|
/// Enhance a `<div>` pointer-drag control container.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Slider` control element.
pub fn[Msg, R] SliderParts::control(
  self : SliderParts,
  div : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "control", @ffi.js(div)).cast()
}

///|
/// Enhance a track builder inside `control`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Slider` track element.
pub fn[Msg, R] SliderParts::track(
  self : SliderParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "track", @ffi.js(el)).cast()
}

///|
/// Enhance a filled indicator bar builder inside `track`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Slider` indicator element.
pub fn[Msg, R] SliderParts::indicator(
  self : SliderParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "indicator", @ffi.js(el)).cast()
}

///|
/// Enhance a visual thumb builder paired with an `<input type="range">` element for `index`.
///
/// - **Extension**: Part decorator for `@effect/ui-kit/Slider` thumb element.
pub fn[Msg, R] SliderParts::thumb(
  self : SliderParts,
  el : @Ui.ViewBuilder[Msg, R],
  input : @Ui.ViewBuilder[Msg, R],
  index~ : Int32 = 0,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_slider_thumb(@ffi.js(self), @ffi.js(el), @ffi.js(input), index).cast()
}

///|
extern "js" fn ffi_slider_thumb(
  p : @ffi.Js,
  el : @ffi.Js,
  input : @ffi.Js,
  index : Int32,
) -> @ffi.Js =
  #| (p, element, input, index) => p.thumb({ element, input, index })

///|
/// Render a single-thumb headless `@effect/ui-kit/Slider` inside an HTML `ViewCtx`.
///
/// - **Extension**: Headless `@effect/ui-kit/Slider` component wrapper.
pub fn[Props, Msg, R] slider(
  h : @Ui.ViewCtx[Props],
  value~ : Double,
  on_change~ : (Double) -> Msg,
  on_commit? : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  orientation~ : String = "horizontal",
  key? : String,
  view~ : (SliderParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let on_commit_fn : @ffi.Js = match on_commit {
    Some(cb) =>
      @ffi.js(fn(v : Double) -> @ffi.Js { @ffi.ffi_box_msg(@ffi.js(cb(v))) })
    None => @ffi.ffi_undefined()
  }
  let opts = ffi_slider_opts(
    value,
    min,
    max,
    step,
    disabled,
    orientation,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
    fn(v : Double) -> @ffi.Js { @ffi.ffi_box_msg(@ffi.js(on_change(v))) },
    on_commit_fn,
    fn(p : @ffi.Js) -> @ffi.Js { @ffi.js(view(p.cast())) },
  )
  ffi_kit_slider(@ffi.js(h), opts).cast()
}

///|
#module("effect/ui/kit/Slider")
extern "js" fn ffi_kit_slider(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Slider"

///|
extern "js" fn ffi_slider_opts(
  value : Double,
  min : Double,
  max : Double,
  step : Double,
  disabled : Bool,
  orientation : String,
  key : @ffi.Js,
  on_change : (Double) -> @ffi.Js,
  on_commit : @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, min, max, step, disabled, orientation, key, onChange, onCommit, view) => {
  #|   const onEmit = { Moved: (ev) => onChange(Number(ev && ev.value !== undefined ? ev.value : 0)) };
  #|   if (onCommit !== undefined) {
  #|     onEmit.Committed = (ev) => onCommit(Number(ev && ev.value !== undefined ? ev.value : 0));
  #|   }
  #|   const opts = {
  #|     props: { value, min, max, step, disabled, orientation },
  #|     onEmit: ((r) => (e) => { const f = e && typeof e === "object" ? r[e._tag] : undefined; return f === undefined ? undefined : f(e); })(onEmit),
  #|     view,
  #|   };
  #|   if (key !== undefined) opts.key = key;
  #|   return opts;
  #| }

///|
/// Wall-clock time of day (`@effect/ui-kit/TimeField.TimeOfDay`).
#derive(Eq, Debug)
pub(all) struct TimeOfDay {
  hour : Int32
  minute : Int32
  second : Int32
}

///|
/// Construct a clamped `TimeOfDay` (`hour` in `0..23`, `minute`/`second` in `0..59`).
///
/// - **Extension**: Value constructor matching `@effect/ui-kit/TimeField.TimeOfDay`.
pub fn TimeOfDay::make(
  hour : Int32,
  minute : Int32,
  second~ : Int32 = 0,
) -> TimeOfDay {
  let h = if hour < 0 { 0 } else if hour > 23 { 23 } else { hour }
  let m = if minute < 0 { 0 } else if minute > 59 { 59 } else { minute }
  let s = if second < 0 { 0 } else if second > 59 { 59 } else { second }
  { hour: h, minute: m, second: s, }
}

///|
fn pad2(n : Int32) -> String {
  if n < 10 {
    "0" + n.to_string()
  } else {
    n.to_string()
  }
}

///|
/// Format a `TimeOfDay` as `"HH:MM"` or `"HH:MM:SS"` (24h) or `"HH:MM AM/PM"` (12h).
///
/// - **Extension**: Pure formatter matching `@effect/ui-kit/TimeField.formatTimeOfDay`.
pub fn format_time_of_day(
  time : TimeOfDay,
  hour12~ : Bool = false,
  show_seconds~ : Bool = false,
) -> String {
  let sec_part = if show_seconds { ":" + pad2(time.second) } else { "" }
  if hour12 {
    let suffix = if time.hour >= 12 { " PM" } else { " AM" }
    let h12 = match time.hour % 12 {
      0 => 12
      v => v
    }
    pad2(h12) + ":" + pad2(time.minute) + sec_part + suffix
  } else {
    pad2(time.hour) + ":" + pad2(time.minute) + sec_part
  }
}

///|
/// Cardinal swipe gesture direction (`@effect/ui-kit/Swipe.Direction`).
#derive(Eq, Debug)
pub(all) enum SwipeDirection {
  Left
  Right
  Up
  Down
}

///|
/// Detect whether a pointer drag `(dx, dy)` exceeds `threshold` along a cardinal `SwipeDirection`.
///
/// - **Extension**: Pure swipe direction helper complementing `@effect/ui-kit/Swipe`.
pub fn detect_swipe(
  dx : Double,
  dy : Double,
  threshold~ : Double = 40.0,
) -> SwipeDirection? {
  let ax = if dx < 0.0 { -dx } else { dx }
  let ay = if dy < 0.0 { -dy } else { dy }
  if ax >= ay && ax >= threshold {
    Some(if dx > 0.0 { Right } else { Left })
  } else if ay > ax && ay >= threshold {
    Some(if dy > 0.0 { Down } else { Up })
  } else {
    None
  }
}

///|
/// File metadata checked by `validate_file_drop` (`@effect/ui-kit/FileDrop` `maxSize`).
#derive(Eq, Debug)
pub(all) struct FileDropEntry {
  name : String
  size_bytes : Int64
  mime : String
}

///|
/// Partition dropped files into `(accepted, rejected)` enforcing optional `max_size_bytes`.
///
/// - **Extension**: Pure file-size validator matching `@effect/ui-kit/FileDrop` `maxSize`.
pub fn validate_file_drop(
  files : ArrayView[FileDropEntry],
  max_size_bytes? : Int64,
) -> (Array[FileDropEntry], Array[FileDropEntry]) {
  let accepted : Array[FileDropEntry] = []
  let rejected : Array[FileDropEntry] = []
  for f in files {
    let ok = match max_size_bytes {
      Some(limit) => f.size_bytes <= limit
      None => true
    }
    if ok {
      accepted.push(f)
    } else {
      rejected.push(f)
    }
  }
  (accepted, rejected)
}

///|
/// Return the first invalid field name in `field_order` from a `FormReport` (`FormFocusInvalid`).
///
/// - **Extension**: Pure helper matching `@effect/ui-kit/Form.FormFocusInvalid`.
pub fn first_invalid_field(
  report : @Ui.FormReport,
  field_order : ArrayView[String],
) -> String? {
  for name in field_order {
    match report.field_view(name) {
      @Ui.Invalid(_, _) => return Some(name)
      _ => ()
    }
  }
  None
}

///|
/// A toast notification entry managed by `ToasterState` (`@effect/ui-kit/Toaster`).
#derive(Eq, Debug)
pub(all) struct ToastItem {
  id : String
  title : String
  description : String
  urgent : Bool
}

///|
/// Immutable headless toast notification queue (`ToasterState`).
#derive(Eq, Debug)
pub struct ToasterState {
  priv next_seq : Int32
  priv entries : Array[ToastItem]
}

///|
/// Create an empty `ToasterState`.
///
/// - **Extension**: Pure toast queue constructor matching `opraying/ui/UiKit`.
pub fn ToasterState::empty() -> ToasterState {
  { next_seq: 1, entries: [], }
}

///|
/// Push a new toast into `ToasterState`, returning `(next_state, toast_id)`.
///
/// - **Extension**: Immutable toast enqueue helper.
pub fn ToasterState::push(
  self : ToasterState,
  title : String,
  description~ : String = "",
  urgent~ : Bool = false,
) -> (ToasterState, String) {
  let id = "toast-" + self.next_seq.to_string()
  let next_entries = self.entries.copy()
  next_entries.push({ id, title, description, urgent, })
  ({ next_seq: self.next_seq + 1, entries: next_entries, }, id)
}

///|
/// Dismiss a toast by `id`.
///
/// - **Extension**: Immutable toast dismissal helper.
pub fn ToasterState::dismiss(self : ToasterState, id : String) -> ToasterState {
  let next_entries = self.entries.filter(fn(t) { t.id != id })
  { next_seq: self.next_seq, entries: next_entries, }
}

///|
/// Clear all active toasts.
///
/// - **Extension**: Immutable toast clear helper.
pub fn ToasterState::clear(self : ToasterState) -> ToasterState {
  { next_seq: self.next_seq, entries: [], }
}

///|
/// Return a snapshot of active `ToastItem`s in insertion order.
///
/// - **Extension**: Toast queue snapshot accessor.
pub fn ToasterState::items(self : ToasterState) -> Array[ToastItem] {
  self.entries.copy()
}

///|
/// Decorate a toast item container with ARIA `role` (`"alert"` when urgent, `"status"` otherwise) and `aria-live`.
///
/// - **Extension**: ARIA live-region decorator matching `opraying/ui/UiKit.toast_item`.
pub fn[Msg, R] toast_item(
  el : @Ui.ViewBuilder[Msg, R],
  item : ToastItem,
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("role", if item.urgent { "alert" } else { "status" })
  .attr("aria-live", if item.urgent { "assertive" } else { "polite" })
  .attr("data-toast-id", item.id)
}
