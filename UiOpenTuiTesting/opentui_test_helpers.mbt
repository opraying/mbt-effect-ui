/// - **Overlay**: raii-async — Typed OpenTUI testing layer and character-frame / key simulation helpers over @effect/ui-opentui/testing.

///|
/// Mount a typed OpenTUI component on OpenTUI's native test renderer for the current `Scope`.
/// The component must already have every service it requires provided (`NoEnv`): discharge
/// them with `UiComp::provide` / `provide_some` first, so a missing service is a compile error.
///
/// - **Extension**: Typed OpenTUI test mount wrapper delegating to `open_tui_test_mount`.
pub fn[Props, Model, Msg, E, R : @Effect.HasScope] mount(
  component : @Ui.UiComp[Props, Model, Msg, @Effect.NoEnv],
  props : Props,
  width~ : Int32 = 80,
  height~ : Int32 = 24,
) -> @Effect.Effect[MountedApp, E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  let eff : @Effect.Effect[MountedApp, E, R] = open_tui_test_mount(
    @ffi.js(component).cast(),
    @ffi.js(props).cast(),
    options=ffi_ot_test_opts(width.to_double(), height.to_double()).cast(),
  )
  eff
}

///|
extern "js" fn ffi_ot_test_opts(w : Double, h : Double) -> @ffi.Js =
  #| (width, height) => ({ width, height })

///|
/// Provide the native OpenTUI test layer (`OpenTuiTest.layer`) using explicit viewport size.
///
/// - **Extension**: Viewport-configured OpenTUI test layer delegating to `open_tui_test_layer`.
pub fn[E, RIn] layer(
  width~ : Int32 = 80,
  height~ : Int32 = 24,
) -> @Effect.Layer[OpenTuiTestProvided, E, RIn] {
  open_tui_test_layer(
    options=ffi_ot_test_opts(width.to_double(), height.to_double()).cast(),
  )
}

// ============================================================================
// OpenTuiPlayCursor — Terminal Play Cursor (`@effect/ui-opentui/testing/OpenTuiPlay`)
// ============================================================================

///|
/// Typed terminal Play cursor over `@effect/ui-opentui/testing/OpenTuiPlay`.
#external
pub type OpenTuiPlayCursor

///|
#module("@effect/ui-opentui/testing/OpenTuiPlay")
extern "js" fn ffi_ot_play_make(comp : @ffi.Js, props : @ffi.Js) -> @ffi.Js = "make"

///|
#module("@effect/ui-opentui/testing/OpenTuiPlay")
extern "js" fn ffi_ot_play_from_case(c : @ffi.Js) -> @ffi.Js = "fromCase"

///|
extern "js" fn ffi_ot_play_click(p : @ffi.Js, target : @ffi.Js) -> @ffi.Js =
  #| (p, t) => p.click(t)

///|
extern "js" fn ffi_ot_play_press_key(p : @ffi.Js, key : String) -> @ffi.Js =
  #| (p, k) => p.pressKey(k)

///|
extern "js" fn ffi_ot_play_type(p : @ffi.Js, text : String) -> @ffi.Js =
  #| (p, t) => p.type(t)

///|
extern "js" fn ffi_ot_play_paste(p : @ffi.Js, text : String) -> @ffi.Js =
  #| (p, t) => p.paste(t)

///|
extern "js" fn ffi_ot_play_resize(
  p : @ffi.Js,
  width : Int32,
  height : Int32,
) -> @ffi.Js =
  #| (p, w, h) => p.resize(w, h)

///|
extern "js" fn ffi_ot_play_scroll(
  p : @ffi.Js,
  loc : @ffi.Js,
  dir : String,
  delta : Int32,
) -> @ffi.Js =
  #| (p, loc, dir, delta) => p.scroll(loc, dir, delta)

///|
extern "js" fn ffi_ot_play_select(
  p : @ffi.Js,
  loc : @ffi.Js,
  index : Int32,
) -> @ffi.Js =
  #| (p, loc, idx) => p.select(loc, idx)

///|
extern "js" fn ffi_ot_play_expect_text(
  p : @ffi.Js,
  loc : @ffi.Js,
  expected : String,
) -> @ffi.Js =
  #| (p, loc, expected) => p.expect(loc).toHaveText(expected)

///|
extern "js" fn ffi_ot_play_expect_value(
  p : @ffi.Js,
  loc : @ffi.Js,
  expected : String,
) -> @ffi.Js =
  #| (p, loc, expected) => p.expect(loc).toHaveValue(expected)

///|
extern "js" fn ffi_ot_play_expect_selected(
  p : @ffi.Js,
  loc : @ffi.Js,
  idx : Int32,
) -> @ffi.Js =
  #| (p, loc, idx) => p.expect(loc).toHaveSelectedIndex(idx)

///|
extern "js" fn ffi_ot_play_expect_focused(
  p : @ffi.Js,
  loc : @ffi.Js,
  focused : Bool,
) -> @ffi.Js =
  #| (p, loc, f) => p.expect(loc).toBeFocused(f)

///|
/// Mount an OpenTUI component on `TestHost` and return a terminal `OpenTuiPlayCursor` (`OpenTuiPlay.make`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.make`
pub fn[Props, Model, Msg, E, R : @Effect.HasScope + @UiTesting.HasTestHost] OpenTuiPlayCursor::make(
  comp : @Ui.UiComp[Props, Model, Msg, @Effect.NoEnv],
  props : Props,
) -> @Effect.Effect[OpenTuiPlayCursor, E, R] {
  let _cap_scope : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap_scope)
  let _cap_host : (R) -> @Effect.Provided[@UiTesting.TestHost] = @UiTesting.HasTestHost::test_host_cap
  ignore(_cap_host)
  @Effect.unsafe_from_js(ffi_ot_play_make(@ffi.js(comp), @ffi.js(props)))
}

