/// - **Overlay**: raii-async — Typed happy-dom Window/Document harness, SSR-to-hydration roundtrip, and HtmlPlay wrappers over @effect/ui/html/testing.

///|
/// An isolated `happy-dom` browser window for HTML/hydration testing on Node.
#external
pub type HappyDomWindow

///|
/// Open a fresh `happy-dom` `Window` as an Effect and close it automatically on `Scope` exit.
///
/// - **Extension**: Resource-safe happy-dom Window lifecycle over `Effect.acquireRelease`.
pub fn[E, R : @Effect.HasScope] open_happy_dom(
  url~ : String = "http://localhost/",
) -> @Effect.Effect[HappyDomWindow, E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  ffi_open_happy_dom_scoped(url).cast()
}

///|
#module("effect/Effect")
extern "js" fn ffi_hd_acquire_release(
  acquire : @ffi.Js,
  release : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "acquireRelease"

///|
#module("effect/Effect")
extern "js" fn ffi_hd_promise(thunk : () -> @ffi.Js) -> @ffi.Js = "promise"

///|
extern "js" fn ffi_hd_import_window(url : String) -> @ffi.Js =
  #| (url) => import("happy-dom").then((m) => new m.Window({ url }))

///|
fn ffi_open_happy_dom_scoped(url : String) -> @ffi.Js {
  let acquire = ffi_hd_promise(fn() { ffi_hd_import_window(url) })
  let release = fn(w : @ffi.Js) -> @ffi.Js {
    ffi_hd_promise(fn() { ffi_hd_close(w) })
  }
  ffi_hd_acquire_release(acquire, release)
}

///|
extern "js" fn ffi_hd_close(w : @ffi.Js) -> @ffi.Js =
  #| (w) => Promise.resolve(w.close())

///|
/// Return the `@UiHtml.DomDocument` belonging to this `HappyDomWindow`.
///
/// - **Extension**: Accessor bridging `happy-dom` document to `UiHtml`.
pub fn HappyDomWindow::document(self : HappyDomWindow) -> @UiHtml.DomDocument {
  ffi_hd_document(@ffi.js(self)).cast()
}

///|
/// Create a `<div id=...></div>` appended to `document.body` inside `HappyDomWindow`.
///
/// - **Extension**: Test DOM root element helper.
pub fn HappyDomWindow::mount_root(
  self : HappyDomWindow,
  id : String,
  initial_html~ : String = "",
) -> @UiHtml.DomElement {
  ffi_hd_mount_div(@ffi.js(self), id, initial_html).cast()
}

///|
extern "js" fn ffi_hd_document(w : @ffi.Js) -> @ffi.Js =
  #| (w) => w.document

///|
extern "js" fn ffi_hd_mount_div(
  w : @ffi.Js,
  id : String,
  html : String,
) -> @ffi.Js =
  #| (w, id, html) => {
  #|   const el = w.document.createElement("div");
  #|   el.id = id;
  #|   el.innerHTML = html;
  #|   w.document.body.appendChild(el);
  #|   return el;
  #| }

///|
#module("effect/Effect")
extern "js" fn ffi_hd_acquire_use_release(
  acquire : @ffi.Js,
  use_fn : (@ffi.Js) -> @ffi.Js,
  release : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "acquireUseRelease"

///|
extern "js" fn ffi_hd_maybe_acquire(url : String) -> @ffi.Js =
  #| (url) => {
  #|   if (globalThis.DOMParser !== undefined) return Promise.resolve({ win: null, prev: [] });
  #|   return import("happy-dom").then((m) => {
  #|     const w = new m.Window({ url });
  #|     const keys = ["window", "document", "DOMParser", "Node", "Element", "HTMLElement", "SVGElement", "Event", "CustomEvent", "MouseEvent", "KeyboardEvent", "InputEvent", "FocusEvent", "MutationObserver", "navigator", "location", "history"];
  #|     const prev = [];
  #|     for (const k of keys) {
  #|       if (globalThis[k] === undefined && w[k] !== undefined) {
  #|         prev.push([k, Object.getOwnPropertyDescriptor(globalThis, k)]);
  #|         Object.defineProperty(globalThis, k, { value: w[k], configurable: true, writable: true });
  #|       }
  #|     }
  #|     return { win: w, prev };
  #|   });
  #| }

///|
extern "js" fn ffi_hd_restore_globals(state : @ffi.Js) -> @ffi.Js =
  #| (s) => {
  #|   for (const [k, desc] of s.prev) {
  #|     if (desc === undefined) delete globalThis[k];
  #|     else Object.defineProperty(globalThis, k, desc);
  #|   }
  #|   return s.win === null ? Promise.resolve() : Promise.resolve(s.win.close());
  #| }

///|
/// Render `component` on the server, hydrate it in an isolated test document, and verify adoption.
/// Requires Node `TestHost` + `Scope` + `Ssr` happy-dom runtime.
/// The component must already have every service it requires provided (`NoEnv`): discharge
/// them with `UiComp::provide` / `provide_some` first, so a missing service is a compile error.
///
/// - **Extension**: Typed SSR-and-hydrate helper delegating to generated `ssr`.
pub fn[Props, Model, Msg, R : @Effect.HasScope + @UiTesting.HasTestHost] ssr_verify_typed(
  component : @Ui.UiComp[Props, Model, Msg, @Effect.NoEnv],
  props : Props,
) -> @Effect.Effect[Ssr, SsrError, R] {
  let _cap_scope : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap_scope)
  let _cap_th : (R) -> @Effect.Provided[@UiTesting.TestHost] = @UiTesting.HasTestHost::test_host_cap
  ignore(_cap_th)
  let eff : @Effect.Effect[Ssr, SsrError, R] = ssr(
    @ffi.js(component).cast(),
    @ffi.js(props).cast(),
  )
  let acquire = ffi_hd_promise(fn() {
    ffi_hd_maybe_acquire("http://localhost/")
  })
  let wrapped = ffi_hd_acquire_use_release(acquire, fn(_) { @ffi.js(eff) }, fn(
    s,
  ) {
    ffi_hd_promise(fn() { ffi_hd_restore_globals(s) })
  })
  @Effect.Effect::decode_error_raw(
    @Effect.unsafe_from_js(wrapped),
    SsrError::from_raw,
  )
}

///|
/// Settle every pending file picker request with no files, as the user dismissing the picker.
///
/// - **Upstream**: `@effect/ui/html/testing/TestFiles.dismiss`
pub fn[E, R : HasTestFiles] test_files_dismiss() -> @Effect.Effect[Unit, E, R] {
  let _cap_test_files : (R) -> @Effect.Provided[TestFiles] = HasTestFiles::test_files_cap
  ignore(_cap_test_files)
  test_files_choose([])
}
