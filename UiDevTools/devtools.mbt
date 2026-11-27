/// - **Overlay**: builder-values — Typed DevTools Inspector diffing, headless logger layer, and loopback server URL helpers.

///|
/// Compute structural differences between two `Json` values (typically component Models).
///
/// - **Extension**: Json-backed model diff wrapper delegating to `inspector_diff`.
pub fn diff_models(before : Json, after : Json) -> Array[Change] {
  inspector_diff(
    Some(ffi_parse_mbt_json(before.stringify()).cast()),
    Some(ffi_parse_mbt_json(after.stringify()).cast()),
  )
}

///|
extern "js" fn ffi_parse_mbt_json(s : String) -> @ffi.Js =
  #| (s) => JSON.parse(s)

///|
/// Construct the default loopback DevTools server URL Effect (`http://127.0.0.1:4774`).
///
/// - **Extension**: Typed loopback URL helper delegating to `dev_tools_server_url`.
pub fn[E, R] server_url(port~ : Int32 = 4774) -> @Effect.Effect[String, E, R] {
  dev_tools_server_url(port=port.to_double())
}
