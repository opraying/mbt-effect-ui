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
#module("effect/ui/testing/Story")
extern "js" fn ffi_ov_story_start(comp : @ffi.Js, props : @ffi.Js) -> @ffi.Js = "start"

///|
/// Start an unscoped synchronous `StoryCursor` on `component` and `props` (`Story.start`).
///
/// - **Upstream**: `effect/ui/testing/Story.start`
pub fn[Props, Model, Msg, RIn] StoryCursor::start(
  component : @Ui.UiComp[Props, Model, Msg, RIn],
  props : Props,
) -> StoryCursor[Model, Msg] {
  ffi_ov_story_start(@ffi.js(component), @ffi.js(props)).cast()
}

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

///|
/// Match elements by `data-testid="..."` (symmetric with `opraying/ui/UiTesting.Locator::test_id`).
///
/// - **Extension**: Static method alias over `locator_test_id`.
pub fn Locator::test_id(id : String) -> Locator {
  locator_test_id(id)
}

///|
/// Match elements by visible text content (`exact?` controls exact vs substring matching).
///
/// - **Extension**: Static method alias over `locator_text`.
pub fn Locator::text(text : String, exact? : Bool) -> Locator {
  locator_text(text, exact?)
}

///|
/// Match elements by attribute name and optional exact value.
///
/// - **Extension**: Static method alias over `locator_attr`.
pub fn Locator::attr(name : String, value? : String) -> Locator {
  locator_attr(name, value?)
}

///|
/// Match elements containing CSS class token `name`.
///
/// - **Extension**: Static method alias over `locator_class_name`.
pub fn Locator::class_name(name : String) -> Locator {
  locator_class_name(name)
}

///|
/// Match elements by HTML/host tag name.
///
/// - **Extension**: Static method alias over `locator_tag`.
pub fn Locator::tag(tag : String) -> Locator {
  locator_tag(tag)
}

///|
/// Scope `self` to descendants of `container` (`loc.inside(container)`).
///
/// - **Extension**: Pipeable descendant combinator over `locator_inside`.
pub fn Locator::inside(self : Locator, container : Locator) -> Locator {
  locator_inside(container, self)
}

///|
/// Pipeable conjunction combinator (`loc.and_(other)` wrapping `effect/ui/testing/Locator.and`).
///
/// - **Extension**: Pipeable conjunction combinator over `effect/ui/testing/Locator.and`.
pub fn Locator::and_(self : Locator, other : Locator) -> Locator {
  ffi_locator_and(@ffi.js(self), @ffi.js(other)).cast()
}

///|
#module("effect/ui/testing/Locator")
extern "js" fn ffi_locator_and(a : @ffi.Js, b : @ffi.Js) -> @ffi.Js = "and"

///|
/// Pipeable negation combinator (`loc.not_()` wrapping `locator_not_`).
///
/// - **Extension**: Pipeable negation combinator over `locator_not_`.
pub fn Locator::not_(self : Locator) -> Locator {
  locator_not_(self)
}

// ============================================================================
// Story::explore, Story::check, Steps helpers, Scene, Case, Play::custom
// ============================================================================

///|
/// Result summary returned by `story_explore` (`effect/ui/testing/Story.Explored`).
#derive(Eq, Debug)
pub(all) struct StoryExplored {
  states : Int32
  closed : Bool
}

///|
/// One `update` transition observed by `story_explore(transition=...)`.
pub(all) struct StoryTransition[Model, Msg] {
  before : Model
  message : Msg
  after : Model
}

