/// - **Overlay**: raii-async — Typed TestHost, Locator, Story, and Play testing wrappers over @effect/ui/testing.

///|
/// A mounted test tree handle returned by `mount_test_root`.
#external
pub type TestRoot[Model, Msg]

///|
/// Pure synchronous cursor driving component `init` / `update` transitions in `Story`.
#external
pub type StoryCursor[Model, Msg]

///|
/// End-to-end runtime interaction driver returned by `play_mount`.
#external
pub type PlayCursor

///|
/// Mount a typed `UiComp` onto the active `TestHost` for the lifetime of `Scope`.
/// The component must already have every service it requires provided (`NoEnv`): discharge
/// them with `UiComp::provide` / `provide_some` first, so a missing service is a compile error.
///
/// - **Extension**: Typed TestHost mount wrapper delegating to `test_host_mount`.
pub fn[Props, Model, Msg, E, R : @Effect.HasScope + HasTestHost] mount_test_root(
  component : @Ui.UiComp[Props, Model, Msg, @Effect.NoEnv],
  props : Props,
) -> @Effect.Effect[TestRoot[Model, Msg], E, R] {
  let _cap_scope : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap_scope)
  let _cap_host : (R) -> @Effect.Provided[TestHost] = HasTestHost::test_host_cap
  ignore(_cap_host)
  let eff : @Effect.Effect[UiTestingTestRoot, E, R] = test_host_mount(
    @ffi.js(component).cast(),
    @ffi.js(props).cast(),
  )
  @ffi.js(eff).cast()
}

///|
/// Ready-made environment for `TestHost` programs: a `Scope` plus the `TestHost`.
/// Use with `run_in_test_host` instead of declaring an env struct in every test.
pub struct TestHostEnv {
  priv scope : @Effect.Provided[@Effect.Scope]
  priv host : @Effect.Provided[TestHost]
}

///|
pub impl @Effect.HasScope for TestHostEnv with fn scope_cap(self) {
  self.scope
}

///|
pub impl HasTestHost for TestHostEnv with fn test_host_cap(self) {
  self.host
}

///|
/// Run `prog` against a fresh `TestHost` inside its own `Scope`, closing both when it ends.
///
/// - **Extension**: One-call `test_host_layer` + `Effect.scoped` harness.
pub fn[A] run_in_test_host(
  prog : @Effect.Effect[A, Error, TestHostEnv],
) -> @Effect.Effect[A, Error, @Effect.NoEnv] {
  prog
  .scoped_some(fn(host, scope) { { scope, host, } })
  .provide_layer_some(test_host_layer(), fn(_, p) {
    HasTestHost::test_host_cap(p)
  })
}

///|
/// Drain all scheduled work, microtasks, and queued commands on the active `TestHost`.
/// Runs purely through `TestHost` service methods + `setTimeout(0)` so bundles contain zero dynamic imports.
///
/// - **Extension**: Pure-MoonBit `TestHost.settle` drain loop over `@effect/ui/testing/TestHost.settle`.
pub fn[R : HasTestHost] test_host_settle(
  budget~ : Int32 = 10000,
) -> @Effect.Effect[Unit, Error, R] {
  let _cap_host : (R) -> @Effect.Provided[TestHost] = HasTestHost::test_host_cap
  ignore(_cap_host)
  test_host().flat_map(fn(host) {
    let eff : @Effect.Effect[Unit, Error, R] = ffi_run_settle_loop(
      @ffi.js(host),
      budget,
    ).cast()
    eff.decode_error_to_upstream()
  })
}

///|
extern "js" fn ffi_next_macrotask() -> @ffi.Js =
  #| () => new Promise((resolve) => setTimeout(resolve, 0))

///|
fn ffi_run_settle_loop(host : @ffi.Js, budget : Int32) -> @ffi.Js {
  // Drain while busy, then require 3 consecutive quiet macrotask turns before succeeding.
  ffi_settle_effect(host, budget.to_double())
}

