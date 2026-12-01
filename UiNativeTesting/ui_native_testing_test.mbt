///|
async test "UiNativeTesting TestDevice simulates platform color scheme, dimensions, and app state" {
  let prog : @Effect.Effect[
    (String, String, Double, Double),
    Error,
    @UiNativeTesting.TestDeviceProvided,
  ] = @Effect.gen(g => {
    let dev = @UiNativeTesting.test_device().bind(g)
    dev.set_color_scheme("dark")
    dev.set_app_state("background")
    dev.resize_window(width=430.0, height=932.0, scale=3.0)
    let scheme = @UiNativeKit.get_color_scheme().bind(g)
    let app_st = @UiNativeKit.get_app_state().bind(g)
    let (w, h) = @UiNativeKit.get_window_size().bind(g)
    @UiNativeKit.device_vibrate(duration_ms=100.0).bind(g)
    assert_true(dev.log_len() > 0)
    (scheme, app_st, w, h)
  })
  let (scheme, app_st, w, h) = @Async.wait(
    prog.provide_layer(@UiNativeTesting.android_layer()),
  )
  assert_eq(scheme, "dark")
  assert_eq(app_st, "background")
  assert_eq(w, 430.0)
  assert_eq(h, 932.0)

  let _ios : @Effect.Layer[
    @UiNativeTesting.TestDeviceProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiNativeTesting.layer_for(@UiNativeTesting.NativePlatform::Ios)
  let _ios2 : @Effect.Layer[
    @UiNativeTesting.TestDeviceProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiNativeTesting.ios_layer()
}
