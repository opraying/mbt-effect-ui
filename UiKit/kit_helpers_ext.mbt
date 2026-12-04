/// - **Overlay**: builder-values — Ergonomic typed builders and headless Parts wrappers for all remaining high-use @effect/ui/kit modules.

// ============================================================================
// Shared private helpers
// ============================================================================

///|
extern "js" fn ffi_ov_call_part_el_obj(
  parts : @ffi.Js,
  method_name : String,
  el : @ffi.Js,
) -> @ffi.Js =
  #| (p, m, element) => p[m]({ element })

///|
#module("effect/DateTime")
extern "js" fn ffi_ov_dt_make(iso : String) -> @ffi.Js = "makeUnsafe"

///|
#module("effect/DateTime")
extern "js" fn ffi_ov_dt_format_iso_date(dt : @ffi.Js) -> String = "formatIsoDate"

///|
#module("effect/Redacted")
extern "js" fn ffi_ov_redacted_make(v : String) -> @ffi.Js = "make"

///|
#module("effect/Redacted")
extern "js" fn ffi_ov_redacted_value(r : @ffi.Js) -> String = "value"

///|
fn parse_iso_date_js(iso : String) -> @ffi.Js {
  let normalized = if iso.length() == 7 { iso + "-01" } else { iso }
  ffi_ov_dt_make(normalized)
}

///|
fn parse_opt_iso_date_js(iso : String?) -> @ffi.Js {
  match iso {
    Some(s) => parse_iso_date_js(s)
    None => @ffi.ffi_undefined()
  }
}

///|
fn format_dt_str(dt : @ffi.Js) -> String {
  if @ffi.ffi_is_nullish(dt) {
    ""
  } else {
    ffi_ov_dt_format_iso_date(dt)
  }
}

///|
extern "js" fn ffi_ov_call_part_opt(
  parts : @ffi.Js,
  method_name : String,
  el : @ffi.Js,
) -> @ffi.Js =
  #| (p, m, el) => (p && typeof p[m] === "function" ? p[m](el) : undefined)

///|
extern "js" fn ffi_ov_call_part_with_arg(
  parts : @ffi.Js,
  method_name : String,
  el : @ffi.Js,
  key : String,
  val : @ffi.Js,
) -> @ffi.Js =
  #| (p, m, element, key, val) => p[m]({ element, [key]: val })

///|
extern "js" fn ffi_ov_part_int_raw(p : @ffi.Js, k : String) -> @ffi.Js =
  #| (p, k) => (p && p[k] != null ? p[k] : 0)

///|
fn ffi_ov_part_int(p : @ffi.Js, k : String) -> Int32 {
  @ffi.ffi_to_int32(ffi_ov_part_int_raw(p, k))
}

///|
fn opt_str_js(v : String?) -> @ffi.Js {
  match v {
    Some(s) => @ffi.js(s)
    None => @ffi.ffi_undefined()
  }
}

///|
fn opt_num_js(v : Double?) -> @ffi.Js {
  match v {
    Some(n) => @ffi.js(n)
    None => @ffi.ffi_undefined()
  }
}

///|
fn opt_int_js(v : Int32?) -> @ffi.Js {
  match v {
    Some(n) => @ffi.js(n)
    None => @ffi.ffi_undefined()
  }
}

// ============================================================================
// 1. AlertDialog (`effect/ui/kit/AlertDialog`)
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `alert_dialog`.
#external
pub type AlertDialogParts

