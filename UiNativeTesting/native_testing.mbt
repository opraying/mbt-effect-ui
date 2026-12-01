/// - **Overlay**: raii-async — Typed TestDevice platform layer and fake device helpers over @effect/ui-native/testing/TestDevice.

///|
/// Target mobile platform simulated by `TestDevice` (`"android"` or `"ios"`).
#derive(Eq, Debug)
pub(all) enum NativePlatform {
  Android
  Ios
}

///|
pub impl Show for NativePlatform with fn output(self, logger) {
  let s = match self {
    Android => "android"
    Ios => "ios"
  }
  logger.write_string(s)
}

///|
fn NativePlatform::as_str(self : NativePlatform) -> String {
  match self {
    Android => "android"
    Ios => "ios"
  }
}

///|
/// Provide a fake `TestDevice` + `@UiNative.Device` + `@UiNative.Host` Layer for `platform`.
///
/// - **Extension**: Enum-typed platform wrapper over `@effect/ui-native/testing/TestDevice.layer`.
pub fn[E, RIn] layer_for(
  platform : NativePlatform,
) -> @Effect.Layer[TestDeviceProvided, E, RIn] {
  layer(platform.as_str())
}

///|
/// Provide a fake Android `TestDevice` Layer (`TestDevice.layer("android")`).
///
/// - **Extension**: Android convenience wrapper over `@effect/ui-native/testing/TestDevice.layer`.
pub fn[E, RIn] android_layer() -> @Effect.Layer[TestDeviceProvided, E, RIn] {
  layer("android")
}

///|
/// Provide a fake iOS `TestDevice` Layer (`TestDevice.layer("ios")`).
///
/// - **Extension**: iOS convenience wrapper over `@effect/ui-native/testing/TestDevice.layer`.
pub fn[E, RIn] ios_layer() -> @Effect.Layer[TestDeviceProvided, E, RIn] {
  layer("ios")
}

///|
/// Resize the fake device's window (and screen) to `(width, height)` points.
///
/// - **Extension**: Window-only convenience wrapper over `TestDevice::resize`.
pub fn TestDevice::resize_window(
  self : TestDevice,
  width~ : Double,
  height~ : Double,
  scale? : Double,
) -> Unit {
  self.resize(width~, height~, scale?, None)
}

///|
/// Return the number of recorded device log entries (`device.log().length`).
///
/// - **Extension**: Log entry count accessor over `TestDevice::log`.
pub fn TestDevice::log_len(self : TestDevice) -> Int32 {
  self.log().length()
}