///|
/// Mount a `UiCase` on `TestHost` and return a terminal `OpenTuiPlayCursor` (`OpenTuiPlay.fromCase`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.fromCase`
pub fn[Props, Model, Msg, E, R : @Effect.HasScope + @UiTesting.HasTestHost] OpenTuiPlayCursor::from_case(
  case_ : @UiTesting.UiCase[Props, Model, Msg],
) -> @Effect.Effect[OpenTuiPlayCursor, E, R] {
  let _cap_scope : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap_scope)
  let _cap_host : (R) -> @Effect.Provided[@UiTesting.TestHost] = @UiTesting.HasTestHost::test_host_cap
  ignore(_cap_host)
  @Effect.unsafe_from_js(ffi_ot_play_from_case(@ffi.js(case_)))
}

///|
/// Click the element matched by `loc` (`OpenTuiPlay.click`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.OpenTuiPlay.click`
pub fn[E, R] OpenTuiPlayCursor::click(
  self : OpenTuiPlayCursor,
  loc : @UiTesting.Locator,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ot_play_click(@ffi.js(self), @ffi.js(loc)))
}

///|
/// Press a named terminal key (`"a"`, `"return"`, `"down"`, etc.) (`OpenTuiPlay.pressKey`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.OpenTuiPlay.pressKey`
pub fn[E, R] OpenTuiPlayCursor::press_key(
  self : OpenTuiPlayCursor,
  key : String,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ot_play_press_key(@ffi.js(self), key))
}

///|
/// Type `text` into the currently focused terminal input (`OpenTuiPlay.type`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.OpenTuiPlay.type`
pub fn[E, R] OpenTuiPlayCursor::type_text(
  self : OpenTuiPlayCursor,
  text : String,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ot_play_type(@ffi.js(self), text))
}

///|
/// Paste `text` to global/focused paste handlers (`OpenTuiPlay.paste`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.OpenTuiPlay.paste`
pub fn[E, R] OpenTuiPlayCursor::paste(
  self : OpenTuiPlayCursor,
  text : String,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ot_play_paste(@ffi.js(self), text))
}

///|
/// Resize the virtual terminal to `width` x `height` cells (`OpenTuiPlay.resize`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.OpenTuiPlay.resize`
pub fn[E, R] OpenTuiPlayCursor::resize(
  self : OpenTuiPlayCursor,
  width : Int32,
  height : Int32,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ot_play_resize(@ffi.js(self), width, height))
}

///|
/// Scroll `loc` in `direction` (`"up"`, `"down"`, `"left"`, `"right"`) by `delta` (`OpenTuiPlay.scroll`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.OpenTuiPlay.scroll`
pub fn[E, R] OpenTuiPlayCursor::scroll(
  self : OpenTuiPlayCursor,
  loc : @UiTesting.Locator,
  direction : String,
  delta~ : Int32 = 1,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(
    ffi_ot_play_scroll(@ffi.js(self), @ffi.js(loc), direction, delta),
  )
}

///|
/// Select the option at `index` in `loc` (`OpenTuiPlay.select`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.OpenTuiPlay.select`
pub fn[E, R] OpenTuiPlayCursor::select(
  self : OpenTuiPlayCursor,
  loc : @UiTesting.Locator,
  index : Int32,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_ot_play_select(@ffi.js(self), @ffi.js(loc), index))
}

///|
/// Assert the text content of `loc` (`play.expect(loc).toHaveText`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.Expect.toHaveText`
pub fn[E, R] OpenTuiPlayCursor::expect_text(
  self : OpenTuiPlayCursor,
  loc : @UiTesting.Locator,
  expected : String,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(
    ffi_ot_play_expect_text(@ffi.js(self), @ffi.js(loc), expected),
  )
}

///|
/// Assert the value of a terminal input/textarea matched by `loc` (`play.expect(loc).toHaveValue`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.Expect.toHaveValue`
pub fn[E, R] OpenTuiPlayCursor::expect_value(
  self : OpenTuiPlayCursor,
  loc : @UiTesting.Locator,
  expected : String,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(
    ffi_ot_play_expect_value(@ffi.js(self), @ffi.js(loc), expected),
  )
}

///|
/// Assert the selected option index of `loc` (`play.expect(loc).toHaveSelectedIndex`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.Expect.toHaveSelectedIndex`
pub fn[E, R] OpenTuiPlayCursor::expect_selected_index(
  self : OpenTuiPlayCursor,
  loc : @UiTesting.Locator,
  index : Int32,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(
    ffi_ot_play_expect_selected(@ffi.js(self), @ffi.js(loc), index),
  )
}

///|
/// Assert whether `loc` currently has terminal focus (`play.expect(loc).toBeFocused`).
///
/// - **Upstream**: `@effect/ui-opentui/testing/OpenTuiPlay.Expect.toBeFocused`
pub fn[E, R] OpenTuiPlayCursor::expect_focused(
  self : OpenTuiPlayCursor,
  loc : @UiTesting.Locator,
  focused~ : Bool = true,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(
    ffi_ot_play_expect_focused(@ffi.js(self), @ffi.js(loc), focused),
  )
}