///|
#module("effect/ui/testing/Story")
extern "js" fn ffi_ov_story_explore(
  comp : @ffi.Js,
  props : @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "explore"

///|
extern "js" fn ffi_explore_opts(
  messages : FixedArray[@ffi.Js],
  depth : Int32,
  states : @ffi.Js,
  transition : @ffi.Js,
  invariant : @ffi.Js,
) -> @ffi.Js =
  #| (messages, depth, states, transition, invariant) => {
  #|   const o = { messages, depth };
  #|   if (states !== undefined) o.states = states;
  #|   if (transition !== undefined) o.transition = transition;
  #|   if (invariant !== undefined) o.invariant = invariant;
  #|   return o;
  #| }

///|
extern "js" fn ffi_explored_states_raw(r : @ffi.Js) -> @ffi.Js =
  #| (r) => (r && r.states ? r.states : 0)

///|
fn ffi_explored_states(r : @ffi.Js) -> Int32 {
  @ffi.ffi_to_int32(ffi_explored_states_raw(r))
}

///|
extern "js" fn ffi_explored_closed(r : @ffi.Js) -> Bool =
  #| (r) => Boolean(r && r.closed)

///|
extern "js" fn ffi_tr_field(tr : @ffi.Js, k : String) -> @ffi.Js =
  #| (tr, k) => tr[k]

///|
extern "js" fn ffi_cur_model(cur : @ffi.Js) -> @ffi.Js =
  #| (cur) => cur.model

///|
/// Breadth-first state-space exploration over `comp` up to `depth` moves (`Story.explore`).
/// Checks `transition` on every `update` call and `invariant` after `init` and every move.
///
/// - **Upstream**: `effect/ui/testing/Story.explore`
pub fn[Props, Model, Msg, R] StoryCursor::explore(
  comp : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
  messages : ArrayView[Msg],
  depth~ : Int32,
  states? : Int32,
  transition? : (StoryTransition[Model, Msg]) -> Bool,
  invariant? : (Model) -> Bool,
) -> StoryExplored {
  let msgs = FixedArray::makei(messages.length(), fn(i) {
    @ffi.ffi_box_msg(@ffi.js(messages[i]))
  })
  let tr_fn = match transition {
    Some(f) =>
      @ffi.js(fn(raw : @ffi.Js) -> Bool {
        f({
          before: ffi_tr_field(raw, "before").cast(),
          message: @ffi.ffi_unbox_msg(ffi_tr_field(raw, "message")).cast(),
          after: ffi_tr_field(raw, "after").cast(),
        })
      })
    None => @ffi.ffi_undefined()
  }
  let inv_fn = match invariant {
    Some(f) =>
      @ffi.js(fn(cur : @ffi.Js) -> Bool { f(ffi_cur_model(cur).cast()) })
    None => @ffi.ffi_undefined()
  }
  let opts = ffi_explore_opts(
    msgs,
    depth,
    match states {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    tr_fn,
    inv_fn,
  )
  let res = ffi_ov_story_explore(@ffi.js(comp), @ffi.js(props), opts)
  { states: ffi_explored_states(res), closed: ffi_explored_closed(res), }
}

///|
extern "js" fn ffi_steps_check(s : @ffi.Js, f : (@ffi.Js) -> Unit) -> @ffi.Js =
  #| (s, f) => s.check(f)

///|
extern "js" fn ffi_steps_props(s : @ffi.Js, p : @ffi.Js) -> @ffi.Js =
  #| (s, p) => s.props(p)

///|
extern "js" fn ffi_steps_given(s : @ffi.Js, m : @ffi.Js) -> @ffi.Js =
  #| (s, m) => s.given(m)

///|
extern "js" fn ffi_steps_expect_has(s : @ffi.Js, cmd : @ffi.Js) -> @ffi.Js =
  #| (s, cmd) => s.expectHas(cmd)

///|
extern "js" fn ffi_throw_check(msg : String) -> Unit =
  #| (msg) => { throw new Error(msg); }

///|
/// Assert a predicate over the current `Model` in a `Story` (`Steps.check`).
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.check`
pub fn[Model, Msg] StoryCursor::check(
  self : StoryCursor[Model, Msg],
  predicate : (Model) -> Bool,
  label~ : String = "StoryCursor::check failed",
) -> StoryCursor[Model, Msg] {
  ffi_steps_check(@ffi.js(self), fn(cur) {
    if !predicate(ffi_cur_model(cur).cast()) {
      ffi_throw_check(label)
    }
  }).cast()
}

///|
/// Update the component's props mid-story (`Steps.props`).
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.props`
pub fn[Props, Model, Msg] StoryCursor::props(
  self : StoryCursor[Model, Msg],
  next_props : Props,
) -> StoryCursor[Model, Msg] {
  ffi_steps_props(@ffi.js(self), @ffi.js(next_props)).cast()
}

///|
/// Replace the current `Model` directly (`Steps.given`).
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.given`
pub fn[Model, Msg] StoryCursor::given(
  self : StoryCursor[Model, Msg],
  model : Model,
) -> StoryCursor[Model, Msg] {
  ffi_steps_given(@ffi.js(self), @ffi.js(model)).cast()
}

///|
/// Assert that a Command matching `def` is currently pending (`Steps.expectHas`).
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.expectHas`
pub fn[Model, Msg, Args, A, R] StoryCursor::expect_has_cmd(
  self : StoryCursor[Model, Msg],
  def : @Ui.CmdDef[Args, A, R],
) -> StoryCursor[Model, Msg] {
  ffi_steps_expect_has(@ffi.js(self), @ffi.js(def)).cast()
}

///|
/// Pure synchronous view-driven test cursor (`effect/ui/testing/Scene.Steps`).
#external
pub type SceneCursor[Props, Model, Msg]

///|
#module("effect/ui/testing/Scene")
extern "js" fn ffi_ov_scene_start(comp : @ffi.Js, props : @ffi.Js) -> @ffi.Js = "start"

///|
#module("effect/ui/testing/Scene")
extern "js" fn ffi_ov_scene_make(comp : @ffi.Js, props : @ffi.Js) -> @ffi.Js = "make"

///|
extern "js" fn ffi_scene_click(s : @ffi.Js, target : @ffi.Js) -> @ffi.Js =
  #| (s, t) => s.click(t)

///|
extern "js" fn ffi_scene_fire(
  s : @ffi.Js,
  loc : @ffi.Js,
  event : String,
  payload : @ffi.Js,
) -> @ffi.Js =
  #| (s, loc, ev, p) => p === undefined ? s.fire(loc, ev) : s.fire(loc, ev, p)

///|
extern "js" fn ffi_scene_expect_text(
  s : @ffi.Js,
  loc : @ffi.Js,
  expected : String,
) -> @ffi.Js =
  #| (s, loc, expected) => s.expect(loc).toHaveText(expected)

///|
extern "js" fn ffi_scene_expect_exists(s : @ffi.Js, loc : @ffi.Js) -> @ffi.Js =
  #| (s, loc) => s.expect(loc).toExist()

///|
extern "js" fn ffi_scene_expect_count(
  s : @ffi.Js,
  loc : @ffi.Js,
  n : Int32,
) -> @ffi.Js =
  #| (s, loc, n) => s.expect(loc).toHaveCount(n)

///|
extern "js" fn ffi_scene_expect_ignored(s : @ffi.Js) -> @ffi.Js =
  #| (s) => s.expectIgnored()

///|
/// Start a pure synchronous `SceneCursor` without an end-of-scope check (`Scene.start`).
///
/// - **Upstream**: `effect/ui/testing/Scene.start`
pub fn[Props, Model, Msg, R] SceneCursor::start(
  comp : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
) -> SceneCursor[Props, Model, Msg] {
  ffi_ov_scene_start(@ffi.js(comp), @ffi.js(props)).cast()
}

///|
/// Create a scoped `SceneCursor` whose end check runs when `Scope` closes (`Scene.make`).
///
/// - **Upstream**: `effect/ui/testing/Scene.make`
pub fn[Props, Model, Msg, RComp, E, R : @Effect.HasScope] SceneCursor::make(
  comp : @Ui.UiComp[Props, Model, Msg, RComp],
  props : Props,
) -> @Effect.Effect[SceneCursor[Props, Model, Msg], E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  @Effect.unsafe_from_js(ffi_ov_scene_make(@ffi.js(comp), @ffi.js(props)))
}

///|
/// Click the element matched by `loc` in this `SceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Scene.Steps.click`
pub fn[Props, Model, Msg] SceneCursor::click(
  self : SceneCursor[Props, Model, Msg],
  loc : Locator,
) -> SceneCursor[Props, Model, Msg] {
  ffi_scene_click(@ffi.js(self), @ffi.js(loc)).cast()
}

///|
/// Click the element whose text matches `label` in this `SceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Scene.Steps.click`
pub fn[Props, Model, Msg] SceneCursor::click_text(
  self : SceneCursor[Props, Model, Msg],
  label : String,
) -> SceneCursor[Props, Model, Msg] {
  ffi_scene_click(@ffi.js(self), @ffi.js(label)).cast()
}

///|
/// Fire a named event with optional `Json` payload on `loc` in this `SceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Scene.Steps.fire`
pub fn[Props, Model, Msg] SceneCursor::fire(
  self : SceneCursor[Props, Model, Msg],
  loc : Locator,
  event : String,
  payload? : Json,
) -> SceneCursor[Props, Model, Msg] {
  let p = match payload {
    Some(j) => @ffi.ffi_json_to_js(j)
    None => @ffi.ffi_undefined()
  }
  ffi_scene_fire(@ffi.js(self), @ffi.js(loc), event, p).cast()
}

///|
/// Assert that the element matched by `loc` has exact text `expected`.
///
/// - **Upstream**: `effect/ui/testing/Scene.Expect.toHaveText`
pub fn[Props, Model, Msg] SceneCursor::expect_text(
  self : SceneCursor[Props, Model, Msg],
  loc : Locator,
  expected : String,
) -> SceneCursor[Props, Model, Msg] {
  ffi_scene_expect_text(@ffi.js(self), @ffi.js(loc), expected).cast()
}

///|
/// Assert that at least one element matches `loc`.
///
/// - **Upstream**: `effect/ui/testing/Scene.Expect.toExist`
pub fn[Props, Model, Msg] SceneCursor::expect_exists(
  self : SceneCursor[Props, Model, Msg],
  loc : Locator,
) -> SceneCursor[Props, Model, Msg] {
  ffi_scene_expect_exists(@ffi.js(self), @ffi.js(loc)).cast()
}

///|
/// Assert that exactly `count` elements match `loc`.
///
/// - **Upstream**: `effect/ui/testing/Scene.Expect.toHaveCount`
pub fn[Props, Model, Msg] SceneCursor::expect_count(
  self : SceneCursor[Props, Model, Msg],
  loc : Locator,
  count : Int32,
) -> SceneCursor[Props, Model, Msg] {
  ffi_scene_expect_count(@ffi.js(self), @ffi.js(loc), count).cast()
}

///|
/// Acknowledge that the previous interaction produced no message (`Scene.Steps.expectIgnored`).
///
/// - **Upstream**: `effect/ui/testing/Scene.Steps.expectIgnored`
pub fn[Props, Model, Msg] SceneCursor::expect_ignored(
  self : SceneCursor[Props, Model, Msg],
) -> SceneCursor[Props, Model, Msg] {
  ffi_scene_expect_ignored(@ffi.js(self)).cast()
}

///|
/// Assert that no Commands are pending in this `SceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.expectNone`
pub fn[Props, Model, Msg] SceneCursor::expect_none(
  self : SceneCursor[Props, Model, Msg],
) -> SceneCursor[Props, Model, Msg] {
  ffi_story_expect_none(@ffi.js(self)).cast()
}

///|
/// Resolve a pending `CmdDef` in this `SceneCursor` with `msg`.
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.resolve`
pub fn[Props, Model, Msg, Args, R] SceneCursor::resolve_cmd(
  self : SceneCursor[Props, Model, Msg],
  def : @Ui.CmdDef[Args, Msg, R],
  msg : Msg,
) -> SceneCursor[Props, Model, Msg] {
  ffi_story_resolve(@ffi.js(self), @ffi.js(def), @ffi.ffi_box_msg(@ffi.js(msg))).cast()
}

///|
/// Resolve a pending `CmdService` in this `SceneCursor` with `result`.
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.resolve`
pub fn[Props, Model, Msg, Args, A, E, R] SceneCursor::resolve_service(
  self : SceneCursor[Props, Model, Msg],
  svc : @Ui.CmdService[Args, A, E, R],
  result : A,
) -> SceneCursor[Props, Model, Msg] {
  ffi_story_resolve(
    @ffi.js(self),
    @ffi.js(svc),
    @ffi.ffi_box_msg(@ffi.js(result)),
  ).cast()
}

///|
/// Update props on this `SceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.props`
pub fn[Props, Model, Msg] SceneCursor::props(
  self : SceneCursor[Props, Model, Msg],
  next_props : Props,
) -> SceneCursor[Props, Model, Msg] {
  ffi_steps_props(@ffi.js(self), @ffi.js(next_props)).cast()
}

///|
/// Replace the Model directly on this `SceneCursor`.
///
/// - **Upstream**: `effect/ui/testing/Steps.Steps.given`
pub fn[Props, Model, Msg] SceneCursor::given(
  self : SceneCursor[Props, Model, Msg],
  model : Model,
) -> SceneCursor[Props, Model, Msg] {
  ffi_steps_given(@ffi.js(self), @ffi.js(model)).cast()
}

///|
/// A declarative component test/workbench case (`effect/ui/testing/Case.Case`).
#external
pub type UiCase[Props, Model, Msg]

///|
#module("effect/ui/testing/Case")
extern "js" fn ffi_ov_case_make(comp : @ffi.Js, defs : @ffi.Js) -> @ffi.Js = "make"

///|
extern "js" fn ffi_case_single_def(
  key : String,
  props : @ffi.Js,
  model : @ffi.Js,
  messages : @ffi.Js,
  layer : @ffi.Js,
) -> @ffi.Js =
  #| (key, props, model, messages, layer) => {
  #|   const entry = { props };
  #|   if (model !== undefined) entry.model = model;
  #|   if (messages !== undefined) entry.messages = messages;
  #|   if (layer !== undefined) entry.layer = layer;
  #|   return { [key]: entry };
  #| }

///|
extern "js" fn ffi_case_pick(cases : @ffi.Js, key : String) -> @ffi.Js =
  #| (cases, key) => cases[key]

///|
extern "js" fn ffi_case_name(c : @ffi.Js) -> String =
  #| (c) => String(c && c.name ? c.name : "")

///|
#module("effect/ui/testing/Play")
extern "js" fn ffi_ov_play_from_case(c : @ffi.Js) -> @ffi.Js = "fromCase"

///|
#module("effect/ui/testing/Play")
extern "js" fn ffi_ov_play_custom(opts : @ffi.Js) -> @ffi.Js = "custom"

///|
extern "js" fn ffi_play_custom_opts(
  comp : @ffi.Js,
  props : @ffi.Js,
  bubbles : @ffi.Js,
) -> @ffi.Js =
  #| (component, props, bubbles) => {
  #|   const o = {
  #|     caller: ffiPlayCustomCaller,
  #|     start: { component, props },
  #|     steps: () => ({}),
  #|   };
  #|   if (bubbles !== undefined) o.bubbles = bubbles;
  #|   return o;
  #|   function ffiPlayCustomCaller() {}
  #| }

///|
/// Construct a single named `UiCase` (`Case.make(comp, { [name]: ... })[name]`).
///
/// - **Upstream**: `effect/ui/testing/Case.make`
pub fn[Props, Model, Msg, R] UiCase::make(
  name~ : String,
  comp : @Ui.UiComp[Props, Model, Msg, R],
  props : Props,
  model? : Model,
  messages? : ArrayView[Msg],
  layer? : @Effect.Layer[R, Error, @Effect.NoEnv],
) -> UiCase[Props, Model, Msg] {
  let m_js = match model {
    Some(m) => @ffi.js(m)
    None => @ffi.ffi_undefined()
  }
  let msgs_js = match messages {
    Some(ms) =>
      @ffi.js(
        FixedArray::makei(ms.length(), fn(i) {
          @ffi.ffi_box_msg(@ffi.js(ms[i]))
        }),
      )
    None => @ffi.ffi_undefined()
  }
  let layer_js = match layer {
    Some(l) => @ffi.js(l)
    None => @ffi.ffi_undefined()
  }
  let map = ffi_ov_case_make(
    @ffi.js(comp),
    ffi_case_single_def(name, @ffi.js(props), m_js, msgs_js, layer_js),
  )
  ffi_case_pick(map, name).cast()
}

///|
/// Return the case's full `<ComponentName>/<key>` name.
///
/// - **Upstream**: `effect/ui/testing/Case.Case.name`
pub fn[Props, Model, Msg] UiCase::name(
  self : UiCase[Props, Model, Msg],
) -> String {
  ffi_case_name(@ffi.js(self))
}

///|
/// Mount a `UiCase` on `TestHost`, replay its messages, settle, and return a `PlayCursor` (`Play.fromCase`).
///
/// - **Upstream**: `effect/ui/testing/Play.fromCase`
pub fn[Props, Model, Msg, E, R : @Effect.HasScope + HasTestHost] PlayCursor::from_case(
  case_ : UiCase[Props, Model, Msg],
) -> @Effect.Effect[PlayCursor, E, R] {
  let _cap_scope : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap_scope)
  let _cap_host : (R) -> @Effect.Provided[TestHost] = HasTestHost::test_host_cap
  ignore(_cap_host)
  @Effect.unsafe_from_js(ffi_ov_play_from_case(@ffi.js(case_)))
}

///|
/// Mount a component on `TestHost` with a custom `bubbles` policy via `Play.custom`.
///
/// - **Upstream**: `effect/ui/testing/Play.custom`
pub fn[Props, Model, Msg, E, R : @Effect.HasScope + HasTestHost] PlayCursor::custom(
  comp : @Ui.UiComp[Props, Model, Msg, @Effect.NoEnv],
  props : Props,
  bubbles? : (String) -> Bool,
) -> @Effect.Effect[PlayCursor, E, R] {
  let _cap_scope : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap_scope)
  let _cap_host : (R) -> @Effect.Provided[TestHost] = HasTestHost::test_host_cap
  ignore(_cap_host)
  let b_js = match bubbles {
    Some(f) => @ffi.js(f)
    None => @ffi.ffi_undefined()
  }
  @Effect.unsafe_from_js(
    ffi_ov_play_custom(
      ffi_play_custom_opts(@ffi.js(comp), @ffi.js(props), b_js),
    ),
  )
}