///|
#module("effect/Effect")
extern "js" fn ffi_eff_flat_map(
  eff : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "flatMap"

///|
#module("effect/Effect")
extern "js" fn ffi_eff_promise(thunk : () -> @ffi.Js) -> @ffi.Js = "promise"

///|
#module("effect/Effect")
extern "js" fn ffi_eff_succeed(v : @ffi.Js) -> @ffi.Js = "succeed"

///|
#module("effect/Effect")
extern "js" fn ffi_eff_fail(e : @ffi.Js) -> @ffi.Js = "fail"

///|
extern "js" fn ffi_host_busy(host : @ffi.Js) -> Bool =
  #| (host) => Boolean(host.busy())

///|
extern "js" fn ffi_host_drain(host : @ffi.Js, budget : Double) -> Bool =
  #| (host, budget) => Boolean(host.drain(budget))

///|
extern "js" fn ffi_host_first_crash(host : @ffi.Js) -> @ffi.Js =
  #| (host) => {
  #|   for (const t of host.trees()) {
  #|     const c = t.crashed();
  #|     if (c !== undefined) {
  #|       const raw = c && c.cause !== undefined ? c.cause : c;
  #|       if (raw && Array.isArray(raw.reasons)) {
  #|         for (const r of raw.reasons) {
  #|           if (r && r._tag === "Die" && r.defect !== undefined) return r.defect;
  #|           if (r && r._tag === "Fail" && r.error !== undefined) return r.error;
  #|         }
  #|       }
  #|       return c;
  #|     }
  #|   }
  #|   const p = host.problems();
  #|   if (p && p.length > 0) return new Error("Query problems remain: " + p.length);
  #|   return undefined;
  #| }

///|
fn ffi_settle_step(host : @ffi.Js, budget : Double, quiet : Int32) -> @ffi.Js {
  if ffi_host_busy(host) {
    if !ffi_host_drain(host, budget) {
      return ffi_eff_fail(
        ffi_new_settle_err("TestHost.settle drain budget exhausted"),
      )
    }
    return ffi_settle_step(host, budget, 0)
  }
  if quiet >= 3 {
    let crash = ffi_host_first_crash(host)
    if !@ffi.ffi_is_nullish(crash) {
      return ffi_eff_fail(crash)
    }
    return ffi_eff_succeed(@ffi.ffi_undefined())
  }
  ffi_eff_flat_map(ffi_eff_promise(ffi_next_macrotask), fn(_) {
    ffi_settle_step(host, budget, quiet + 1)
  })
}

///|
fn ffi_settle_effect(host : @ffi.Js, budget : Double) -> @ffi.Js {
  ffi_eff_flat_map(ffi_eff_succeed(@ffi.ffi_undefined()), fn(_) {
    ffi_settle_step(host, budget, 0)
  })
}

///|
extern "js" fn ffi_new_settle_err(msg : String) -> @ffi.Js =
  #| (msg) => new Error(msg)

///|
/// Read the concatenated visible text of the mounted `TestRoot`.
///
/// - **Extension**: Typed text accessor on `TestRoot`.
pub fn[Model, Msg] TestRoot::text(self : TestRoot[Model, Msg]) -> String {
  ffi_root_text(@ffi.js(self))
}

///|
/// Read the current `Model` state of the mounted `TestRoot`.
///
/// - **Extension**: Typed model accessor on `TestRoot`.
pub fn[Model, Msg] TestRoot::model(self : TestRoot[Model, Msg]) -> Model {
  ffi_root_model(@ffi.js(self)).cast()
}

///|
/// Send a typed message directly to the mounted `TestRoot` (`root.send(msg)`).
///
/// - **Extension**: Typed message dispatch helper on `TestRoot`.
pub fn[Model, Msg] TestRoot::send(
  self : TestRoot[Model, Msg],
  msg : Msg,
) -> Unit {
  ffi_root_send(@ffi.js(self), @ffi.box_value(msg))
}

///|
/// Return the number of recorded entries in `TestRoot.log()`.
///
/// - **Extension**: Log entry counter helper on `TestRoot`.
pub fn[Model, Msg] TestRoot::log_count(self : TestRoot[Model, Msg]) -> Int32 {
  @ffi.ffi_to_int32(ffi_root_log_len(@ffi.js(self)))
}

///|
/// Find the first element matching `locator` under `TestRoot` and fire `event` on it.
///
/// - **Extension**: Typed event dispatch helper delegating to `Locator.fire`.
pub fn[Model, Msg] TestRoot::fire(
  self : TestRoot[Model, Msg],
  locator : Locator,
  event : String,
) -> Unit {
  ffi_root_fire(@ffi.js(self), @ffi.js(locator), event)
}

///|
/// Fire `event` with an input payload `{ value }` (e.g. `"input"` / `"change"` on text fields).
///
/// - **Extension**: Typed text-payload event dispatch on `TestRoot`.
pub fn[Model, Msg] TestRoot::fire_value(
  self : TestRoot[Model, Msg],
  locator : Locator,
  event : String,
  value : String,
) -> Unit {
  ffi_root_fire_payload(
    @ffi.js(self),
    @ffi.js(locator),
    event,
    ffi_payload_value(value),
  )
}

///|
/// Fire `"change"` with a checked payload `{ checked, value: "on" }` (checkboxes, radios, switches).
///
/// - **Extension**: Typed checked-payload event dispatch on `TestRoot`.
pub fn[Model, Msg] TestRoot::fire_checked(
  self : TestRoot[Model, Msg],
  locator : Locator,
  checked : Bool,
) -> Unit {
  ffi_root_fire_payload(
    @ffi.js(self),
    @ffi.js(locator),
    "change",
    ffi_payload_checked(checked),
  )
}

///|
/// Fire `"keydown"` with a key payload `{ key }`.
///
/// - **Extension**: Typed keyboard event dispatch on `TestRoot`.
pub fn[Model, Msg] TestRoot::fire_key(
  self : TestRoot[Model, Msg],
  locator : Locator,
  key : String,
) -> Unit {
  ffi_root_fire_payload(
    @ffi.js(self),
    @ffi.js(locator),
    "keydown",
    ffi_payload_key(key),
  )
}

///|
extern "js" fn ffi_root_fire_payload(
  r : @ffi.Js,
  loc : @ffi.Js,
  event : String,
  payload : @ffi.Js,
) -> Unit =
  #| (r, loc, ev, payload) => r.get(loc).fire(ev, payload)

///|
extern "js" fn ffi_payload_value(value : String) -> @ffi.Js =
  #| (value) => ({ value })

///|
extern "js" fn ffi_payload_checked(checked : Bool) -> @ffi.Js =
  #| (checked) => ({ checked, value: "on" })

///|
extern "js" fn ffi_payload_key(key : String) -> @ffi.Js =
  #| (key) => ({ key, alt: false, ctrl: false, meta: false, shift: false, composing: false })

///|
/// Fire a `"click"` event on the element whose visible text contains `label`.
///
/// - **Extension**: Ergonomic test shortcut combining `Locator.text` + `Locator.fire`.
pub fn[Model, Msg] TestRoot::click_text(
  self : TestRoot[Model, Msg],
  label : String,
) -> Unit {
  self.fire(locator_text(label), "click")
}

///|
extern "js" fn ffi_root_text(r : @ffi.Js) -> String =
  #| (r) => String(r.text())

///|
extern "js" fn ffi_root_model(r : @ffi.Js) -> @ffi.Js =
  #| (r) => r.model()

///|
extern "js" fn ffi_root_send(r : @ffi.Js, msg : @ffi.Js) -> Unit =
  #| (r, msg) => r.send(msg)

///|
extern "js" fn ffi_root_log_len(r : @ffi.Js) -> @ffi.Js =
  #| (r) => r.log().length

///|
extern "js" fn ffi_root_fire(
  r : @ffi.Js,
  loc : @ffi.Js,
  event : String,
) -> Unit =
  #| (r, loc, ev) => r.get(loc).fire(ev, {})

///|
/// Start a scoped `Story` cursor on `component` and `props` (`story_make`).
///
/// - **Extension**: Scoped `StoryCursor` constructor wrapper delegating to `story_make`.
pub fn[Props, Model, Msg, RIn, E, R : @Effect.HasScope] story_open(
  component : @Ui.UiComp[Props, Model, Msg, RIn],
  props : Props,
) -> @Effect.Effect[StoryCursor[Model, Msg], E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  let eff : @Effect.Effect[Steps, E, R] = story_make(
    component,
    @ffi.js(props).cast(),
  )
  @ffi.js(eff).cast()
}

///|
/// Send a typed `Msg` synchronously on a `StoryCursor`.
///
/// - **Extension**: Synchronous typed send step on `StoryCursor`.
pub fn[Model, Msg] StoryCursor::send(
  self : StoryCursor[Model, Msg],
  msg : Msg,
) -> StoryCursor[Model, Msg] {
  ffi_story_send(@ffi.js(self), @ffi.box_value(msg)).cast()
}

///|
/// Read the current `Model` on a `StoryCursor`.
///
/// - **Extension**: Typed model accessor on `StoryCursor`.
pub fn[Model, Msg] StoryCursor::model(self : StoryCursor[Model, Msg]) -> Model {
  ffi_story_model(@ffi.js(self)).cast()
}

///|
/// Assert that no pending Command runs or fetches remain unacknowledged.
///
/// - **Extension**: Pending-free assertion step on `StoryCursor`.
pub fn[Model, Msg] StoryCursor::expect_none(
  self : StoryCursor[Model, Msg],
) -> StoryCursor[Model, Msg] {
  ffi_story_expect_none(@ffi.js(self)).cast()
}

///|
/// Resolve a pending Command by definition with a message `Msg`.
///
/// - **Extension**: Typed Command resolution step on `StoryCursor`.
pub fn[Args, A, RCmd, Model, Msg] StoryCursor::resolve_cmd(
  self : StoryCursor[Model, Msg],
  cmd : @Ui.CmdDef[Args, A, RCmd],
  msg : A,
) -> StoryCursor[Model, Msg] {
  ffi_story_resolve(@ffi.js(self), @ffi.js(cmd), @ffi.box_value(msg)).cast()
}

///|
/// Resolve a pending `CmdService` command with raw result `A` (running `on_success` inside Story).
///
/// - **Extension**: Typed Command.Service resolution step on `StoryCursor`.
pub fn[Args, A, E, RCmd, Model, Msg] StoryCursor::resolve_service(
  self : StoryCursor[Model, Msg],
  svc : @Ui.CmdService[Args, A, E, RCmd],
  val : A,
) -> StoryCursor[Model, Msg] {
  ffi_story_resolve(@ffi.js(self), @ffi.js(svc), @ffi.js(val)).cast()
}

///|
/// Fail a pending `CmdService` command with typed error `E` (running `on_failure` inside Story).
///
/// - **Extension**: Typed Command.Service failure step on `StoryCursor`.
pub fn[Args, A, E, RCmd, Model, Msg] StoryCursor::fail_service(
  self : StoryCursor[Model, Msg],
  svc : @Ui.CmdService[Args, A, E, RCmd],
  err : E,
) -> StoryCursor[Model, Msg] {
  ffi_story_fail(@ffi.js(self), @ffi.js(svc), @ffi.js(err)).cast()
}

///|
/// Settle the component query `slot` with `value` (`Steps.loaded`).
/// A Story never runs fetchers: every query a component declares must be loaded, failed, or kept pending.
///
/// - **Extension**: Typed query-settling step on `StoryCursor`; `value` is checked against the query.
pub fn[Props, Model, Msg, A, E] StoryCursor::loaded(
  self : StoryCursor[Model, Msg],
  slot : @Ui.QuerySlot[Props, Model, A, E],
  value : A,
) -> StoryCursor[Model, Msg] {
  ffi_story_loaded(@ffi.js(self), slot.name(), @ffi.js(value)).cast()
}

///|
/// Fail the component query `slot` with its typed error (`Steps.loadFailed`).
///
/// - **Extension**: Typed query-failure step on `StoryCursor`; `error` is checked against the query.
pub fn[Props, Model, Msg, A, E] StoryCursor::load_failed(
  self : StoryCursor[Model, Msg],
  slot : @Ui.QuerySlot[Props, Model, A, E],
  error : E,
) -> StoryCursor[Model, Msg] {
  ffi_story_load_failed(@ffi.js(self), slot.name(), @ffi.js(error)).cast()
}

///|
/// Leave the component query `slot` loading on purpose (`Steps.keepPending`).
///
/// - **Extension**: Pending-query acknowledgement step on `StoryCursor`.
pub fn[Props, Model, Msg, A, E] StoryCursor::keep_pending(
  self : StoryCursor[Model, Msg],
  slot : @Ui.QuerySlot[Props, Model, A, E],
) -> StoryCursor[Model, Msg] {
  ffi_story_keep_pending(@ffi.js(self), slot.name()).cast()
}

///|
extern "js" fn ffi_story_loaded(
  s : @ffi.Js,
  name : String,
  value : @ffi.Js,
) -> @ffi.Js =
  #| (s, name, value) => s.loaded(name, value)

///|
extern "js" fn ffi_story_load_failed(
  s : @ffi.Js,
  name : String,
  error : @ffi.Js,
) -> @ffi.Js =
  #| (s, name, error) => s.loadFailed(name, error)

///|
extern "js" fn ffi_story_keep_pending(s : @ffi.Js, name : String) -> @ffi.Js =
  #| (s, name) => s.keepPending(name)

///|
extern "js" fn ffi_story_send(s : @ffi.Js, msg : @ffi.Js) -> @ffi.Js =
  #| (s, msg) => s.send(msg)

///|
extern "js" fn ffi_story_model(s : @ffi.Js) -> @ffi.Js =
  #| (s) => s.model

///|
extern "js" fn ffi_story_expect_none(s : @ffi.Js) -> @ffi.Js =
  #| (s) => s.expectNone()

///|
extern "js" fn ffi_story_resolve(
  s : @ffi.Js,
  cmd : @ffi.Js,
  msg : @ffi.Js,
) -> @ffi.Js =
  #| (s, cmd, msg) => s.resolve(cmd, msg)

///|
extern "js" fn ffi_story_fail(
  s : @ffi.Js,
  svc : @ffi.Js,
  err : @ffi.Js,
) -> @ffi.Js =
  #| (s, svc, err) => s.fail(svc, err)
