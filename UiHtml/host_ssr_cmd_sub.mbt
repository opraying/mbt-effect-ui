/// - **Overlay**: raii-async — Browser mounting by DOM id, SSR server rendering, hydration, and cancellable file reads over @effect/ui/html.

///|
/// Typed SSR render output including serialized HTML, hydration state, and document head attributes.
#external
pub type SsrResult[Model]

///|
/// Return the rendered HTML body markup produced by SSR.
///
/// - **Extension**: Typed `SsrResult` accessor over `@effect/ui/html/HtmlServer.Rendered`.
pub fn[Model] SsrResult::html(self : SsrResult[Model]) -> String {
  ffi_ssr_str(@ffi.js(self), "html")
}

///|
/// A failed component instance recorded during server-side rendering (`Renderer.ServerFailure`).
#derive(Eq, Debug)
pub(all) struct SsrFailure {
  path : String
  phase : String
  message : String
}

///|
/// Return the failed component instances recorded during SSR (`Rendered.failures`).
///
/// - **Extension**: Typed `SsrResult` failure list accessor over `@effect/ui/html/HtmlServer.Rendered.failures`.
pub fn[Model] SsrResult::failures(self : SsrResult[Model]) -> Array[SsrFailure] {
  let raw = ffi_ssr_prop(@ffi.js(self), "failures")
  let len = @ffi.ffi_to_int32(ffi_arr_len_raw(raw))
  let out : Array[SsrFailure] = []
  for i = 0; i < len; i = i + 1 {
    let item = ffi_arr_at(raw, i)
    out.push({
      path: ffi_ssr_str(item, "path"),
      phase: ffi_ssr_str(item, "in"),
      message: ffi_ssr_failure_msg(item),
    })
  }
  out
}

///|
/// Return `true` when SSR recorded one or more component failures.
///
/// - **Extension**: Convenience predicate over `SsrResult::failures`.
pub fn[Model] SsrResult::has_failures(self : SsrResult[Model]) -> Bool {
  @ffi.ffi_to_int32(ffi_arr_len_raw(ffi_ssr_prop(@ffi.js(self), "failures"))) >
  0
}

///|
extern "js" fn ffi_arr_len_raw(a : @ffi.Js) -> @ffi.Js =
  #| (a) => (Array.isArray(a) ? a.length : 0)

///|
extern "js" fn ffi_arr_at(a : @ffi.Js, i : Int32) -> @ffi.Js =
  #| (a, i) => a[i]

///|
extern "js" fn ffi_ssr_failure_msg(item : @ffi.Js) -> String =
  #| (item) => String(item && item.cause != null ? item.cause : "")

///|
/// Return the rendered `<head>` markup produced by SSR.
///
/// - **Extension**: Typed `SsrResult` accessor over `@effect/ui/html/HtmlServer.Rendered`.
pub fn[Model] SsrResult::head(self : SsrResult[Model]) -> String {
  ffi_ssr_str(@ffi.js(self), "head")
}

