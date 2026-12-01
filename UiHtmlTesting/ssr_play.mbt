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

// ============================================================================
// HtmlLocator::role (with expanded?), BrowserCase::mount, HtmlScene
// ============================================================================

///|
/// Namespace handle for `effect/ui/html/testing/HtmlLocator` typed queries.
pub(all) struct HtmlLocator {}

///|
#module("effect/ui/html/testing/HtmlLocator")
extern "js" fn ffi_ov_html_locator_role(
  role : String,
  opts : @ffi.Js,
) -> @ffi.Js = "role"

///|
extern "js" fn ffi_role_opts(
  name : @ffi.Js,
  checked : @ffi.Js,
  expanded : @ffi.Js,
  level : @ffi.Js,
  hidden : @ffi.Js,
) -> @ffi.Js =
  #| (name, checked, expanded, level, hidden) => {
  #|   const o = {};
  #|   if (name !== undefined) o.name = name;
  #|   if (checked !== undefined) o.checked = checked;
  #|   if (expanded !== undefined) o.expanded = expanded;
  #|   if (level !== undefined) o.level = level;
  #|   if (hidden !== undefined) o.hidden = hidden;
  #|   return Object.keys(o).length === 0 ? undefined : o;
  #| }

///|
/// Locate HTML elements by ARIA `role` and optional accessible `name`, `checked`, `expanded`, `level`, and `hidden` filters (`HtmlLocator.role`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlLocator.role`
pub fn HtmlLocator::role(
  role : String,
  name? : String,
  checked? : Bool,
  expanded? : Bool,
  level? : Int32,
  hidden? : Bool,
) -> @UiTesting.Locator {
  let opts = ffi_role_opts(
    match name {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    match checked {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
    match expanded {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
    match level {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
    match hidden {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
  )
  ffi_ov_html_locator_role(role, opts).cast()
}

///|
/// Namespace handle for `effect/ui/html/testing/BrowserCase`.
pub(all) struct BrowserCase {}

///|
#module("effect/ui/html/testing/BrowserCase")
extern "js" fn ffi_ov_browser_case_mount(
  c : @ffi.Js,
  container : @ffi.Js,
) -> @ffi.Js = "mount"

///|
/// Mount a `UiCase` into a real or happy-dom `DomElement` container and replay its messages (`BrowserCase.mount`).
///
/// - **Upstream**: `effect/ui/html/testing/BrowserCase.mount`
pub fn[Props, Model, Msg, E, R : @Effect.HasScope] BrowserCase::mount(
  case_ : @UiTesting.UiCase[Props, Model, Msg],
  container : @UiHtml.DomElement,
) -> @Effect.Effect[@Ui.Root, E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  @Effect.unsafe_from_js(
    ffi_ov_browser_case_mount(@ffi.js(case_), @ffi.js(container)),
  )
}

///|
/// Pure synchronous HTML-vocabulary scene test cursor (`effect/ui/html/testing/HtmlScene.Steps`).
#external
pub type HtmlSceneCursor[Props, Model, Msg]

///|
#module("effect/ui/html/testing/HtmlScene")
extern "js" fn ffi_ov_html_scene_start(
  comp : @ffi.Js,
  props : @ffi.Js,
) -> @ffi.Js = "start"

///|
#module("effect/ui/html/testing/HtmlScene")
extern "js" fn ffi_ov_html_scene_make(
  comp : @ffi.Js,
  props : @ffi.Js,
) -> @ffi.Js = "make"

///|
extern "js" fn ffi_hs_click(s : @ffi.Js, target : @ffi.Js) -> @ffi.Js =
  #| (s, t) => s.click(t)

///|
extern "js" fn ffi_hs_type(
  s : @ffi.Js,
  loc : @ffi.Js,
  value : String,
) -> @ffi.Js =
  #| (s, loc, v) => s.type(loc, v)

///|
extern "js" fn ffi_hs_keydown(
  s : @ffi.Js,
  loc : @ffi.Js,
  key : String,
) -> @ffi.Js =
  #| (s, loc, k) => s.keydown(loc, k)

///|
extern "js" fn ffi_hs_submit(s : @ffi.Js, loc : @ffi.Js) -> @ffi.Js =
  #| (s, loc) => s.submit(loc)

///|
extern "js" fn ffi_hs_focus(s : @ffi.Js, loc : @ffi.Js) -> @ffi.Js =
  #| (s, loc) => s.focus(loc)

///|
extern "js" fn ffi_hs_blur(s : @ffi.Js, loc : @ffi.Js) -> @ffi.Js =
  #| (s, loc) => s.blur(loc)

///|
extern "js" fn ffi_hs_expect_text(
  s : @ffi.Js,
  loc : @ffi.Js,
  expected : String,
) -> @ffi.Js =
  #| (s, loc, expected) => s.expect(loc).toHaveText(expected)

///|
extern "js" fn ffi_hs_expect_value(
  s : @ffi.Js,
  loc : @ffi.Js,
  expected : String,
) -> @ffi.Js =
  #| (s, loc, expected) => s.expect(loc).toHaveValue(expected)

///|
extern "js" fn ffi_hs_expect_checked(
  s : @ffi.Js,
  loc : @ffi.Js,
  expected : Bool,
) -> @ffi.Js =
  #| (s, loc, expected) => s.expect(loc).toBeChecked(expected)

///|
extern "js" fn ffi_hs_expect_disabled(
  s : @ffi.Js,
  loc : @ffi.Js,
  expected : Bool,
) -> @ffi.Js =
  #| (s, loc, expected) => s.expect(loc).toBeDisabled(expected)

///|
extern "js" fn ffi_hs_expect_exists(s : @ffi.Js, loc : @ffi.Js) -> @ffi.Js =
  #| (s, loc) => s.expect(loc).toExist()

///|
extern "js" fn ffi_hs_expect_count(
  s : @ffi.Js,
  loc : @ffi.Js,
  n : Int32,
) -> @ffi.Js =
  #| (s, loc, n) => s.expect(loc).toHaveCount(n)

///|
extern "js" fn ffi_hs_expect_ignored(s : @ffi.Js) -> @ffi.Js =
  #| (s) => s.expectIgnored()

///|
extern "js" fn ffi_hs_resolve(
  s : @ffi.Js,
  cmd : @ffi.Js,
  msg : @ffi.Js,
) -> @ffi.Js =
  #| (s, cmd, msg) => s.resolve(cmd, msg)

///|
/// Start a synchronous `HtmlSceneCursor` without an end-of-scope check (`HtmlScene.start`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.start`
pub fn[Props, Model, Msg, R] HtmlSceneCursor::start(
  comp : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_ov_html_scene_start(@ffi.js(comp), @ffi.js(props)).cast()
}

///|
/// Create a scoped `HtmlSceneCursor` whose end check runs when `Scope` closes (`HtmlScene.make`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.make`
pub fn[Props, Model, Msg, RComp, E, R : @Effect.HasScope] HtmlSceneCursor::make(
  comp : @Ui.UiComp[Props, Model, Msg, RComp],
  props : Props,
) -> @Effect.Effect[HtmlSceneCursor[Props, Model, Msg], E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  @Effect.unsafe_from_js(ffi_ov_html_scene_make(@ffi.js(comp), @ffi.js(props)))
}

///|
/// Click the HTML element matched by `loc` (`HtmlScene.Steps.click`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.click`
pub fn[Props, Model, Msg] HtmlSceneCursor::click(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_click(@ffi.js(self), @ffi.js(loc)).cast()
}

///|
/// Click the HTML element with text `label` (`HtmlScene.Steps.click`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.click`
pub fn[Props, Model, Msg] HtmlSceneCursor::click_text(
  self : HtmlSceneCursor[Props, Model, Msg],
  label : String,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_click(@ffi.js(self), @ffi.js(label)).cast()
}

///|
/// Type `value` into the field matched by `loc` (`HtmlScene.Steps.type`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.type`
pub fn[Props, Model, Msg] HtmlSceneCursor::type_text(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
  value : String,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_type(@ffi.js(self), @ffi.js(loc), value).cast()
}

///|
/// Send a `keydown` event for `key` to `loc` (`HtmlScene.Steps.keydown`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.keydown`
pub fn[Props, Model, Msg] HtmlSceneCursor::keydown(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
  key : String,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_keydown(@ffi.js(self), @ffi.js(loc), key).cast()
}

///|
/// Submit the `<form>` matched by `loc` (`HtmlScene.Steps.submit`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.submit`
pub fn[Props, Model, Msg] HtmlSceneCursor::submit(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_submit(@ffi.js(self), @ffi.js(loc)).cast()
}

///|
/// Focus the element matched by `loc` (`HtmlScene.Steps.focus`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.focus`
pub fn[Props, Model, Msg] HtmlSceneCursor::focus(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_focus(@ffi.js(self), @ffi.js(loc)).cast()
}

///|
/// Blur the element matched by `loc` (`HtmlScene.Steps.blur`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.blur`
pub fn[Props, Model, Msg] HtmlSceneCursor::blur(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_blur(@ffi.js(self), @ffi.js(loc)).cast()
}

///|
/// Assert the text content of `loc` (`expect(loc).toHaveText`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Expect.toHaveText`
pub fn[Props, Model, Msg] HtmlSceneCursor::expect_text(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
  expected : String,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_expect_text(@ffi.js(self), @ffi.js(loc), expected).cast()
}

///|
/// Assert the live form value of `loc` (`expect(loc).toHaveValue`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Expect.toHaveValue`
pub fn[Props, Model, Msg] HtmlSceneCursor::expect_value(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
  expected : String,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_expect_value(@ffi.js(self), @ffi.js(loc), expected).cast()
}

///|
/// Assert whether the checkbox/radio matched by `loc` is checked (`expect(loc).toBeChecked`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Expect.toBeChecked`
pub fn[Props, Model, Msg] HtmlSceneCursor::expect_checked(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
  checked~ : Bool = true,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_expect_checked(@ffi.js(self), @ffi.js(loc), checked).cast()
}

///|
/// Assert whether the control matched by `loc` is disabled (`expect(loc).toBeDisabled`).
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Expect.toBeDisabled`
pub fn[Props, Model, Msg] HtmlSceneCursor::expect_disabled(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
  disabled~ : Bool = true,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_expect_disabled(@ffi.js(self), @ffi.js(loc), disabled).cast()
}

///|
/// Assert at least one element matches `loc`.
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Expect.toExist`
pub fn[Props, Model, Msg] HtmlSceneCursor::expect_exists(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_expect_exists(@ffi.js(self), @ffi.js(loc)).cast()
}

///|
/// Assert exactly `count` elements match `loc`.
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Expect.toHaveCount`
pub fn[Props, Model, Msg] HtmlSceneCursor::expect_count(
  self : HtmlSceneCursor[Props, Model, Msg],
  loc : @UiTesting.Locator,
  count : Int32,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_expect_count(@ffi.js(self), @ffi.js(loc), count).cast()
}

///|
/// Acknowledge that the last HTML interaction produced no message.
///
/// - **Upstream**: `effect/ui/html/testing/HtmlScene.Steps.expectIgnored`
pub fn[Props, Model, Msg] HtmlSceneCursor::expect_ignored(
  self : HtmlSceneCursor[Props, Model, Msg],
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_expect_ignored(@ffi.js(self)).cast()
}

///|
/// Resolve a pending `CmdDef` in this `HtmlSceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.resolve`
pub fn[Props, Model, Msg, Args, R] HtmlSceneCursor::resolve_cmd(
  self : HtmlSceneCursor[Props, Model, Msg],
  def : @Ui.CmdDef[Args, Msg, R],
  msg : Msg,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_resolve(@ffi.js(self), @ffi.js(def), @ffi.ffi_box_msg(@ffi.js(msg))).cast()
}

///|
/// Resolve a pending `CmdService` in this `HtmlSceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.resolve`
pub fn[Props, Model, Msg, Args, A, E, R] HtmlSceneCursor::resolve_service(
  self : HtmlSceneCursor[Props, Model, Msg],
  svc : @Ui.CmdService[Args, A, E, R],
  result : A,
) -> HtmlSceneCursor[Props, Model, Msg] {
  ffi_hs_resolve(@ffi.js(self), @ffi.js(svc), @ffi.ffi_box_msg(@ffi.js(result))).cast()
}