///|
#module("effect/ui/kit/AlertDialog")
extern "js" fn ffi_ov_kit_alert_dialog(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "AlertDialog"

///|
extern "js" fn ffi_ov_alert_dialog_opts(
  open : Bool,
  keep_mounted : Bool,
  on_open_change : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, keepMounted, onOpenChange, view) => ({
  #|   props: { open, keepMounted },
  #|   onEmit: (ev) => {
  #|     if (ev && ev._tag === "RequestedOpen") return onOpenChange(true);
  #|     if (ev && ev._tag === "RequestedClose") return onOpenChange(false);
  #|     return undefined;
  #|   },
  #|   view,
  #| })

///|
/// Whether the alert dialog is currently open.
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn AlertDialogParts::open(self : AlertDialogParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Decorate the button that opens the alert dialog.
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn[Msg, R] AlertDialogParts::trigger(
  self : AlertDialogParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(el)).cast()
}

///|
/// Decorate the portal container; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn[Msg, R] AlertDialogParts::portal(
  self : AlertDialogParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "portal", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate the backdrop element; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn[Msg, R] AlertDialogParts::backdrop(
  self : AlertDialogParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "backdrop", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate the alert dialog popup (`role="alertdialog"`).
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn[Msg, R] AlertDialogParts::popup(
  self : AlertDialogParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "popup", @ffi.js(el)).cast()
}

///|
/// Decorate the alert dialog title heading.
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn[Msg, R] AlertDialogParts::title(
  self : AlertDialogParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "title", @ffi.js(el)).cast()
}

///|
/// Decorate the alert dialog description element.
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn[Msg, R] AlertDialogParts::description(
  self : AlertDialogParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "description", @ffi.js(el)).cast()
}

///|
/// Decorate a cancel/close button inside the alert dialog.
///
/// - **Upstream**: `effect/ui/kit/AlertDialog`
pub fn[Msg, R] AlertDialogParts::close(
  self : AlertDialogParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "close", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/AlertDialog` (`role="alertdialog"`, modal, pointer dismissal disabled).
///
/// - **Upstream**: `effect/ui/kit/AlertDialog.AlertDialog`
pub fn[Props, Msg, R] alert_dialog(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  keep_mounted~ : Bool = false,
  view~ : (AlertDialogParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_alert_dialog_opts(
    open,
    keep_mounted,
    fn(o) { @ffi.ffi_box_msg(@ffi.js(on_open_change(o))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_alert_dialog(@ffi.js(h), opts).cast()
}

// ============================================================================
// 2. Menu & ContextMenu & Menubar
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `menu`.
#external
pub type MenuParts

///|
/// Parts handle passed to the `view` closure of `context_menu`.
#external
pub type ContextMenuParts

///|
/// Parts handle passed to the `view` closure of `menubar`.
#external
pub type MenubarParts

///|
#module("effect/ui/kit/Menu")
extern "js" fn ffi_ov_kit_menu(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Menu"

///|
#module("effect/ui/kit/ContextMenu")
extern "js" fn ffi_ov_kit_context_menu(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "ContextMenu"

///|
#module("effect/ui/kit/Menubar")
extern "js" fn ffi_ov_kit_menubar(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Menubar"

///|
extern "js" fn ffi_ov_menu_opts(
  open : Bool,
  values : FixedArray[String],
  labels : FixedArray[String],
  disableds : FixedArray[Bool],
  key : @ffi.Js,
  on_open_change : (Bool) -> @ffi.Js,
  on_pick : (String) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, values, labels, disableds, key, onOpenChange, onPick, view) => {
  #|   const items = values.map((value, i) => ({ value, label: labels[i], disabled: disableds[i] }));
  #|   const o = {
  #|     props: { open, items },
  #|     onEmit: (ev) => {
  #|       if (!ev) return undefined;
  #|       if (ev._tag === "RequestedOpen") return onOpenChange(true);
  #|       if (ev._tag === "RequestedClose") return onOpenChange(false);
  #|       if (ev._tag === "Picked") return onPick(String(ev.value ?? ""));
  #|       return undefined;
  #|     },
  #|     view,
  #|   };
  #|   if (key !== undefined) o.key = key;
  #|   return o;
  #| }

///|
extern "js" fn ffi_ov_menubar_opts(
  orientation : String,
  modal : Bool,
  disabled : Bool,
  loop_focus : Bool,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (orientation, modal, disabled, loopFocus, view) => ({
  #|   props: { orientation, modal, disabled, loopFocus },
  #|   view,
  #| })

///|
/// Whether the menu popup is currently open.
///
/// - **Upstream**: `effect/ui/kit/Menu`
pub fn MenuParts::open(self : MenuParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Currently highlighted menu item value, if any.
///
/// - **Upstream**: `effect/ui/kit/Menu`
pub fn MenuParts::highlighted(self : MenuParts) -> String? {
  let raw = ffi_part_prop(@ffi.js(self), "highlighted")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate the menu trigger button.
///
/// - **Upstream**: `effect/ui/kit/Menu`
pub fn[Msg, R] MenuParts::trigger(
  self : MenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_el_obj(@ffi.js(self), "trigger", @ffi.js(el)).cast()
}

///|
/// Decorate the menu popup container; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/Menu`
pub fn[Msg, R] MenuParts::popup(
  self : MenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "popup", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate the menu positioner element; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/Menu`
pub fn[Msg, R] MenuParts::positioner(
  self : MenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "positioner", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate the menu list element (`role="menu"`).
///
/// - **Upstream**: `effect/ui/kit/Menu`
pub fn[Msg, R] MenuParts::list(
  self : MenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "list", @ffi.js(el)).cast()
}

///|
/// Decorate a menu item element for `value`.
///
/// - **Upstream**: `effect/ui/kit/Menu`
pub fn[Msg, R] MenuParts::item(
  self : MenuParts,
  el : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "item",
    @ffi.js(el),
    "value",
    @ffi.js(value),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/Menu` (`items` entries are `(value, label, disabled)`).
///
/// - **Upstream**: `effect/ui/kit/Menu.Menu`
pub fn[Props, Msg, R] menu(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  items~ : ArrayView[(String, String, Bool)],
  on_open_change~ : (Bool) -> Msg,
  on_pick~ : (String) -> Msg,
  key? : String,
  view~ : (MenuParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(items.length(), fn(i) { items[i].0 })
  let labs = FixedArray::makei(items.length(), fn(i) { items[i].1 })
  let dis = FixedArray::makei(items.length(), fn(i) { items[i].2 })
  let opts = ffi_ov_menu_opts(
    open,
    vals,
    labs,
    dis,
    opt_str_js(key),
    fn(o) { @ffi.ffi_box_msg(@ffi.js(on_open_change(o))) },
    fn(v) { @ffi.ffi_box_msg(@ffi.js(on_pick(v))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_menu(@ffi.js(h), opts).cast()
}

///|
/// Whether the context menu is currently open.
///
/// - **Upstream**: `effect/ui/kit/ContextMenu`
pub fn ContextMenuParts::open(self : ContextMenuParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Decorate the right-click context trigger area.
///
/// - **Upstream**: `effect/ui/kit/ContextMenu`
pub fn[Msg, R] ContextMenuParts::trigger(
  self : ContextMenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(el)).cast()
}

///|
/// Decorate the context menu popup; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/ContextMenu`
pub fn[Msg, R] ContextMenuParts::popup(
  self : ContextMenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "popup", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate a context menu item for `value`.
///
/// - **Upstream**: `effect/ui/kit/ContextMenu`
pub fn[Msg, R] ContextMenuParts::item(
  self : ContextMenuParts,
  el : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "item",
    @ffi.js(el),
    "value",
    @ffi.js(value),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/ContextMenu` (`items` entries are `(value, label, disabled)`).
///
/// - **Upstream**: `effect/ui/kit/ContextMenu.ContextMenu`
pub fn[Props, Msg, R] context_menu(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  items~ : ArrayView[(String, String, Bool)],
  on_open_change~ : (Bool) -> Msg,
  on_pick~ : (String) -> Msg,
  key? : String,
  view~ : (ContextMenuParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(items.length(), fn(i) { items[i].0 })
  let labs = FixedArray::makei(items.length(), fn(i) { items[i].1 })
  let dis = FixedArray::makei(items.length(), fn(i) { items[i].2 })
  let opts = ffi_ov_menu_opts(
    open,
    vals,
    labs,
    dis,
    opt_str_js(key),
    fn(o) { @ffi.ffi_box_msg(@ffi.js(on_open_change(o))) },
    fn(v) { @ffi.ffi_box_msg(@ffi.js(on_pick(v))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_context_menu(@ffi.js(h), opts).cast()
}

///|
/// Decorate the menubar root container (`role="menubar"`).
///
/// - **Upstream**: `effect/ui/kit/Menubar`
pub fn[Msg, R] MenubarParts::root(
  self : MenubarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Menubar`.
///
/// - **Upstream**: `effect/ui/kit/Menubar.Menubar`
pub fn[Props, Msg, R] menubar(
  h : @Ui.ViewCtx[Props],
  orientation~ : String = "horizontal",
  modal~ : Bool = true,
  disabled~ : Bool = false,
  loop_focus~ : Bool = true,
  view~ : (MenubarParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_menubar_opts(orientation, modal, disabled, loop_focus, fn(
    p,
  ) {
    @ffi.js(view(p.cast()))
  })
  ffi_ov_kit_menubar(@ffi.js(h), opts).cast()
}

// ============================================================================
// 3. Combobox & Autocomplete
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `combobox`.
#external
pub type ComboboxParts

///|
/// Parts handle passed to the `view` closure of `autocomplete`.
#external
pub type AutocompleteParts

///|
#module("effect/ui/kit/Combobox")
extern "js" fn ffi_ov_kit_combobox(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Combobox"

///|
#module("effect/ui/kit/Autocomplete")
extern "js" fn ffi_ov_kit_autocomplete(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Autocomplete"

///|
extern "js" fn ffi_ov_combobox_opts(
  open : Bool,
  value : @ffi.Js,
  input_value : String,
  values : FixedArray[String],
  labels : FixedArray[String],
  on_open_change : (Bool) -> @ffi.Js,
  on_input_change : (String) -> @ffi.Js,
  on_pick : (String) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, value, inputValue, values, labels, onOpenChange, onInputChange, onPick, view) => {
  #|   const items = values.map((v, i) => ({ value: v, label: labels[i] }));
  #|   const props = { open, inputValue, items };
  #|   if (value !== undefined) props.value = value;
  #|   return {
  #|     props,
  #|     onEmit: (ev) => {
  #|       if (!ev) return undefined;
  #|       if (ev._tag === "RequestedOpen") return onOpenChange(true);
  #|       if (ev._tag === "RequestedClose") return onOpenChange(false);
  #|       if (ev._tag === "RequestedInputValue") return onInputChange(String(ev.inputValue ?? ""));
  #|       if (ev._tag === "Picked") return onPick(String(ev.value ?? ""));
  #|       return undefined;
  #|     },
  #|     view,
  #|   };
  #| }

///|
extern "js" fn ffi_ov_autocomplete_opts(
  open : Bool,
  value : String,
  labels : FixedArray[String],
  on_open_change : (Bool) -> @ffi.Js,
  on_value_change : (String) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, value, labels, onOpenChange, onValueChange, view) => {
  #|   const items = labels.map((label) => ({ value: label, label }));
  #|   return {
  #|     props: { open, value, items },
  #|     onEmit: (ev) => {
  #|       if (!ev) return undefined;
  #|       if (ev._tag === "RequestedOpen") return onOpenChange(true);
  #|       if (ev._tag === "RequestedClose") return onOpenChange(false);
  #|       if (ev._tag === "Updated") return onValueChange(String(ev.value ?? ""));
  #|       return undefined;
  #|     },
  #|     view,
  #|   };
  #| }

///|
/// Whether the combobox popup is open.
///
/// - **Upstream**: `effect/ui/kit/Combobox`
pub fn ComboboxParts::open(self : ComboboxParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Decorate the combobox text input element.
///
/// - **Upstream**: `effect/ui/kit/Combobox`
pub fn[Msg, R] ComboboxParts::input(
  self : ComboboxParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "input", @ffi.js(el)).cast()
}

///|
/// Decorate the combobox popup; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/Combobox`
pub fn[Msg, R] ComboboxParts::popup(
  self : ComboboxParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "popup", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate the combobox listbox element.
///
/// - **Upstream**: `effect/ui/kit/Combobox`
pub fn[Msg, R] ComboboxParts::list(
  self : ComboboxParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "list", @ffi.js(el)).cast()
}

///|
/// Decorate a combobox option item for `value`.
///
/// - **Upstream**: `effect/ui/kit/Combobox`
pub fn[Msg, R] ComboboxParts::item(
  self : ComboboxParts,
  el : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "item",
    @ffi.js(el),
    "value",
    @ffi.js(value),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/Combobox` (`items` entries are `(value, label)`).
///
/// - **Upstream**: `effect/ui/kit/Combobox.Combobox`
pub fn[Props, Msg, R] combobox(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  value~ : String?,
  input_value~ : String,
  items~ : ArrayView[(String, String)],
  on_open_change~ : (Bool) -> Msg,
  on_input_change~ : (String) -> Msg,
  on_pick~ : (String) -> Msg,
  view~ : (ComboboxParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(items.length(), fn(i) { items[i].0 })
  let labs = FixedArray::makei(items.length(), fn(i) { items[i].1 })
  let opts = ffi_ov_combobox_opts(
    open,
    opt_str_js(value),
    input_value,
    vals,
    labs,
    fn(o) { @ffi.ffi_box_msg(@ffi.js(on_open_change(o))) },
    fn(v) { @ffi.ffi_box_msg(@ffi.js(on_input_change(v))) },
    fn(v) { @ffi.ffi_box_msg(@ffi.js(on_pick(v))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_combobox(@ffi.js(h), opts).cast()
}

///|
/// Whether the autocomplete popup is open.
///
/// - **Upstream**: `effect/ui/kit/Autocomplete`
pub fn AutocompleteParts::open(self : AutocompleteParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Decorate the autocomplete input element.
///
/// - **Upstream**: `effect/ui/kit/Autocomplete`
pub fn[Msg, R] AutocompleteParts::input(
  self : AutocompleteParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "input", @ffi.js(el)).cast()
}

///|
/// Decorate the autocomplete popup; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/Autocomplete`
pub fn[Msg, R] AutocompleteParts::popup(
  self : AutocompleteParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "popup", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate an autocomplete suggestion item for `value`.
///
/// - **Upstream**: `effect/ui/kit/Autocomplete`
pub fn[Msg, R] AutocompleteParts::item(
  self : AutocompleteParts,
  el : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "item",
    @ffi.js(el),
    "value",
    @ffi.js(value),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/Autocomplete` suggestion input.
///
/// - **Upstream**: `effect/ui/kit/Autocomplete.Autocomplete`
pub fn[Props, Msg, R] autocomplete(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  value~ : String,
  items~ : ArrayView[String],
  on_open_change~ : (Bool) -> Msg,
  on_value_change~ : (String) -> Msg,
  view~ : (AutocompleteParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let arr = FixedArray::makei(items.length(), fn(i) { items[i] })
  let opts = ffi_ov_autocomplete_opts(
    open,
    value,
    arr,
    fn(o) { @ffi.ffi_box_msg(@ffi.js(on_open_change(o))) },
    fn(v) { @ffi.ffi_box_msg(@ffi.js(on_value_change(v))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_autocomplete(@ffi.js(h), opts).cast()
}

// ============================================================================
// 4. Calendar, RangeCalendar, DateField, DatePicker, TimeField
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `calendar`.
#external
pub type CalendarParts

///|
/// Parts handle passed to the `view` closure of `range_calendar`.
#external
pub type RangeCalendarParts

///|
/// Parts handle passed to the `view` closure of `date_field`.
#external
pub type DateFieldParts

///|
/// Parts handle passed to the `view` closure of `date_picker`.
#external
pub type DatePickerParts

///|
/// Parts handle passed to the `view` closure of `time_field`.
#external
pub type TimeFieldParts

///|
#module("effect/ui/kit/Calendar")
extern "js" fn ffi_ov_kit_calendar(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Calendar"

///|
#module("effect/ui/kit/RangeCalendar")
extern "js" fn ffi_ov_kit_range_calendar(
  h : @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "RangeCalendar"

///|
#module("effect/ui/kit/DateField")
extern "js" fn ffi_ov_kit_date_field(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "DateField"

///|
#module("effect/ui/kit/DatePicker")
extern "js" fn ffi_ov_kit_date_picker(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "DatePicker"

///|
#module("effect/ui/kit/TimeField")
extern "js" fn ffi_ov_kit_time_field(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "TimeField"

///|
extern "js" fn ffi_ov_calendar_opts(
  month : @ffi.Js,
  value : @ffi.Js,
  today : @ffi.Js,
  on_pick : (@ffi.Js) -> @ffi.Js,
  on_month_change : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (month, value, today, onPick, onMonthChange, view) => {
  #|   const props = { month, today: today === undefined ? month : today };
  #|   if (value !== undefined) props.value = value;
  #|   return {
  #|     props,
  #|     onEmit: (ev) => {
  #|       if (!ev) return undefined;
  #|       if (ev._tag === "Picked") return onPick(ev.date);
  #|       if (ev._tag === "RequestedMonth") return onMonthChange(ev.month);
  #|       return undefined;
  #|     },
  #|     view,
  #|   };
  #| }

///|
extern "js" fn ffi_ov_range_calendar_opts(
  month : @ffi.Js,
  start : @ffi.Js,
  end : @ffi.Js,
  on_pick : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  on_month_change : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (month, start, end, onPick, onMonthChange, view) => {
  #|   const props = { month, today: month, value: start !== undefined && end !== undefined ? { start, end } : null };
  #|   return {
  #|     props,
  #|     onEmit: (ev) => {
  #|       if (!ev) return undefined;
  #|       if (ev._tag === "Picked") return onPick(ev.start, ev.end);
  #|       if (ev._tag === "RequestedMonth") return onMonthChange(ev.month);
  #|       return undefined;
  #|     },
  #|     view,
  #|   };
  #| }

///|
extern "js" fn ffi_ov_date_field_opts(
  value : @ffi.Js,
  locale : @ffi.Js,
  disabled : Bool,
  on_commit : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, locale, disabled, onCommit, view) => {
  #|   const props = { value: value === undefined ? null : value, disabled };
  #|   if (locale !== undefined) props.locale = locale;
  #|   return {
  #|     props,
  #|     onEmit: (ev) => ev && ev._tag === "Committed" ? onCommit(ev.date) : undefined,
  #|     view,
  #|   };
  #| }

///|
extern "js" fn ffi_ov_date_picker_opts(
  open : Bool,
  month : @ffi.Js,
  value : @ffi.Js,
  on_open_change : (Bool) -> @ffi.Js,
  on_pick : (@ffi.Js) -> @ffi.Js,
  on_month_change : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, month, value, onOpenChange, onPick, onMonthChange, view) => {
  #|   const props = { open, month, today: month, value: value === undefined ? null : value };
  #|   return {
  #|     props,
  #|     onEmit: (ev) => {
  #|       if (!ev) return undefined;
  #|       if (ev._tag === "RequestedOpen") return onOpenChange(true);
  #|       if (ev._tag === "RequestedClose") return onOpenChange(false);
  #|       if (ev._tag === "Picked") return onPick(ev.date);
  #|       if (ev._tag === "RequestedMonth") return onMonthChange(ev.month);
  #|       return undefined;
  #|     },
  #|     view,
  #|   };
  #| }

///|
extern "js" fn ffi_ov_time_field_opts(
  value : @ffi.Js,
  seconds : Bool,
  disabled : Bool,
  on_commit : (String?) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, seconds, disabled, onCommit, view) => ({
  #|   props: { value: value === undefined ? null : value, seconds, disabled },
  #|   onEmit: (ev) => ev && ev._tag === "Committed" ? onCommit(ev.time == null ? undefined : String(ev.time)) : undefined,
  #|   view,
  #| })

///|
/// Decorate the calendar root container.
///
/// - **Upstream**: `effect/ui/kit/Calendar`
pub fn[Msg, R] CalendarParts::root(
  self : CalendarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the previous-month navigation button.
///
/// - **Upstream**: `effect/ui/kit/Calendar`
pub fn[Msg, R] CalendarParts::previous(
  self : CalendarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "previous", @ffi.js(el)).cast()
}

///|
/// Decorate the next-month navigation button.
///
/// - **Upstream**: `effect/ui/kit/Calendar`
pub fn[Msg, R] CalendarParts::next(
  self : CalendarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "next", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Calendar` (`month` is `"YYYY-MM"`).
///
/// - **Upstream**: `effect/ui/kit/Calendar.Calendar`
pub fn[Props, Msg, R] calendar(
  h : @Ui.ViewCtx[Props],
  month~ : String,
  value? : String,
  today? : String,
  on_pick~ : (String) -> Msg,
  on_month_change~ : (String) -> Msg,
  view~ : (CalendarParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_calendar_opts(
    parse_iso_date_js(month),
    parse_opt_iso_date_js(value),
    parse_opt_iso_date_js(today),
    fn(d) { @ffi.ffi_box_msg(@ffi.js(on_pick(format_dt_str(d)))) },
    fn(m) { @ffi.ffi_box_msg(@ffi.js(on_month_change(format_dt_str(m)))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_calendar(@ffi.js(h), opts).cast()
}

///|
/// Decorate the range calendar root container.
///
/// - **Upstream**: `effect/ui/kit/RangeCalendar`
pub fn[Msg, R] RangeCalendarParts::root(
  self : RangeCalendarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/RangeCalendar` (`month` is `"YYYY-MM"`).
///
/// - **Upstream**: `effect/ui/kit/RangeCalendar.RangeCalendar`
pub fn[Props, Msg, R] range_calendar(
  h : @Ui.ViewCtx[Props],
  month~ : String,
  start? : String,
  end? : String,
  on_pick~ : (String, String) -> Msg,
  on_month_change~ : (String) -> Msg,
  view~ : (RangeCalendarParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_range_calendar_opts(
    parse_iso_date_js(month),
    parse_opt_iso_date_js(start),
    parse_opt_iso_date_js(end),
    fn(a, b) {
      @ffi.ffi_box_msg(@ffi.js(on_pick(format_dt_str(a), format_dt_str(b))))
    },
    fn(m) { @ffi.ffi_box_msg(@ffi.js(on_month_change(format_dt_str(m)))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_range_calendar(@ffi.js(h), opts).cast()
}

///|
/// Return the localized date format pattern hint (e.g. `"YYYY-MM-DD"`).
///
/// - **Upstream**: `effect/ui/kit/DateField`
pub fn DateFieldParts::pattern(self : DateFieldParts) -> String {
  ffi_part_str(@ffi.js(self), "pattern")
}

///|
/// Decorate the date field `<input>` element.
///
/// - **Upstream**: `effect/ui/kit/DateField`
pub fn[Msg, R] DateFieldParts::input(
  self : DateFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "input", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/DateField` (`value` is ISO `"YYYY-MM-DD"`).
///
/// - **Upstream**: `effect/ui/kit/DateField.DateField`
pub fn[Props, Msg, R] date_field(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  locale? : String,
  disabled~ : Bool = false,
  on_commit~ : (String?) -> Msg,
  view~ : (DateFieldParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_date_field_opts(
    parse_opt_iso_date_js(value),
    opt_str_js(locale),
    disabled,
    fn(d) {
      let s : String? = if @ffi.ffi_is_nullish(d) {
        None
      } else {
        Some(format_dt_str(d))
      }
      @ffi.ffi_box_msg(@ffi.js(on_commit(s)))
    },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_date_field(@ffi.js(h), opts).cast()
}

///|
/// Whether the date picker calendar popup is currently open.
///
/// - **Upstream**: `effect/ui/kit/DatePicker`
pub fn DatePickerParts::open(self : DatePickerParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Decorate the date picker `<input>` element.
///
/// - **Upstream**: `effect/ui/kit/DatePicker`
pub fn[Msg, R] DatePickerParts::input(
  self : DatePickerParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "input", @ffi.js(el)).cast()
}

///|
/// Decorate the button that toggles the date picker popup.
///
/// - **Upstream**: `effect/ui/kit/DatePicker`
pub fn[Msg, R] DatePickerParts::trigger(
  self : DatePickerParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(el)).cast()
}

///|
/// Decorate the date picker popup container; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/DatePicker`
pub fn[Msg, R] DatePickerParts::popup(
  self : DatePickerParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "popup", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Render a headless `@effect/ui/kit/DatePicker`.
///
/// - **Upstream**: `effect/ui/kit/DatePicker.DatePicker`
pub fn[Props, Msg, R] date_picker(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  month~ : String,
  value~ : String?,
  on_open_change~ : (Bool) -> Msg,
  on_pick~ : (String) -> Msg,
  on_month_change~ : (String) -> Msg,
  view~ : (DatePickerParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_date_picker_opts(
    open,
    parse_iso_date_js(month),
    parse_opt_iso_date_js(value),
    fn(o) { @ffi.ffi_box_msg(@ffi.js(on_open_change(o))) },
    fn(d) { @ffi.ffi_box_msg(@ffi.js(on_pick(format_dt_str(d)))) },
    fn(m) { @ffi.ffi_box_msg(@ffi.js(on_month_change(format_dt_str(m)))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_date_picker(@ffi.js(h), opts).cast()
}

///|
/// Return the localized time format pattern hint.
///
/// - **Upstream**: `effect/ui/kit/TimeField`
pub fn TimeFieldParts::pattern(self : TimeFieldParts) -> String {
  ffi_part_str(@ffi.js(self), "pattern")
}

///|
/// Decorate the time field `<input>` element.
///
/// - **Upstream**: `effect/ui/kit/TimeField`
pub fn[Msg, R] TimeFieldParts::input(
  self : TimeFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "input", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/TimeField` (`value` is `"HH:MM"` or `"HH:MM:SS"`).
///
/// - **Upstream**: `effect/ui/kit/TimeField.TimeField`
pub fn[Props, Msg, R] time_field(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  seconds~ : Bool = false,
  disabled~ : Bool = false,
  on_commit~ : (String?) -> Msg,
  view~ : (TimeFieldParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_time_field_opts(
    opt_str_js(value),
    seconds,
    disabled,
    fn(t) { @ffi.ffi_box_msg(@ffi.js(on_commit(t))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_time_field(@ffi.js(h), opts).cast()
}

// ============================================================================
// 5. Drawer, Dismissal, NavigationMenu
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `drawer`.
#external
pub type DrawerParts

///|
/// Parts handle passed to the `view` closure of `navigation_menu`.
#external
pub type NavigationMenuParts

///|
/// Dismissal reasons recognized by `effect/ui/kit/Dismissal`.
#derive(Eq, Debug)
pub(all) enum DismissalReason {
  OutsidePress
  EscapeKey
  FocusOutside
}

///|
pub impl Show for DismissalReason with fn output(self, logger) {
  let s = match self {
    OutsidePress => "outside-press"
    EscapeKey => "escape-key"
    FocusOutside => "focus-outside"
  }
  logger.write_string(s)
}

///|
/// Convert a `DismissalReason` to its upstream `effect/ui/kit/Dismissal` wire string.
///
/// - **Upstream**: `effect/ui/kit/Dismissal.Reason`
pub fn DismissalReason::as_str(self : DismissalReason) -> String {
  match self {
    OutsidePress => "outside-press"
    EscapeKey => "escape-key"
    FocusOutside => "focus-outside"
  }
}

///|
#module("effect/ui/kit/Drawer")
extern "js" fn ffi_ov_kit_drawer(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Drawer"

///|
#module("effect/ui/kit/NavigationMenu")
extern "js" fn ffi_ov_kit_nav_menu(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "NavigationMenu"

///|
extern "js" fn ffi_ov_drawer_opts(
  open : Bool,
  modal : Bool,
  swipe_direction : String,
  on_open_change : (Bool) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (open, modal, swipeDirection, onOpenChange, view) => ({
  #|   props: { open, modal, swipeDirection },
  #|   onEmit: (ev) => {
  #|     if (!ev) return undefined;
  #|     if (ev._tag === "RequestedOpen") return onOpenChange(true);
  #|     if (ev._tag === "RequestedClose") return onOpenChange(false);
  #|     return undefined;
  #|   },
  #|   view,
  #| })

///|
extern "js" fn ffi_ov_nav_menu_opts(
  value : @ffi.Js,
  on_open_change : (String?) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, onOpenChange, view) => ({
  #|   props: { value: value === undefined ? null : value },
  #|   onEmit: (ev) => {
  #|     if (!ev) return undefined;
  #|     if (ev._tag === "RequestedOpen") return onOpenChange(ev.value == null ? undefined : String(ev.value));
  #|     if (ev._tag === "RequestedClose") return onOpenChange(undefined);
  #|     return undefined;
  #|   },
  #|   view,
  #| })

///|
/// Whether the drawer is currently being swiped.
///
/// - **Upstream**: `effect/ui/kit/Drawer`
pub fn DrawerParts::swiping(self : DrawerParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "swiping")
}

///|
/// Decorate the drawer trigger button.
///
/// - **Upstream**: `effect/ui/kit/Drawer`
pub fn[Msg, R] DrawerParts::trigger(
  self : DrawerParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "trigger", @ffi.js(el)).cast()
}

///|
/// Decorate the drawer portal; returns `None` while unmounted.
///
/// - **Upstream**: `effect/ui/kit/Drawer`
pub fn[Msg, R] DrawerParts::portal(
  self : DrawerParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "portal", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Decorate the drawer popup container.
///
/// - **Upstream**: `effect/ui/kit/Drawer`
pub fn[Msg, R] DrawerParts::popup(
  self : DrawerParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "popup", @ffi.js(el)).cast()
}

///|
/// Decorate the drawer content wrapper.
///
/// - **Upstream**: `effect/ui/kit/Drawer`
pub fn[Msg, R] DrawerParts::content(
  self : DrawerParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "content", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Drawer`.
///
/// - **Upstream**: `effect/ui/kit/Drawer.Drawer`
pub fn[Props, Msg, R] drawer(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  modal~ : Bool = true,
  swipe_direction~ : String = "down",
  view~ : (DrawerParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_drawer_opts(
    open,
    modal,
    swipe_direction,
    fn(o) { @ffi.ffi_box_msg(@ffi.js(on_open_change(o))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_drawer(@ffi.js(h), opts).cast()
}

///|
/// Whether any navigation menu panel is open.
///
/// - **Upstream**: `effect/ui/kit/NavigationMenu`
pub fn NavigationMenuParts::open(self : NavigationMenuParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "open")
}

///|
/// Decorate the `<nav>` root container of `navigation_menu`.
///
/// - **Upstream**: `effect/ui/kit/NavigationMenu`
pub fn[Msg, R] NavigationMenuParts::root(
  self : NavigationMenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the `<ul>` list of navigation items.
///
/// - **Upstream**: `effect/ui/kit/NavigationMenu`
pub fn[Msg, R] NavigationMenuParts::list(
  self : NavigationMenuParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "list", @ffi.js(el)).cast()
}

///|
/// Decorate a navigation menu trigger button for `value`.
///
/// - **Upstream**: `effect/ui/kit/NavigationMenu`
pub fn[Msg, R] NavigationMenuParts::trigger(
  self : NavigationMenuParts,
  el : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "trigger",
    @ffi.js(el),
    "value",
    @ffi.js(value),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/NavigationMenu`.
///
/// - **Upstream**: `effect/ui/kit/NavigationMenu.NavigationMenu`
pub fn[Props, Msg, R] navigation_menu(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  on_open_change~ : (String?) -> Msg,
  view~ : (NavigationMenuParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_nav_menu_opts(
    opt_str_js(value),
    fn(v) { @ffi.ffi_box_msg(@ffi.js(on_open_change(v))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_nav_menu(@ffi.js(h), opts).cast()
}

// ============================================================================
// 6. NumberField, OTPField, SortableList, ScrollArea
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `number_field`.
#external
pub type NumberFieldParts

///|
/// Parts handle passed to the `view` closure of `otp_field`.
#external
pub type OtpFieldParts

///|
/// Parts handle passed to the `view` closure of `sortable_list`.
#external
pub type SortableListParts

///|
/// Parts handle passed to the `view` closure of `scroll_area`.
#external
pub type ScrollAreaParts

///|
#module("effect/ui/kit/NumberField")
extern "js" fn ffi_ov_kit_number_field(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "NumberField"

///|
#module("effect/ui/kit/OTPField")
extern "js" fn ffi_ov_kit_otp_field(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "OTPField"

///|
#module("effect/ui/kit/SortableList")
extern "js" fn ffi_ov_kit_sortable_list(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "SortableList"

///|
#module("effect/ui/kit/ScrollArea")
extern "js" fn ffi_ov_kit_scroll_area(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "ScrollArea"

///|
extern "js" fn ffi_ov_number_field_opts(
  value : @ffi.Js,
  min : @ffi.Js,
  max : @ffi.Js,
  step : Double,
  disabled : Bool,
  on_change : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, min, max, step, disabled, onChange, view) => {
  #|   const props = { value: value === undefined ? null : value, step, disabled };
  #|   if (min !== undefined) props.min = min;
  #|   if (max !== undefined) props.max = max;
  #|   return {
  #|     props,
  #|     onEmit: (ev) => ev && (ev._tag === "Updated" || ev._tag === "Committed")
  #|       ? onChange(ev.value)
  #|       : undefined,
  #|     view,
  #|   };
  #| }

///|
extern "js" fn ffi_ov_otp_field_opts(
  value : @ffi.Js,
  length : Int32,
  disabled : Bool,
  on_change : (@ffi.Js) -> @ffi.Js,
  on_complete : @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, length, disabled, onChange, onComplete, view) => ({
  #|   props: { value, length, disabled },
  #|   onEmit: (ev) => {
  #|     if (!ev) return undefined;
  #|     if (ev._tag === "Updated") return onChange(ev.value);
  #|     if (ev._tag === "Completed" && onComplete !== undefined) return onComplete(ev.value);
  #|     return undefined;
  #|   },
  #|   view,
  #| })

///|
extern "js" fn ffi_ov_sortable_list_opts(
  items : FixedArray[String],
  disabled : Bool,
  orientation : String,
  on_reorder : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (items, disabled, orientation, onReorder, view) => ({
  #|   props: { items, disabled, orientation },
  #|   onEmit: (ev) => ev && ev._tag === "Reordered" ? onReorder(ev.from, ev.to) : undefined,
  #|   view,
  #| })

///|
extern "js" fn ffi_ov_scroll_area_opts(view : (@ffi.Js) -> @ffi.Js) -> @ffi.Js =
  #| (view) => ({ props: {}, view })

///|
/// Return the formatted string shown in the number field input.
///
/// - **Upstream**: `effect/ui/kit/NumberField`
pub fn NumberFieldParts::input_value(self : NumberFieldParts) -> String {
  ffi_part_str(@ffi.js(self), "inputValue")
}

///|
/// Decorate the number field root container.
///
/// - **Upstream**: `effect/ui/kit/NumberField`
pub fn[Msg, R] NumberFieldParts::root(
  self : NumberFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the number field `<input>` element.
///
/// - **Upstream**: `effect/ui/kit/NumberField`
pub fn[Msg, R] NumberFieldParts::input(
  self : NumberFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "input", @ffi.js(el)).cast()
}

///|
/// Decorate the increment (`+`) button.
///
/// - **Upstream**: `effect/ui/kit/NumberField`
pub fn[Msg, R] NumberFieldParts::increment(
  self : NumberFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_el_obj(@ffi.js(self), "increment", @ffi.js(el)).cast()
}

///|
/// Decorate the decrement (`-`) button.
///
/// - **Upstream**: `effect/ui/kit/NumberField`
pub fn[Msg, R] NumberFieldParts::decrement(
  self : NumberFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_el_obj(@ffi.js(self), "decrement", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/NumberField`.
///
/// - **Upstream**: `effect/ui/kit/NumberField.NumberField`
pub fn[Props, Msg, R] number_field(
  h : @Ui.ViewCtx[Props],
  value~ : Double?,
  min? : Double,
  max? : Double,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  on_change~ : (Double?) -> Msg,
  view~ : (NumberFieldParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_number_field_opts(
    opt_num_js(value),
    opt_num_js(min),
    opt_num_js(max),
    step,
    disabled,
    fn(v) {
      let opt : Double? = if @ffi.ffi_is_nullish(v) {
        None
      } else {
        Some(ffi_part_num(v))
      }
      @ffi.ffi_box_msg(@ffi.js(on_change(opt)))
    },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_number_field(@ffi.js(h), opts).cast()
}

///|
/// Whether every OTP slot has been filled.
///
/// - **Upstream**: `effect/ui/kit/OTPField`
pub fn OtpFieldParts::complete(self : OtpFieldParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "complete")
}

///|
/// Total number of OTP character slots.
///
/// - **Upstream**: `effect/ui/kit/OTPField`
pub fn OtpFieldParts::length(self : OtpFieldParts) -> Int32 {
  ffi_ov_part_int(@ffi.js(self), "length")
}

///|
/// Decorate the OTP field root element.
///
/// - **Upstream**: `effect/ui/kit/OTPField`
pub fn[Msg, R] OtpFieldParts::root(
  self : OtpFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the OTP slot `<input>` element at `index`.
///
/// - **Upstream**: `effect/ui/kit/OTPField`
pub fn[Msg, R] OtpFieldParts::input(
  self : OtpFieldParts,
  el : @Ui.ViewBuilder[Msg, R],
  index : Int32,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "input",
    @ffi.js(el),
    "index",
    @ffi.js(index),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/OTPField`.
///
/// - **Upstream**: `effect/ui/kit/OTPField.OTPField`
pub fn[Props, Msg, R] otp_field(
  h : @Ui.ViewCtx[Props],
  value~ : String,
  length~ : Int32 = 6,
  disabled~ : Bool = false,
  on_change~ : (String) -> Msg,
  on_complete? : (String) -> Msg,
  view~ : (OtpFieldParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let on_comp = match on_complete {
    Some(f) =>
      @ffi.js(fn(v : @ffi.Js) {
        @ffi.ffi_box_msg(@ffi.js(f(ffi_ov_redacted_value(v))))
      })
    None => @ffi.ffi_undefined()
  }
  let opts = ffi_ov_otp_field_opts(
    ffi_ov_redacted_make(value),
    length,
    disabled,
    fn(v) { @ffi.ffi_box_msg(@ffi.js(on_change(ffi_ov_redacted_value(v)))) },
    on_comp,
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_otp_field(@ffi.js(h), opts).cast()
}

///|
/// Decorate the sortable list container element.
///
/// - **Upstream**: `effect/ui/kit/SortableList`
pub fn[Msg, R] SortableListParts::list(
  self : SortableListParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "list", @ffi.js(el)).cast()
}

///|
/// Decorate a sortable list item for `id`.
///
/// - **Upstream**: `effect/ui/kit/SortableList`
pub fn[Msg, R] SortableListParts::item(
  self : SortableListParts,
  el : @Ui.ViewBuilder[Msg, R],
  id : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "item",
    @ffi.js(el),
    "id",
    @ffi.js(id),
  ).cast()
}

///|
/// Decorate a drag handle inside item `id`.
///
/// - **Upstream**: `effect/ui/kit/SortableList`
pub fn[Msg, R] SortableListParts::handle(
  self : SortableListParts,
  el : @Ui.ViewBuilder[Msg, R],
  id : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "handle",
    @ffi.js(el),
    "id",
    @ffi.js(id),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/SortableList`.
///
/// - **Upstream**: `effect/ui/kit/SortableList.SortableList`
pub fn[Props, Msg, R] sortable_list(
  h : @Ui.ViewCtx[Props],
  items~ : ArrayView[String],
  on_reorder~ : (Int32, Int32) -> Msg,
  disabled~ : Bool = false,
  orientation~ : String = "vertical",
  view~ : (SortableListParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let arr = FixedArray::makei(items.length(), fn(i) { items[i] })
  let opts = ffi_ov_sortable_list_opts(
    arr,
    disabled,
    orientation,
    fn(a, b) {
      @ffi.ffi_box_msg(
        @ffi.js(on_reorder(@ffi.ffi_to_int32(a), @ffi.ffi_to_int32(b))),
      )
    },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_sortable_list(@ffi.js(h), opts).cast()
}

///|
/// Whether the scroll area is actively scrolling.
///
/// - **Upstream**: `effect/ui/kit/ScrollArea`
pub fn ScrollAreaParts::scrolling(self : ScrollAreaParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "scrolling")
}

///|
/// Decorate the scroll area root container.
///
/// - **Upstream**: `effect/ui/kit/ScrollArea`
pub fn[Msg, R] ScrollAreaParts::root(
  self : ScrollAreaParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the scrollable viewport element.
///
/// - **Upstream**: `effect/ui/kit/ScrollArea`
pub fn[Msg, R] ScrollAreaParts::viewport(
  self : ScrollAreaParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "viewport", @ffi.js(el)).cast()
}

///|
/// Decorate the scroll area content container.
///
/// - **Upstream**: `effect/ui/kit/ScrollArea`
pub fn[Msg, R] ScrollAreaParts::content(
  self : ScrollAreaParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "content", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/ScrollArea`.
///
/// - **Upstream**: `effect/ui/kit/ScrollArea.ScrollArea`
pub fn[Props, Msg, R] scroll_area(
  h : @Ui.ViewCtx[Props],
  view~ : (ScrollAreaParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ffi_ov_kit_scroll_area(
    @ffi.js(h),
    ffi_ov_scroll_area_opts(fn(p) { @ffi.js(view(p.cast())) }),
  ).cast()
}

// ============================================================================
// 7. Toolbar, Toggle, ToggleGroup, ToastProvider
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `toolbar`.
#external
pub type ToolbarParts

///|
/// Parts handle passed to the `view` closure of `toggle_group`.
#external
pub type ToggleGroupParts

///|
/// Parts handle passed to the `view` closure of `toast_provider`.
#external
pub type ToastProviderParts

///|
#module("effect/ui/kit/Toolbar")
extern "js" fn ffi_ov_kit_toolbar(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Toolbar"

///|
#module("effect/ui/kit/Toggle")
extern "js" fn ffi_ov_kit_toggle(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Toggle"

///|
#module("effect/ui/kit/ToggleGroup")
extern "js" fn ffi_ov_kit_toggle_group(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "ToggleGroup"

///|
#module("effect/ui/kit/Toast")
extern "js" fn ffi_ov_kit_toast_provider(
  h : @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "ToastProvider"

///|
extern "js" fn ffi_ov_toolbar_opts(
  values : FixedArray[String],
  disableds : FixedArray[Bool],
  orientation : String,
  disabled : Bool,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (values, disableds, orientation, disabled, view) => ({
  #|   props: {
  #|     items: values.map((value, i) => ({ value, disabled: disableds[i] })),
  #|     orientation,
  #|     disabled,
  #|   },
  #|   view,
  #| })

///|
extern "js" fn ffi_ov_toggle_opts(
  pressed : Bool,
  disabled : Bool,
  on_toggle : (Bool) -> @ffi.Js,
  element : @ffi.Js,
) -> @ffi.Js =
  #| (pressed, disabled, onToggle, element) => {
  #|   const opts = {
  #|     props: { pressed, disabled },
  #|     onToggle: (ev) => onToggle(Boolean(ev && ev.pressed)),
  #|   };
  #|   if (element !== undefined) opts.element = element;
  #|   return opts;
  #| }

///|
extern "js" fn ffi_ov_toggle_group_opts(
  value : FixedArray[String],
  items : FixedArray[String],
  multiple : Bool,
  disabled : Bool,
  orientation : String,
  on_toggle : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, items, multiple, disabled, orientation, onToggle, view) => ({
  #|   props: {
  #|     value,
  #|     items: items.map((v) => ({ value: v })),
  #|     multiple,
  #|     disabled,
  #|     orientation,
  #|   },
  #|   onEmit: (ev) => ev && ev._tag === "Toggled" ? onToggle(ev.value ?? []) : undefined,
  #|   view,
  #| })

///|
extern "js" fn ffi_ov_toast_provider_opts(
  timeout : Int32,
  limit : Int32,
  swipe_distance : @ffi.Js,
  swipe_velocity : @ffi.Js,
  on_dismiss : (String) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (timeout, limit, swipeDistance, swipeVelocity, onDismiss, view) => {
  #|   const props = { timeout, limit };
  #|   if (swipeDistance !== undefined) props.swipeDistance = swipeDistance;
  #|   if (swipeVelocity !== undefined) props.swipeVelocity = swipeVelocity;
  #|   return {
  #|     props,
  #|     onEmit: (ev) => ev && ev._tag === "Dismissed" ? onDismiss(String(ev.id ?? "")) : undefined,
  #|     view,
  #|   };
  #| }

///|
/// Decorate the toolbar root container (`role="toolbar"`).
///
/// - **Upstream**: `effect/ui/kit/Toolbar`
pub fn[Msg, R] ToolbarParts::root(
  self : ToolbarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate a toolbar button item for `value`.
///
/// - **Upstream**: `effect/ui/kit/Toolbar`
pub fn[Msg, R] ToolbarParts::button(
  self : ToolbarParts,
  el : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "button",
    @ffi.js(el),
    "value",
    @ffi.js(value),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/Toolbar` (`items` entries are `(value, disabled)`).
///
/// - **Upstream**: `effect/ui/kit/Toolbar.Toolbar`
pub fn[Props, Msg, R] toolbar(
  h : @Ui.ViewCtx[Props],
  items~ : ArrayView[(String, Bool)],
  orientation~ : String = "horizontal",
  disabled~ : Bool = false,
  view~ : (ToolbarParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let vals = FixedArray::makei(items.length(), fn(i) { items[i].0 })
  let dis = FixedArray::makei(items.length(), fn(i) { items[i].1 })
  let opts = ffi_ov_toolbar_opts(vals, dis, orientation, disabled, fn(p) {
    @ffi.js(view(p.cast()))
  })
  ffi_ov_kit_toolbar(@ffi.js(h), opts).cast()
}

///|
/// Render a headless `@effect/ui/kit/Toggle` pressable button (`aria-pressed`).
///
/// - **Upstream**: `effect/ui/kit/Toggle.Toggle`
pub fn[Props, Msg, R] toggle(
  h : @Ui.ViewCtx[Props],
  pressed~ : Bool,
  on_toggle~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let opts = ffi_ov_toggle_opts(
    pressed,
    disabled,
    fn(p) { @ffi.ffi_box_msg(@ffi.js(on_toggle(p))) },
    match element {
      Some(el) => @ffi.js(el)
      None => @ffi.ffi_undefined()
    },
  )
  ffi_ov_kit_toggle(@ffi.js(h), opts).cast()
}

///|
/// Decorate the toggle group root container.
///
/// - **Upstream**: `effect/ui/kit/ToggleGroup`
pub fn[Msg, R] ToggleGroupParts::root(
  self : ToggleGroupParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate a toggle item button for `value`.
///
/// - **Upstream**: `effect/ui/kit/ToggleGroup`
pub fn[Msg, R] ToggleGroupParts::item(
  self : ToggleGroupParts,
  el : @Ui.ViewBuilder[Msg, R],
  value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "item",
    @ffi.js(el),
    "value",
    @ffi.js(value),
  ).cast()
}

///|
/// Render a headless `@effect/ui/kit/ToggleGroup`.
///
/// - **Upstream**: `effect/ui/kit/ToggleGroup.ToggleGroup`
pub fn[Props, Msg, R] toggle_group(
  h : @Ui.ViewCtx[Props],
  value~ : ArrayView[String],
  items~ : ArrayView[String],
  on_toggle~ : (Array[String]) -> Msg,
  multiple~ : Bool = false,
  disabled~ : Bool = false,
  orientation~ : String = "horizontal",
  view~ : (ToggleGroupParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let v_arr = FixedArray::makei(value.length(), fn(i) { value[i] })
  let i_arr = FixedArray::makei(items.length(), fn(i) { items[i] })
  let opts = ffi_ov_toggle_group_opts(
    v_arr,
    i_arr,
    multiple,
    disabled,
    orientation,
    fn(raw) {
      @ffi.ffi_box_msg(@ffi.js(on_toggle(ffi_js_str_array_to_mbt(raw))))
    },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_toggle_group(@ffi.js(h), opts).cast()
}

///|
/// Decorate the toast region viewport container.
///
/// - **Upstream**: `effect/ui/kit/Toast`
pub fn[Msg, R] ToastProviderParts::viewport(
  self : ToastProviderParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "viewport", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Toast.ToastProvider`.
///
/// - **Upstream**: `effect/ui/kit/Toast.ToastProvider`
pub fn[Props, Msg, R] toast_provider(
  h : @Ui.ViewCtx[Props],
  timeout~ : Int32 = 5000,
  limit~ : Int32 = 3,
  swipe_distance? : Double,
  swipe_velocity? : Double,
  on_dismiss~ : (String) -> Msg,
  view~ : (ToastProviderParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_toast_provider_opts(
    timeout,
    limit,
    match swipe_distance {
      Some(d) => @ffi.js(d)
      None => @ffi.ffi_undefined()
    },
    match swipe_velocity {
      Some(v) => @ffi.js(v)
      None => @ffi.ffi_undefined()
    },
    fn(id) { @ffi.ffi_box_msg(@ffi.js(on_dismiss(id))) },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_toast_provider(@ffi.js(h), opts).cast()
}

// ============================================================================
// 8. Avatar, Meter, Separator, Field, Fieldset, Form
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `avatar`.
#external
pub type AvatarParts

///|
/// Parts handle passed to the `view` closure of `meter`.
#external
pub type MeterParts

///|
/// Parts handle passed to the `view` closure of `field`.
#external
pub type FieldParts

///|
/// Parts handle passed to the `view` closure of `fieldset`.
#external
pub type FieldsetParts

///|
/// Parts handle passed to the `view` closure of `form`.
#external
pub type FormParts

///|
#module("effect/ui/kit/Avatar")
extern "js" fn ffi_ov_kit_avatar(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Avatar"

///|
#module("effect/ui/kit/Meter")
extern "js" fn ffi_ov_kit_meter(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Meter"

///|
#module("effect/ui/kit/Separator")
extern "js" fn ffi_ov_kit_separator(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Separator"

///|
#module("effect/ui/kit/Field")
extern "js" fn ffi_ov_kit_field(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Field"

///|
#module("effect/ui/kit/Fieldset")
extern "js" fn ffi_ov_kit_fieldset(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Fieldset"

///|
#module("effect/ui/kit/Form")
extern "js" fn ffi_ov_kit_form(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Form"

///|
extern "js" fn ffi_ov_avatar_opts(
  src : @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (src, view) => ({ props: src === undefined ? {} : { src }, view })

///|
extern "js" fn ffi_ov_meter_opts(
  value : Double,
  min : Double,
  max : Double,
  value_text : @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (value, min, max, valueText, view) => {
  #|   const props = { value, min, max };
  #|   if (valueText !== undefined) props.valueText = valueText;
  #|   return { props, view };
  #| }

///|
extern "js" fn ffi_ov_separator_opts(
  orientation : String,
  element : @ffi.Js,
) -> @ffi.Js =
  #| (orientation, element) => {
  #|   const opts = { props: { orientation } };
  #|   if (element !== undefined) opts.element = element;
  #|   return opts;
  #| }

///|
extern "js" fn ffi_ov_field_opts(
  disabled : Bool,
  invalid : Bool,
  described : Bool,
  dirty : Bool,
  filled : Bool,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (disabled, invalid, described, dirty, filled, view) => ({
  #|   props: { disabled, invalid, described, dirty, filled },
  #|   view,
  #| })

///|
extern "js" fn ffi_ov_fieldset_opts(
  disabled : Bool,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (disabled, view) => ({ props: { disabled }, view })

///|
extern "js" fn ffi_ov_form_opts(
  on_submit : (@ffi.Js) -> @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (onSubmit, view) => ({
  #|   props: {},
  #|   onEmit: (ev) => ev && ev._tag === "Submitted" ? onSubmit(ev.fields ?? {}) : undefined,
  #|   view,
  #| })

///|
extern "js" fn ffi_ov_fields_to_pairs(
  obj : @ffi.Js,
) -> FixedArray[FixedArray[String]] =
  #| (o) => Object.entries(o || {}).map(([k, v]) => [String(k), String(v ?? "")])

///|
/// Return the current avatar image loading status (`"idle"`, `"loading"`, `"loaded"`, or `"error"`).
///
/// - **Upstream**: `effect/ui/kit/Avatar`
pub fn AvatarParts::image_loading_status(self : AvatarParts) -> String {
  ffi_part_str(@ffi.js(self), "imageLoadingStatus")
}

///|
/// Decorate the avatar root container.
///
/// - **Upstream**: `effect/ui/kit/Avatar`
pub fn[Msg, R] AvatarParts::root(
  self : AvatarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the avatar `<img>` element.
///
/// - **Upstream**: `effect/ui/kit/Avatar`
pub fn[Msg, R] AvatarParts::image(
  self : AvatarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "image", @ffi.js(el)).cast()
}

///|
/// Decorate the avatar fallback element; returns `None` once the image has loaded.
///
/// - **Upstream**: `effect/ui/kit/Avatar`
pub fn[Msg, R] AvatarParts::fallback(
  self : AvatarParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  let raw = ffi_ov_call_part_opt(@ffi.js(self), "fallback", @ffi.js(el))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Render a headless `@effect/ui/kit/Avatar`.
///
/// - **Upstream**: `effect/ui/kit/Avatar.Avatar`
pub fn[Props, Msg, R] avatar(
  h : @Ui.ViewCtx[Props],
  src? : String,
  view~ : (AvatarParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ffi_ov_kit_avatar(
    @ffi.js(h),
    ffi_ov_avatar_opts(opt_str_js(src), fn(p) { @ffi.js(view(p.cast())) }),
  ).cast()
}

///|
/// Normalized meter percentage (`0.0` to `100.0`).
///
/// - **Upstream**: `effect/ui/kit/Meter`
pub fn MeterParts::percentage(self : MeterParts) -> Double {
  ffi_part_num(ffi_part_prop(@ffi.js(self), "percentage"))
}

///|
/// Decorate the meter root element (`role="meter"`).
///
/// - **Upstream**: `effect/ui/kit/Meter`
pub fn[Msg, R] MeterParts::root(
  self : MeterParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the meter label element.
///
/// - **Upstream**: `effect/ui/kit/Meter`
pub fn[Msg, R] MeterParts::label(
  self : MeterParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "label", @ffi.js(el)).cast()
}

///|
/// Decorate the meter track element.
///
/// - **Upstream**: `effect/ui/kit/Meter`
pub fn[Msg, R] MeterParts::track(
  self : MeterParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "track", @ffi.js(el)).cast()
}

///|
/// Decorate the meter fill indicator element.
///
/// - **Upstream**: `effect/ui/kit/Meter`
pub fn[Msg, R] MeterParts::indicator(
  self : MeterParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "indicator", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Meter` gauge.
///
/// - **Upstream**: `effect/ui/kit/Meter.Meter`
pub fn[Props, Msg, R] meter(
  h : @Ui.ViewCtx[Props],
  value~ : Double,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  value_text? : String,
  view~ : (MeterParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_meter_opts(value, min, max, opt_str_js(value_text), fn(p) {
    @ffi.js(view(p.cast()))
  })
  ffi_ov_kit_meter(@ffi.js(h), opts).cast()
}

///|
/// Render a headless `@effect/ui/kit/Separator` (`role="separator"`).
///
/// - **Upstream**: `effect/ui/kit/Separator.Separator`
pub fn[Props, Msg, R] separator(
  h : @Ui.ViewCtx[Props],
  orientation~ : String = "horizontal",
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let opts = ffi_ov_separator_opts(
    orientation,
    match element {
      Some(el) => @ffi.js(el)
      None => @ffi.ffi_undefined()
    },
  )
  ffi_ov_kit_separator(@ffi.js(h), opts).cast()
}

///|
/// Decorate the form field root container.
///
/// - **Upstream**: `effect/ui/kit/Field`
pub fn[Msg, R] FieldParts::root(
  self : FieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the form field `<label>` element.
///
/// - **Upstream**: `effect/ui/kit/Field`
pub fn[Msg, R] FieldParts::label(
  self : FieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "label", @ffi.js(el)).cast()
}

///|
/// Decorate the form field control (`<input>`/`<textarea>`/`<select>`).
///
/// - **Upstream**: `effect/ui/kit/Field`
pub fn[Msg, R] FieldParts::control(
  self : FieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "control", @ffi.js(el)).cast()
}

///|
/// Decorate the form field helper description element.
///
/// - **Upstream**: `effect/ui/kit/Field`
pub fn[Msg, R] FieldParts::description(
  self : FieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "description", @ffi.js(el)).cast()
}

///|
/// Decorate the form field validation error element.
///
/// - **Upstream**: `effect/ui/kit/Field`
pub fn[Msg, R] FieldParts::error(
  self : FieldParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "error", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Field`.
///
/// - **Upstream**: `effect/ui/kit/Field.Field`
pub fn[Props, Msg, R] field(
  h : @Ui.ViewCtx[Props],
  disabled~ : Bool = false,
  invalid~ : Bool = false,
  described~ : Bool = false,
  dirty~ : Bool = false,
  filled~ : Bool = false,
  view~ : (FieldParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_field_opts(disabled, invalid, described, dirty, filled, fn(
    p,
  ) {
    @ffi.js(view(p.cast()))
  })
  ffi_ov_kit_field(@ffi.js(h), opts).cast()
}

///|
/// Decorate the `<fieldset>` root container.
///
/// - **Upstream**: `effect/ui/kit/Fieldset`
pub fn[Msg, R] FieldsetParts::root(
  self : FieldsetParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Decorate the `<legend>` element inside `fieldset`.
///
/// - **Upstream**: `effect/ui/kit/Fieldset`
pub fn[Msg, R] FieldsetParts::legend(
  self : FieldsetParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "legend", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Fieldset`.
///
/// - **Upstream**: `effect/ui/kit/Fieldset.Fieldset`
pub fn[Props, Msg, R] fieldset(
  h : @Ui.ViewCtx[Props],
  disabled~ : Bool = false,
  view~ : (FieldsetParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ffi_ov_kit_fieldset(
    @ffi.js(h),
    ffi_ov_fieldset_opts(disabled, fn(p) { @ffi.js(view(p.cast())) }),
  ).cast()
}

///|
/// Decorate the `<form>` root element.
///
/// - **Upstream**: `effect/ui/kit/Form`
pub fn[Msg, R] FormParts::root(
  self : FormParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "root", @ffi.js(el)).cast()
}

///|
/// Render a headless `@effect/ui/kit/Form` delivering submitted field `(name, value)` pairs.
///
/// - **Upstream**: `effect/ui/kit/Form.Form`
pub fn[Props, Msg, R] form(
  h : @Ui.ViewCtx[Props],
  on_submit~ : (Array[(String, String)]) -> Msg,
  view~ : (FormParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_form_opts(
    fn(raw) {
      let pairs = ffi_ov_fields_to_pairs(raw)
      let out = Array::makei(pairs.length(), fn(i) {
        (pairs[i][0], pairs[i][1])
      })
      @ffi.ffi_box_msg(@ffi.js(on_submit(out)))
    },
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_form(@ffi.js(h), opts).cast()
}

// ============================================================================
// 9. VirtualList & VirtualGrid (`effect/ui/kit/VirtualList`, `VirtualGrid`)
// ============================================================================

///|
/// Parts handle passed to the `view` closure of `virtual_list`.
#external
pub type VirtualListParts

///|
/// Parts handle passed to the `view` closure of `virtual_grid`.
#external
pub type VirtualGridParts

///|
#module("effect/ui/kit/VirtualList")
extern "js" fn ffi_ov_kit_virtual_list(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "VirtualList"

///|
#module("effect/ui/kit/VirtualGrid")
extern "js" fn ffi_ov_kit_virtual_grid(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "VirtualGrid"

///|
extern "js" fn ffi_ov_virtual_list_opts(
  props : @ffi.Js,
  on_scroll : @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (props, onScroll, view) => {
  #|   const opts = { props, view };
  #|   if (onScroll !== undefined) {
  #|     opts.onEmit = (ev) => ev && ev._tag === "Scrolled" ? onScroll(ev) : undefined;
  #|   }
  #|   return opts;
  #| }

///|
extern "js" fn ffi_ov_virtual_grid_opts(
  row_count : Int32,
  row_size : Double,
  col_count : Int32,
  col_size : Double,
  overscan : @ffi.Js,
  view : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (rc, rs, cc, cs, overscan, view) => {
  #|   const rows = { count: rc, size: rs };
  #|   const columns = { count: cc, size: cs };
  #|   if (overscan !== undefined) { rows.overscan = overscan; columns.overscan = overscan; }
  #|   return { props: { rows, columns }, view };
  #| }

///|
extern "js" fn ffi_ov_part_int_array(
  p : @ffi.Js,
  k : String,
) -> FixedArray[@ffi.Js] =
  #| (p, k) => (p && Array.isArray(p[k]) ? p[k] : [])

///|
extern "js" fn ffi_ov_grid_cell(
  parts : @ffi.Js,
  el : @ffi.Js,
  row : Int32,
  col : Int32,
) -> @ffi.Js =
  #| (p, element, row, column) => p.cell({ element, row, column })

///|
/// Indices of items to render in the current virtual window (including sticky/focused).
///
/// - **Upstream**: `effect/ui/kit/VirtualList`
pub fn VirtualListParts::items(self : VirtualListParts) -> Array[Int32] {
  let raw = ffi_ov_part_int_array(@ffi.js(self), "items")
  Array::makei(raw.length(), fn(i) { @ffi.ffi_to_int32(raw[i]) })
}

///|
/// Whether the virtual list is currently scrolled to the start.
///
/// - **Upstream**: `effect/ui/kit/VirtualList`
pub fn VirtualListParts::at_start(self : VirtualListParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "atStart")
}

///|
/// Whether the virtual list is currently scrolled to the end.
///
/// - **Upstream**: `effect/ui/kit/VirtualList`
pub fn VirtualListParts::at_end(self : VirtualListParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "atEnd")
}

///|
/// Whether the virtual list is actively scrolling.
///
/// - **Upstream**: `effect/ui/kit/VirtualList`
pub fn VirtualListParts::scrolling(self : VirtualListParts) -> Bool {
  ffi_part_bool(@ffi.js(self), "scrolling")
}

///|
/// Decorate the scrollable viewport container of `virtual_list`.
///
/// - **Upstream**: `effect/ui/kit/VirtualList`
pub fn[Msg, R] VirtualListParts::viewport(
  self : VirtualListParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "viewport", @ffi.js(el)).cast()
}

///|
/// Decorate the inner list container (`role="list"`).
///
/// - **Upstream**: `effect/ui/kit/VirtualList`
pub fn[Msg, R] VirtualListParts::list(
  self : VirtualListParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "list", @ffi.js(el)).cast()
}

///|
/// Decorate a rendered row element at `index`.
///
/// - **Upstream**: `effect/ui/kit/VirtualList`
pub fn[Msg, R] VirtualListParts::item(
  self : VirtualListParts,
  el : @Ui.ViewBuilder[Msg, R],
  index : Int32,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "item",
    @ffi.js(el),
    "index",
    @ffi.js(index),
  ).cast()
}

///|
/// Render a headless DOM `@effect/ui/kit/VirtualList` configured with typed `@Ui.VirtualProps`.
///
/// - **Upstream**: `effect/ui/kit/VirtualList.VirtualList`
pub fn[Props, Msg, R] virtual_list(
  h : @Ui.ViewCtx[Props],
  props~ : @Ui.VirtualProps,
  on_scroll? : (@Ui.ScrolledEvent) -> Msg,
  view~ : (VirtualListParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let on_sc = match on_scroll {
    Some(f) =>
      @ffi.js(fn(ev : @ffi.Js) -> @ffi.Js {
        match @Ui.VirtualEvents::decode(ev) {
          Some(@Ui.Scrolled(se)) => @ffi.ffi_box_msg(@ffi.js(f(se)))
          None => @ffi.ffi_undefined()
        }
      })
    None => @ffi.ffi_undefined()
  }
  let opts = ffi_ov_virtual_list_opts(@ffi.js(props.to_raw()), on_sc, fn(p) {
    @ffi.js(view(p.cast()))
  })
  ffi_ov_kit_virtual_list(@ffi.js(h), opts).cast()
}

///|
/// Indices of visible rows to render in `virtual_grid`.
///
/// - **Upstream**: `effect/ui/kit/VirtualGrid`
pub fn VirtualGridParts::rows(self : VirtualGridParts) -> Array[Int32] {
  let raw = ffi_ov_part_int_array(@ffi.js(self), "rows")
  Array::makei(raw.length(), fn(i) { @ffi.ffi_to_int32(raw[i]) })
}

///|
/// Indices of visible columns to render in `virtual_grid`.
///
/// - **Upstream**: `effect/ui/kit/VirtualGrid`
pub fn VirtualGridParts::columns(self : VirtualGridParts) -> Array[Int32] {
  let raw = ffi_ov_part_int_array(@ffi.js(self), "columns")
  Array::makei(raw.length(), fn(i) { @ffi.ffi_to_int32(raw[i]) })
}

///|
/// Decorate the scrollable viewport container of `virtual_grid`.
///
/// - **Upstream**: `effect/ui/kit/VirtualGrid`
pub fn[Msg, R] VirtualGridParts::viewport(
  self : VirtualGridParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "viewport", @ffi.js(el)).cast()
}

///|
/// Decorate the grid element (`role="grid"`).
///
/// - **Upstream**: `effect/ui/kit/VirtualGrid`
pub fn[Msg, R] VirtualGridParts::grid(
  self : VirtualGridParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_call_part(@ffi.js(self), "grid", @ffi.js(el)).cast()
}

///|
/// Decorate a virtual grid row element at `index`.
///
/// - **Upstream**: `effect/ui/kit/VirtualGrid`
pub fn[Msg, R] VirtualGridParts::row(
  self : VirtualGridParts,
  el : @Ui.ViewBuilder[Msg, R],
  index : Int32,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_call_part_with_arg(
    @ffi.js(self),
    "row",
    @ffi.js(el),
    "index",
    @ffi.js(index),
  ).cast()
}

///|
/// Decorate a virtual grid cell element at `(row, column)`.
///
/// - **Upstream**: `effect/ui/kit/VirtualGrid`
pub fn[Msg, R] VirtualGridParts::cell(
  self : VirtualGridParts,
  el : @Ui.ViewBuilder[Msg, R],
  row~ : Int32,
  column~ : Int32,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_grid_cell(@ffi.js(self), @ffi.js(el), row, column).cast()
}

///|
/// Render a headless 2D `@effect/ui/kit/VirtualGrid`.
///
/// - **Upstream**: `effect/ui/kit/VirtualGrid.VirtualGrid`
pub fn[Props, Msg, R] virtual_grid(
  h : @Ui.ViewCtx[Props],
  row_count~ : Int32,
  row_size~ : Double,
  column_count~ : Int32,
  column_size~ : Double,
  overscan? : Int32,
  view~ : (VirtualGridParts) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let opts = ffi_ov_virtual_grid_opts(
    row_count,
    row_size,
    column_count,
    column_size,
    opt_int_js(overscan),
    fn(p) { @ffi.js(view(p.cast())) },
  )
  ffi_ov_kit_virtual_grid(@ffi.js(h), opts).cast()
}
