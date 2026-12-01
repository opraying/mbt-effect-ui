/// - **Overlay**: builder-values — Ergonomic typed builders for @effect/ui-native/kit widgets, animations, virtual lists, and device APIs.

// ============================================================================
// 1. Pressable & Pan
// ============================================================================

///|
#module("@effect/ui-native/kit/Pressable")
extern "js" fn ffi_ov_nk_pressable(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Pressable"

///|
#module("@effect/ui-native/kit/Pan")
extern "js" fn ffi_ov_nk_pan(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Pan"

///|
extern "js" fn ffi_ov_nk_pressable_opts(
  disabled : Bool,
  on_press : @ffi.Js,
  on_long_press : @ffi.Js,
  element : @ffi.Js,
) -> @ffi.Js =
  #| (disabled, onPress, onLongPress, element) => {
  #|   const opts = { props: { disabled } };
  #|   if (element !== undefined) opts.element = element;
  #|   if (onPress !== undefined) opts.onPress = onPress;
  #|   if (onLongPress !== undefined) opts.onLongPress = onLongPress;
  #|   return opts;
  #| }

///|
/// Pan gesture coordinates and velocity delivered to `pan` callbacks.
#derive(Eq, Debug)
pub(all) struct PanState {
  x : Double
  y : Double
  dx : Double
  dy : Double
  vx : Double
  vy : Double
}

///|
extern "js" fn ffi_ov_pan_num(p : @ffi.Js, k : String) -> Double =
  #| (p, k) => Number(p && p[k] != null ? p[k] : 0)

///|
fn decode_pan_state(raw : @ffi.Js) -> PanState {
  {
    x: ffi_ov_pan_num(raw, "x"),
    y: ffi_ov_pan_num(raw, "y"),
    dx: ffi_ov_pan_num(raw, "dx"),
    dy: ffi_ov_pan_num(raw, "dy"),
    vx: ffi_ov_pan_num(raw, "vx"),
    vy: ffi_ov_pan_num(raw, "vy"),
  }
}

///|
extern "js" fn ffi_ov_nk_pan_opts(
  enabled : Bool,
  element : @ffi.Js,
  on_start : @ffi.Js,
  on_move : @ffi.Js,
  on_end : @ffi.Js,
) -> @ffi.Js =
  #| (enabled, element, onStart, onMove, onEnd) => {
  #|   const opts = { props: { enabled } };
  #|   if (element !== undefined) opts.element = element;
  #|   if (onStart !== undefined) opts.onStart = onStart;
  #|   if (onMove !== undefined) opts.onMove = onMove;
  #|   if (onEnd !== undefined) opts.onEnd = onEnd;
  #|   return opts;
  #| }

///|
/// Render a native pressable view (`@effect/ui-native/kit/Pressable.Pressable`).
///
/// - **Upstream**: `@effect/ui-native/kit/Pressable.Pressable`
pub fn[Props, Msg, R] pressable(
  h : @Ui.ViewCtx[Props],
  on_press? : Msg,
  on_long_press? : Msg,
  disabled~ : Bool = false,
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let opts = ffi_ov_nk_pressable_opts(
    disabled,
    match (on_press, disabled) {
      (Some(m), false) => @ffi.ffi_box_msg(@ffi.js(m))
      _ => @ffi.ffi_undefined()
    },
    match (on_long_press, disabled) {
      (Some(m), false) => @ffi.ffi_box_msg(@ffi.js(m))
      _ => @ffi.ffi_undefined()
    },
    match element {
      Some(el) => @ffi.js(el)
      None => @ffi.ffi_undefined()
    },
  )
  ffi_ov_nk_pressable(@ffi.js(h), opts).cast()
}

///|
/// Render a native pan-gesture container (`@effect/ui-native/kit/Pan.Pan`).
///
/// - **Upstream**: `@effect/ui-native/kit/Pan.Pan`
pub fn[Props, Msg, R] pan(
  h : @Ui.ViewCtx[Props],
  enabled~ : Bool = true,
  on_start? : (PanState) -> Msg?,
  on_move? : (PanState) -> Msg?,
  on_end? : (PanState) -> Msg?,
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let wrap = fn(cb : ((PanState) -> Msg?)?) -> @ffi.Js {
    match cb {
      Some(f) =>
        @ffi.js(fn(raw : @ffi.Js) -> @ffi.Js {
          match f(decode_pan_state(raw)) {
            Some(m) => @ffi.ffi_box_msg(@ffi.js(m))
            None => @ffi.ffi_undefined()
          }
        })
      None => @ffi.ffi_undefined()
    }
  }
  let opts = ffi_ov_nk_pan_opts(
    enabled,
    match element {
      Some(el) => @ffi.js(el)
      None => @ffi.ffi_undefined()
    },
    wrap(on_start),
    wrap(on_move),
    wrap(on_end),
  )
  ffi_ov_nk_pan(@ffi.js(h), opts).cast()
}

// ============================================================================
// 2. Animation (`@effect/ui-native/kit/Animation`)
// ============================================================================

///|
/// A declarative native animation value or expression (`Animation.Value`).
#external
pub type AnimValue

///|
/// A native animation transition config (`Animation.Transition`).
#external
pub type AnimTransition

///|
#module("@effect/ui-native/kit/Animation")
extern "js" fn ffi_ov_anim_timing(opts : @ffi.Js) -> @ffi.Js = "timing"

///|
#module("@effect/ui-native/kit/Animation")
extern "js" fn ffi_ov_anim_spring(opts : @ffi.Js) -> @ffi.Js = "spring"

///|
#module("@effect/ui-native/kit/Animation")
extern "js" fn ffi_ov_anim_scroll(source : String, axis : String) -> @ffi.Js = "scroll"

///|
#module("@effect/ui-native/kit/Animation")
extern "js" fn ffi_ov_anim_add(a : @ffi.Js, b : @ffi.Js) -> @ffi.Js = "add"

///|
#module("@effect/ui-native/kit/Animation")
extern "js" fn ffi_ov_anim_multiply(a : @ffi.Js, b : @ffi.Js) -> @ffi.Js = "multiply"

///|
#module("@effect/ui-native/kit/Animation")
extern "js" fn ffi_ov_anim_diff_clamp(
  v : @ffi.Js,
  min : Double,
  max : Double,
) -> @ffi.Js = "diffClamp"

///|
#module("@effect/ui-native/kit/Animation")
extern "js" fn ffi_ov_anim_interpolate(
  v : @ffi.Js,
  input : FixedArray[Double],
  output : FixedArray[Double],
  extrapolate : String,
) -> @ffi.Js = "interpolate"

///|
extern "js" fn ffi_ov_anim_immediate_val() -> @ffi.Js =
  #| () => ({ config: undefined })

///|
extern "js" fn ffi_ov_timing_opts(duration : Double, delay : Double) -> @ffi.Js =
  #| (duration, delay) => ({ duration, delay })

///|
extern "js" fn ffi_ov_spring_opts(
  stiffness : Double,
  damping : Double,
  mass : Double,
) -> @ffi.Js =
  #| (stiffness, damping, mass) => ({ stiffness, damping, mass })

///|
/// Wrap a constant numeric value as an `AnimValue`.
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.Value`
pub fn anim_const(value : Double) -> AnimValue {
  @ffi.js(value).cast()
}

///|
/// Immediate (0ms) animation transition (`Animation.immediate`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.immediate`
pub fn anim_immediate() -> AnimTransition {
  ffi_ov_anim_immediate_val().cast()
}

///|
/// Timed cubic-ease animation transition (`Animation.timing`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.timing`
pub fn anim_timing(
  duration_ms~ : Double = 300.0,
  delay_ms~ : Double = 0.0,
) -> AnimTransition {
  ffi_ov_anim_timing(ffi_ov_timing_opts(duration_ms, delay_ms)).cast()
}

///|
/// Spring physics animation transition (`Animation.spring`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.spring`
pub fn anim_spring(
  stiffness~ : Double = 180.0,
  damping~ : Double = 24.0,
  mass~ : Double = 1.0,
) -> AnimTransition {
  ffi_ov_anim_spring(ffi_ov_spring_opts(stiffness, damping, mass)).cast()
}

///|
/// Read the scroll offset along `axis` (`"x"` or `"y"`) of a named scroll source (`Animation.scroll`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.scroll`
pub fn anim_scroll(source : String, axis~ : String = "y") -> AnimValue {
  ffi_ov_anim_scroll(source, axis).cast()
}

///|
/// Add two `AnimValue` expressions (`Animation.add`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.add`
pub fn AnimValue::add(self : AnimValue, other : AnimValue) -> AnimValue {
  ffi_ov_anim_add(@ffi.js(self), @ffi.js(other)).cast()
}

///|
/// Multiply two `AnimValue` expressions (`Animation.multiply`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.multiply`
pub fn AnimValue::multiply(self : AnimValue, other : AnimValue) -> AnimValue {
  ffi_ov_anim_multiply(@ffi.js(self), @ffi.js(other)).cast()
}

///|
/// Clamp changes of `self` to `[min, max]` (`Animation.diffClamp`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.diffClamp`
pub fn AnimValue::diff_clamp(
  self : AnimValue,
  min~ : Double,
  max~ : Double,
) -> AnimValue {
  ffi_ov_anim_diff_clamp(@ffi.js(self), min, max).cast()
}

///|
/// Linearly interpolate `self` from `input_range` to `output_range` (`Animation.interpolate`).
///
/// - **Upstream**: `@effect/ui-native/kit/Animation.interpolate`
pub fn AnimValue::interpolate(
  self : AnimValue,
  input_range~ : ArrayView[Double],
  output_range~ : ArrayView[Double],
  extrapolate~ : String = "clamp",
) -> AnimValue {
  let inp = FixedArray::makei(input_range.length(), fn(i) { input_range[i] })
  let out = FixedArray::makei(output_range.length(), fn(i) { output_range[i] })
  ffi_ov_anim_interpolate(@ffi.js(self), inp, out, extrapolate).cast()
}

// ============================================================================
// 3. VirtualList, Stack, Modal, SafeArea, Drawer, Image, RefreshControl
// ============================================================================

///|
/// Parts handle passed to the `view` closure of native `virtual_list`.
#external
pub type NativeVirtualListParts

///|
#module("@effect/ui-native/kit/VirtualList")
extern "js" fn ffi_ov_nk_virtual_list(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "VirtualList"

///|
#module("@effect/ui-native/kit/Stack")
extern "js" fn ffi_ov_nk_stack(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Stack"

///|
#module("@effect/ui-native/kit/Modal")
extern "js" fn ffi_ov_nk_modal(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Modal"

///|
#module("@effect/ui-native/kit/SafeArea")
extern "js" fn ffi_ov_nk_safe_area(h : @ffi.Js) -> @ffi.Js = "SafeArea"

///|
#module("@effect/ui-native/kit/Drawer")
extern "js" fn ffi_ov_nk_drawer(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Drawer"

///|
#module("@effect/ui-native/kit/Image")
extern "js" fn ffi_ov_nk_image(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Image"

///|
#module("@effect/ui-native/kit/RefreshControl")
extern "js" fn ffi_ov_nk_refresh_control(h : @ffi.Js) -> @ffi.Js = "RefreshControl"

///|
extern "js" fn ffi_ov_nk_vl_opts(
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
extern "js" fn ffi_ov_nk_vl_items(p : @ffi.Js) -> FixedArray[@ffi.Js] =
  #| (p) => (p && Array.isArray(p.items) ? p.items : [])

///|
extern "js" fn ffi_ov_nk_part(p : @ffi.Js, m : String, el : @ffi.Js) -> @ffi.Js =
  #| (p, m, el) => p[m](el)

///|
extern "js" fn ffi_ov_nk_vl_item(
  p : @ffi.Js,
  el : @ffi.Js,
  index : Int32,
) -> @ffi.Js =
  #| (p, element, index) => p.item({ element, index })

///|
extern "js" fn ffi_ov_nk_stack_opts(
  entries : FixedArray[@ffi.Js],
  screen : (@ffi.Js, @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (entries, screen) => ({
  #|   entries,
  #|   screen: (s, entry) => screen(s, entry.route),
  #| })

///|
extern "js" fn ffi_ov_nk_stack_entry(id : String, route : @ffi.Js) -> @ffi.Js =
  #| (id, route) => ({ id, route })

///|
extern "js" fn ffi_ov_nk_modal_opts(
  visible : Bool,
  transparent : Bool,
  animation_type : String,
  on_request_close : @ffi.Js,
) -> @ffi.Js =
  #| (visible, transparent, animationType, onRequestClose) => {
  #|   const o = { visible, transparent, animationType };
  #|   if (onRequestClose !== undefined) o.onRequestClose = onRequestClose;
  #|   return o;
  #| }

///|
extern "js" fn ffi_ov_nk_drawer_opts(
  open : Bool,
  drawer_width : Double,
  drawer_position : String,
  drawer_node : @ffi.Js,
) -> @ffi.Js =
  #| (open, drawerWidth, drawerPosition, drawer) => ({
  #|   open,
  #|   drawerWidth,
  #|   drawerPosition,
  #|   drawer,
  #| })

///|
extern "js" fn ffi_ov_nk_image_opts(
  uri : String,
  resize_mode : String,
) -> @ffi.Js =
  #| (uri, resizeMode) => ({ source: { uri }, resizeMode })

///|
/// Indices of rendered items in the native virtual list window.
///
/// - **Upstream**: `@effect/ui-native/kit/VirtualList`
pub fn NativeVirtualListParts::items(
  self : NativeVirtualListParts,
) -> Array[Int32] {
  let raw = ffi_ov_nk_vl_items(@ffi.js(self))
  Array::makei(raw.length(), fn(i) { @ffi.ffi_to_int32(raw[i]) })
}

///|
/// Decorate the native `<scroll>` list element for `virtual_list` (`parts.list`).
///
/// - **Upstream**: `@effect/ui-native/kit/VirtualList`
pub fn[Msg, R] NativeVirtualListParts::list(
  self : NativeVirtualListParts,
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_nk_part(@ffi.js(self), "list", @ffi.js(el)).cast()
}

///|
/// Decorate a rendered row `<view>` at `index`.
///
/// - **Upstream**: `@effect/ui-native/kit/VirtualList`
pub fn[Msg, R] NativeVirtualListParts::item(
  self : NativeVirtualListParts,
  el : @Ui.ViewBuilder[Msg, R],
  index : Int32,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_nk_vl_item(@ffi.js(self), @ffi.js(el), index).cast()
}

///|
/// Render a native `@effect/ui-native/kit/VirtualList` backed by `@Ui.VirtualProps`.
///
/// - **Upstream**: `@effect/ui-native/kit/VirtualList.VirtualList`
pub fn[Props, Msg, R] virtual_list(
  h : @Ui.ViewCtx[Props],
  props~ : @Ui.VirtualProps,
  on_scroll? : (@Ui.ScrolledEvent) -> Msg,
  view~ : (NativeVirtualListParts) -> @Ui.ViewNode[Msg, R],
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
  let opts = ffi_ov_nk_vl_opts(@ffi.js(props.to_raw()), on_sc, fn(p) {
    @ffi.js(view(p.cast()))
  })
  ffi_ov_nk_virtual_list(@ffi.js(h), opts).cast()
}

///|
/// Render a native navigation stack (`@effect/ui-native/kit/Stack.Stack`) from keyed screen entries `(id, entry)`.
///
/// - **Upstream**: `@effect/ui-native/kit/Stack.Stack`
pub fn[Props, Entry, Msg, R] stack(
  h : @Ui.ViewCtx[Props],
  entries~ : ArrayView[(String, Entry)],
  screen~ : (@Ui.ViewCtx[Unit], Entry) -> @Ui.ViewNode[Unit, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let arr = FixedArray::makei(entries.length(), fn(i) {
    ffi_ov_nk_stack_entry(entries[i].0, @ffi.js(entries[i].1))
  })
  let opts = ffi_ov_nk_stack_opts(arr, fn(s, v) {
    @ffi.js(screen(s.cast(), v.cast()))
  })
  ffi_ov_nk_stack(@ffi.js(h), opts).cast()
}

///|
/// Render a native modal overlay (`@effect/ui-native/kit/Modal.Modal`).
///
/// - **Upstream**: `@effect/ui-native/kit/Modal.Modal`
pub fn[Props, Msg, R] modal(
  h : @Ui.ViewCtx[Props],
  visible~ : Bool,
  transparent~ : Bool = false,
  animation_type~ : String = "none",
  on_request_close? : Msg,
) -> @Ui.ViewBuilder[Msg, R] {
  let opts = ffi_ov_nk_modal_opts(
    visible,
    transparent,
    animation_type,
    match on_request_close {
      Some(m) => @ffi.ffi_box_msg(@ffi.js(m))
      None => @ffi.ffi_undefined()
    },
  )
  ffi_ov_nk_modal(@ffi.js(h), opts).cast()
}

///|
/// Start a native safe-area container (`@effect/ui-native/kit/SafeArea.SafeArea`).
///
/// - **Upstream**: `@effect/ui-native/kit/SafeArea.SafeArea`
pub fn[Props, Msg, R] safe_area(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_nk_safe_area(@ffi.js(h)).cast()
}

///|
/// Render a native side drawer (`@effect/ui-native/kit/Drawer.Drawer`).
///
/// - **Upstream**: `@effect/ui-native/kit/Drawer.Drawer`
pub fn[Props, Msg, R] drawer(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  drawer_width~ : Double = 280.0,
  drawer_position~ : String = "left",
  drawer_content~ : @Ui.ViewNode[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let opts = ffi_ov_nk_drawer_opts(
    open,
    drawer_width,
    drawer_position,
    @ffi.js(drawer_content),
  )
  ffi_ov_nk_drawer(@ffi.js(h), opts).cast()
}

///|
/// Render a native image element (`@effect/ui-native/kit/Image.Image`).
///
/// - **Upstream**: `@effect/ui-native/kit/Image.Image`
pub fn[Props, Msg, R] image(
  h : @Ui.ViewCtx[Props],
  uri~ : String,
  resize_mode~ : String = "cover",
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_nk_image(@ffi.js(h), ffi_ov_nk_image_opts(uri, resize_mode)).cast()
}

///|
/// Start a native pull-to-refresh control (`@effect/ui-native/kit/RefreshControl.RefreshControl`).
///
/// - **Upstream**: `@effect/ui-native/kit/RefreshControl.RefreshControl`
pub fn[Props, Msg, R] refresh_control(
  h : @Ui.ViewCtx[Props],
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_nk_refresh_control(@ffi.js(h)).cast()
}

// ============================================================================
// 4. Device APIs (`BackHandler`, `Alert`, `Vibration`, `Keyboard`, `Linking`, `Appearance`, `Dimensions`)
// ============================================================================

///|
#module("@effect/ui-native/kit/BackHandler")
extern "js" fn ffi_ov_back_on_press(msg : @ffi.Js) -> @ffi.Js = "onPress"

///|
#module("@effect/ui-native/kit/Vibration")
extern "js" fn ffi_ov_vibrate(ms : Double) -> @ffi.Js = "vibrate"

///|
#module("@effect/ui-native/kit/Linking")
extern "js" fn ffi_ov_open_url(url : String) -> @ffi.Js = "openURL"

///|
#module("effect/Effect")
extern "js" fn ffi_ov_eff_promise(thunk : () -> @ffi.Js) -> @ffi.Js = "promise"

///|
#module("effect/Effect")
extern "js" fn ffi_ov_eff_flat_map(
  eff : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "flatMap"

///|
extern "js" fn ffi_ov_import_kit_prop(
  subpath : String,
  prop : String,
) -> @ffi.Js =
  #| (subpath, prop) => import(`@effect/ui-native/kit/${subpath}`).then((m) => m[prop])

///|
fn load_kit_effect(subpath : String, prop : String) -> @ffi.Js {
  ffi_ov_eff_flat_map(
    ffi_ov_eff_promise(fn() { ffi_ov_import_kit_prop(subpath, prop) }),
    fn(eff) { eff },
  )
}

///|
/// Subscribe to Android hardware Back presses, dispatching `msg` (`BackHandler.onPress`).
///
/// - **Upstream**: `@effect/ui-native/kit/BackHandler.onPress`
pub fn[Msg, R] on_back_press(msg : Msg) -> @Ui.SubItem[Msg, R] {
  ffi_ov_back_on_press(@ffi.ffi_box_msg(@ffi.js(msg))).cast()
}

///|
/// Dismiss the on-screen software keyboard (`Keyboard.dismiss`).
///
/// - **Upstream**: `@effect/ui-native/kit/Keyboard.dismiss`
pub fn[E, R] dismiss_keyboard() -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(load_kit_effect("Keyboard", "dismiss"))
}

///|
/// Trigger a device vibration for `duration_ms` milliseconds (`Vibration.vibrate`).
///
/// - **Upstream**: `@effect/ui-native/kit/Vibration.vibrate`
pub fn[E, R] device_vibrate(
  duration_ms~ : Double = 400.0,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ov_vibrate(duration_ms))
}

///|
/// Ask the OS to open an external URL (`Linking.openURL`).
///
/// - **Upstream**: `@effect/ui-native/kit/Linking.openURL`
pub fn[E, R] open_url(url : String) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ov_open_url(url))
}

///|
/// Read the device's current color scheme (`"light"` or `"dark"`) (`Appearance.get`).
///
/// - **Upstream**: `@effect/ui-native/kit/Appearance.get`
pub fn[E, R] get_color_scheme() -> @Effect.Effect[String, E, R] {
  @Effect.unsafe_from_js(load_kit_effect("Appearance", "get"))
}

///|
/// Read the current foreground/background app state (`AppState.get`).
///
/// - **Upstream**: `@effect/ui-native/kit/AppState.get`
pub fn[E, R] get_app_state() -> @Effect.Effect[String, E, R] {
  @Effect.unsafe_from_js(load_kit_effect("AppState", "get"))
}

///|
/// Read the current window width & height in points (`Dimensions.get`).
///
/// - **Upstream**: `@effect/ui-native/kit/Dimensions.get`
pub fn[E, R] get_window_size() -> @Effect.Effect[(Double, Double), E, R] {
  @Effect.unsafe_from_js(
    @ffi.ffi_map(load_kit_effect("Dimensions", "get"), fn(d) {
      @ffi.js((ffi_ov_dim_w(d), ffi_ov_dim_h(d)))
    }),
  )
}

///|
extern "js" fn ffi_ov_dim_w(d : @ffi.Js) -> Double =
  #| (d) => Number(d && d.window ? d.window.width : 0)

///|
extern "js" fn ffi_ov_dim_h(d : @ffi.Js) -> Double =
  #| (d) => Number(d && d.window ? d.window.height : 0)

// ============================================================================
// 10. Subscription Handlers, CSS / Color / Intent Constructors & Controls
// ============================================================================

///|
/// Build a native kit subscription `Handler` that always dispatches `msg`.
///
/// - **Extension**: Typed `Handler` constructor for constant message dispatch.
pub fn[Msg] Handler::from_msg(msg : Msg) -> Handler {
  @ffi.ffi_box_msg(@ffi.js(msg)).cast()
}

///|
/// Build a native kit subscription `Handler` from a payload-to-message function.
///
/// - **Extension**: Typed `Handler` constructor for payload-driven dispatch.
pub fn[Payload, Msg] Handler::from_fn(f : (Payload) -> Msg?) -> Handler {
  @ffi.js(fn(raw : @ffi.Js) -> @ffi.Js {
    match f(raw.cast()) {
      Some(m) => @ffi.ffi_box_msg(@ffi.js(m))
      None => @ffi.ffi_undefined()
    }
  }).cast()
}

///|
/// Build an `AppStateMessage` for `app_state_on_memory_warning`.
///
/// - **Extension**: Typed `AppStateMessage` constructor.
pub fn[Msg] AppStateMessage::from_msg(msg : Msg) -> AppStateMessage {
  @ffi.ffi_box_msg(@ffi.js(msg)).cast()
}

///|
/// Construct a `CssImage` input from a CSS gradient string (e.g. `"linear-gradient(#f00, #00f)"`).
///
/// - **Extension**: Typed string constructor for `css_background_image`.
pub fn CssImage::from_string(css : String) -> CssImage {
  @ffi.js(css).cast()
}

///|
/// Construct a `CssShadow` input from a CSS `box-shadow` string.
///
/// - **Extension**: Typed string constructor for `css_box_shadow`.
pub fn CssShadow::from_string(css : String) -> CssShadow {
  @ffi.js(css).cast()
}

///|
/// Construct a `Color` input from a CSS colour string (e.g. `"#007aff"` or `"rgba(0,0,0,0.5)"`).
///
/// - **Extension**: Typed string constructor for `css_color`.
pub fn Color::from_string(css : String) -> Color {
  @ffi.js(css).cast()
}

///|
/// Construct a `CssFilter` input from a CSS `filter` string (e.g. `"blur(4px)"`).
///
/// - **Extension**: Typed string constructor for `css_filter`.
pub fn CssFilter::from_string(css : String) -> CssFilter {
  @ffi.js(css).cast()
}

///|
extern "js" fn ffi_ov_dynamic_color(
  light : String,
  dark : String,
  android : @ffi.Js,
  hc_light : @ffi.Js,
  hc_dark : @ffi.Js,
) -> @ffi.Js =
  #| (light, dark, android, highContrastLight, highContrastDark) => {
  #|   const out = { light, dark };
  #|   if (android !== undefined) out.android = android;
  #|   if (highContrastLight !== undefined) out.highContrastLight = highContrastLight;
  #|   if (highContrastDark !== undefined) out.highContrastDark = highContrastDark;
  #|   return out;
  #| }

///|
/// Build a `Dynamic` iOS light/dark colour specification for `platform_color_dynamic`.
///
/// - **Extension**: Typed `Dynamic` constructor over `PlatformColor.Dynamic`.
pub fn Dynamic::make(
  light~ : String,
  dark~ : String,
  android? : String,
  high_contrast_light? : String,
  high_contrast_dark? : String,
) -> Dynamic {
  ffi_ov_dynamic_color(
    light,
    dark,
    match android {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    match high_contrast_light {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    match high_contrast_dark {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
extern "js" fn ffi_ov_intent_extra(key : String, value : @ffi.Js) -> @ffi.Js =
  #| (key, value) => ({ key, value })

///|
/// Build an Android intent `Extra` key/value pair for `linking_send_intent`.
///
/// - **Extension**: Typed `Extra` constructor over `Linking.Extra`.
pub fn Extra::make(key~ : String, value~ : String) -> Extra {
  ffi_ov_intent_extra(key, @ffi.js(value)).cast()
}

///|
/// Convert an `AnimTransition` into a `Transition` for `animation_set`, `animation_style`, and `StackTransitionOptionsHandle::make`.
///
/// - **Extension**: Typed bridge from `AnimTransition` to `Transition`.
pub fn Transition::from_anim(t : AnimTransition) -> Transition {
  @ffi.js(t).cast()
}

///|
#module("@effect/ui-native/kit/ActivityIndicator")
extern "js" fn ffi_ov_nk_activity_indicator(
  h : @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "ActivityIndicator"

///|
extern "js" fn ffi_ov_nk_activity_opts(
  animating : Bool,
  color : @ffi.Js,
  size : @ffi.Js,
  hides_when_stopped : Bool,
) -> @ffi.Js =
  #| (animating, color, size, hidesWhenStopped) => {
  #|   const props = { animating, hidesWhenStopped };
  #|   if (color !== undefined) props.color = color;
  #|   if (size !== undefined) props.size = size;
  #|   return { props };
  #| }

///|
/// Render a native activity spinner (`@effect/ui-native/kit/ActivityIndicator.ActivityIndicator`).
///
/// - **Upstream**: `@effect/ui-native/kit/ActivityIndicator.ActivityIndicator`
pub fn[Props, Msg, R] activity_indicator(
  h : @Ui.ViewCtx[Props],
  animating~ : Bool = true,
  color? : String,
  size? : String,
  hides_when_stopped~ : Bool = true,
) -> @Ui.ViewBuilder[Msg, R] {
  ffi_ov_nk_activity_indicator(
    @ffi.js(h),
    ffi_ov_nk_activity_opts(
      animating,
      match color {
        Some(c) => @ffi.js(c)
        None => @ffi.ffi_undefined()
      },
      match size {
        Some(s) => @ffi.js(s)
        None => @ffi.ffi_undefined()
      },
      hides_when_stopped,
    ),
  ).cast()
}

///|
#module("@effect/ui-native/kit/Switch")
extern "js" fn ffi_ov_nk_switch(h : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "Switch"

///|
extern "js" fn ffi_ov_nk_switch_opts(
  checked : Bool,
  disabled : Bool,
  thumb_color : @ffi.Js,
  ios_bg : @ffi.Js,
  on_toggle : @ffi.Js,
) -> @ffi.Js =
  #| (checked, disabled, thumbColor, iosBackgroundColor, onToggle) => {
  #|   const props = { checked, disabled };
  #|   if (thumbColor !== undefined) props.thumbColor = thumbColor;
  #|   if (iosBackgroundColor !== undefined) props.iosBackgroundColor = iosBackgroundColor;
  #|   const opts = { props };
  #|   if (onToggle !== undefined) opts.onToggle = onToggle;
  #|   return opts;
  #| }

///|
extern "js" fn ffi_ov_switch_checked(ev : @ffi.Js) -> Bool =
  #| (ev) => Boolean(ev && ev.checked)

///|
/// Render a controlled native toggle switch (`@effect/ui-native/kit/Switch.Switch`).
///
/// - **Upstream**: `@effect/ui-native/kit/Switch.Switch`
pub fn[Props, Msg, R] switch_(
  h : @Ui.ViewCtx[Props],
  checked~ : Bool,
  disabled~ : Bool = false,
  on_toggle? : (Bool) -> Msg?,
  thumb_color? : String,
  ios_background_color? : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let toggle_fn = match on_toggle {
    Some(f) =>
      @ffi.js(fn(ev : @ffi.Js) -> @ffi.Js {
        match f(ffi_ov_switch_checked(ev)) {
          Some(m) => @ffi.ffi_box_msg(@ffi.js(m))
          None => @ffi.ffi_undefined()
        }
      })
    None => @ffi.ffi_undefined()
  }
  ffi_ov_nk_switch(
    @ffi.js(h),
    ffi_ov_nk_switch_opts(
      checked,
      disabled,
      match thumb_color {
        Some(c) => @ffi.js(c)
        None => @ffi.ffi_undefined()
      },
      match ios_background_color {
        Some(c) => @ffi.js(c)
        None => @ffi.ffi_undefined()
      },
      toggle_fn,
    ),
  ).cast()
}