///|
/// Return the server `Model` decoded during SSR, if the root succeeded.
///
/// - **Extension**: Typed `SsrResult` accessor over `@effect/ui/html/HtmlServer.Rendered`.
pub fn[Model] SsrResult::model(self : SsrResult[Model]) -> Model? {
  let raw = ffi_ssr_prop(@ffi.js(self), "model")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Serialize the SSR state payload safely for embedding inside `<script type="application/json">`.
///
/// - **Extension**: State serializer helper delegating to `@effect/ui/html/HtmlServer.serializeState`.
pub fn[Model] SsrResult::serialize_state(self : SsrResult[Model]) -> String {
  ffi_serialize_state_raw(ffi_ssr_prop(@ffi.js(self), "state"))
}

///|
/// Return the raw dehydrated `UiHtmlState` handle produced by SSR.
///
/// - **Extension**: Typed `SsrResult` state accessor for `html_hydrate_hydrate` and `serialize_state`.
pub fn[Model] SsrResult::state(self : SsrResult[Model]) -> UiHtmlState {
  ffi_ssr_prop(@ffi.js(self), "state").cast()
}

///|
/// Serialize a raw `UiHtmlState` safely for embedding inside `<script type="application/json">`.
///
/// - **Extension**: Top-level state serializer wrapping `@effect/ui/html/HtmlServer.serializeState`.
pub fn serialize_state(state : UiHtmlState) -> String {
  ffi_serialize_state_raw(@ffi.js(state))
}

///|
#module("effect/ui/html/HtmlServer")
extern "js" fn ffi_serialize_state_raw(state : @ffi.Js) -> String = "serializeState"

///|
extern "js" fn ffi_ssr_str(r : @ffi.Js, key : String) -> String =
  #| (r, k) => String(r[k] ?? "")

///|
extern "js" fn ffi_ssr_prop(r : @ffi.Js, key : String) -> @ffi.Js =
  #| (r, k) => r[k]

///|
/// Render a typed `UiComp` with `props` to `SsrResult[Model]` (`HtmlServer.renderToHtml`).
///
/// - **Extension**: Typed SSR renderer wrapper delegating to `html_server_render_to_html`.
pub fn[Props, Model, Msg, R, E] render_to_html(
  component : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
  key? : String,
  is_static~ : Bool = false,
) -> @Effect.Effect[SsrResult[Model], E, R] {
  let eff : @Effect.Effect[Rendered, E, R] = match key {
    Some(k) =>
      html_server_render_to_html(
        @ffi.js(component).cast(),
        @ffi.js(props).cast(),
        key=k,
        static_=is_static,
      )
    None =>
      html_server_render_to_html(
        @ffi.js(component).cast(),
        @ffi.js(props).cast(),
        static_=is_static,
      )
  }
  @ffi.js(eff).cast()
}

///|
/// Fill a complete HTML template containing `<!--app-html-->`, `</head>`, and `</body>`.
///
/// - **Extension**: HTML template wrapper delegating to `html_server_document`.
pub fn[Model] SsrResult::format_document(
  self : SsrResult[Model],
  template : String,
) -> String {
  html_server_document(template, @ffi.js(self).cast())
}

///|
/// Mount a typed `UiComp` directly into a `DomElement` container for the lifetime of the current `Scope`.
/// The component must already have every service it requires provided (`NoEnv`): discharge
/// them with `UiComp::provide` / `provide_some` first, so a missing service is a compile error.
///
/// - **Extension**: Scoped DOM mount helper delegating to `browser_host_mount_effect`.
pub fn[Props, Model, Msg, R : @Effect.HasScope, E] mount_in_element(
  component : @Ui.UiComp[Props, Model, Msg, @Effect.NoEnv],
  props : Props,
  container : DomElement,
) -> @Effect.Effect[Unit, E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  let raw_eff : @Effect.Effect[Root, E, R] = browser_host_mount_effect(
    @ffi.js(component).cast(),
    @ffi.js(props).cast(),
    @ffi.js(container).cast(),
  )
  @ffi.js(raw_eff).cast()
}

///|
/// Errors raised when mounting or hydrating an HTML component by DOM id.
pub(all) suberror UiHtmlMountError {
  ElementNotFound(element_id~ : String)
  InvalidHydrationJson(reason~ : String)
}

///|
pub impl Show for UiHtmlMountError with fn output(self, logger) {
  match self {
    ElementNotFound(element_id~) =>
      logger.write_string("ElementNotFound(#" + element_id + ")")
    InvalidHydrationJson(reason~) =>
      logger.write_string("InvalidHydrationJson: " + reason)
  }
}

///|
fn[R] fail_layer(err : Error) -> @Effect.Layer[@Effect.NoEnv, Error, R] {
  @ffi.ffi_layer_unwrap(@ffi.ffi_fail(@ffi.js(err))).cast()
}

///|
/// Look up a DOM container element by `id` in `document` and mount `component` into it as a scoped `Layer`.
/// Fails the Layer cleanly with `UiHtmlMountError::ElementNotFound` instead of aborting when missing.
///
/// - **Extension**: Safe browser mount helper without `opraying/js` dependency.
pub fn[Props, Model, Msg, R] mount_by_id(
  document : DomDocument,
  element_id : String,
  component : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
) -> @Effect.Layer[@Effect.NoEnv, Error, R] {
  match document.get_element_by_id(element_id) {
    Some(container) => {
      let layer : @Effect.Layer[@Effect.NoEnv, Error, R] = browser_host_mount(
        @ffi.js(component).cast(),
        @ffi.js(props).cast(),
        @ffi.js(container).cast(),
      )
      layer.decode_error_to_upstream()
    }
    None => fail_layer(ElementNotFound(element_id~))
  }
}

///|
/// Hydrate a server-rendered container identified by `id` using parsed SSR JSON state.
/// Fails the Layer cleanly with `UiHtmlMountError` when the element is absent or `state_json` is invalid JSON.
///
/// - **Extension**: Safe hydrate container helper delegating to `html_hydrate_hydrate`.
pub fn[Props, Model, Msg, R] hydrate_by_id(
  document : DomDocument,
  element_id : String,
  component : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
  state_json : String,
) -> @Effect.Layer[@Effect.NoEnv, Error, R] {
  match document.get_element_by_id(element_id) {
    None => fail_layer(ElementNotFound(element_id~))
    Some(container) => {
      let parsed = @ffi.ffi_parse_json_safe(state_json)
      if ffi_parse_ok(parsed) {
        let layer : @Effect.Layer[@Effect.NoEnv, Error, R] = html_hydrate_hydrate(
          @ffi.js(component).cast(),
          @ffi.js(props).cast(),
          @ffi.js(container).cast(),
          ffi_parse_value(parsed).cast(),
        )
        layer.decode_error_to_upstream()
      } else {
        fail_layer(InvalidHydrationJson(reason=ffi_parse_err(parsed)))
      }
    }
  }
}

///|
/// Hydrate `element_id` when a serialized SSR state script (`state_element_id`,
/// defaulting to `"state"`) is present in `document`, otherwise mount fresh via
/// `mount_by_id`.
///
/// - **Extension**: Standard SSR hydrate-or-mount browser entry helper in `opraying/effect-ui/UiHtml`.
pub fn[Props, Model, Msg, R] hydrate_or_mount_by_id(
  document : DomDocument,
  element_id : String,
  component : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
  state_element_id~ : String = "state",
) -> @Effect.Layer[@Effect.NoEnv, Error, R] {
  match document.get_element_by_id(state_element_id) {
    Some(state_el) =>
      hydrate_by_id(
        document,
        element_id,
        component,
        props,
        state_el.text_content(),
      )
    None => mount_by_id(document, element_id, component, props)
  }
}

///|
extern "js" fn ffi_parse_ok(res : @ffi.Js) -> Bool =
  #| (r) => Boolean(r && r.ok)

///|
extern "js" fn ffi_parse_value(res : @ffi.Js) -> @ffi.Js =
  #| (r) => r.value

///|
extern "js" fn ffi_parse_err(res : @ffi.Js) -> String =
  #| (r) => String(r && r.error ? r.error : "invalid JSON")
