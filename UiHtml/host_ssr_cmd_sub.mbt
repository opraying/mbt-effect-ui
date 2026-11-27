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
#module("@effect/ui/html/HtmlServer")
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
///
/// - **Extension**: Scoped DOM mount helper delegating to `browser_host_mount_effect`.
pub fn[Props, Model, Msg, RC, R : @Effect.HasScope, E] mount_in_element(
  component : @Ui.UiComp[Props, Model, Msg, RC],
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
/// Look up a DOM container element by `id` in `document` and mount `component` into it as a scoped `Layer`.
///
/// - **Extension**: High-level browser mount helper replacing direct `opraying/js` DOM calls.
pub fn[Props, Model, Msg, E, R] mount_by_id(
  document : DomDocument,
  element_id : String,
  component : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
) -> @Effect.Layer[@Effect.NoEnv, E, R] {
  let container = match document.get_element_by_id(element_id) {
    Some(el) => el
    None => abort("mount_by_id: element #" + element_id + " not found")
  }
  browser_host_mount(
    @ffi.js(component).cast(),
    @ffi.js(props).cast(),
    @ffi.js(container).cast(),
  )
}

///|
/// Hydrate a server-rendered container identified by `id` using parsed SSR JSON state.
///
/// - **Extension**: Hydrate container helper by DOM id delegating to `html_hydrate_hydrate`.
pub fn[Props, Model, Msg, E, R] hydrate_by_id(
  document : DomDocument,
  element_id : String,
  component : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
  state_json : String,
) -> @Effect.Layer[@Effect.NoEnv, E, R] {
  let container = match document.get_element_by_id(element_id) {
    Some(el) => el
    None => abort("hydrate_by_id: element #" + element_id + " not found")
  }
  html_hydrate_hydrate(
    @ffi.js(component).cast(),
    @ffi.js(props).cast(),
    @ffi.js(container).cast(),
    ffi_json_parse(state_json).cast(),
  )
}

///|
extern "js" fn ffi_json_parse(json : String) -> @ffi.Js =
  #| (s) => JSON.parse(s)
