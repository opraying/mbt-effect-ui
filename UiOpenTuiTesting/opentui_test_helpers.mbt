/// - **Overlay**: raii-async — Typed OpenTUI testing layer and character-frame / key simulation helpers over @effect/ui-opentui/testing.

///|
/// Mount a typed OpenTUI component on OpenTUI's native test renderer for the current `Scope`.
/// The component must already have every service it requires provided (`NoEnv`): discharge
/// them with `UiComp::provide` / `provide_some` first, so a missing service is a compile error.
///
/// - **Extension**: Typed OpenTUI test mount wrapper delegating to `open_tui_test_mount`.
pub fn[Props, Model, Msg, E, R : @Effect.HasScope] opentui_test_mount_typed(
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
pub fn[E, RIn] opentui_test_layer(
  width~ : Int32 = 80,
  height~ : Int32 = 24,
) -> @Effect.Layer[OpenTuiTestProvided, E, RIn] {
  open_tui_test_layer(
    options=ffi_ot_test_opts(width.to_double(), height.to_double()).cast(),
  )
}
