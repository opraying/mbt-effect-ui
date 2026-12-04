/// - **Overlay**: builder-values — Route pattern builders, TypedRoutes ADT router, FormValidator/FieldView validation, in-memory Router helpers, and document Head helpers over @effect/ui.

///|
/// A typed route pattern created with `UiRoute::make`.
#external
pub type UiRoute

///|
/// A union of named routes with bidirectional `parse` and `print`.
#external
pub type UiRoutes

///|
/// A parsed matched route entry containing `_tag`, `params`, `search`, and `hash`.
#external
pub type MatchedRoute

///|
/// A bi-directional ADT router mapping typed routes `R` over `UiRoutes`.
pub struct TypedRoutes[R] {
  priv raw : UiRoutes
  priv decode : (MatchedRoute) -> R?
  priv encode : (R) -> MatchedRoute
}

///|
/// A validation rule attached to a form field (`@effect/ui/Validation.Rule`).
#external
pub type FormRule

///|
/// Definition of a string form field accepted by `FormValidator::make_strings`.
#external
pub type FormFieldDef

///|
/// A compiled form validator produced by `FormValidator::make_strings`.
#external
pub type FormValidator

///|
/// Immutable form state tracked inside component `Model` (`Validator.State`).
#external
pub type FormState

///|
/// `FormState` is plain JSON upstream, so a `Model` holding one can still derive `ToJson` /
/// `FromJson` and hydrate through `schema_from_json()`.
pub impl ToJson for FormState with fn to_json(self) {
  @Schema.unknown_to_json(@ffi.js(self).cast())
}

///|
pub impl @json.FromJson for FormState with fn from_json(json, path) {
  match json {
    { "values": Object(_), .. } => @ffi.js(@Schema.json_to_unknown(json)).cast()
    _ =>
      raise @json.JsonDecodeError(
        (path, "FormState: expected an object with \"values\""),
      )
  }
}

///|
/// One derived validation pass over a `FormState` (`Validator.validate(state)`).
/// Compute it once per `view`/`update` and read every field from it instead of re-validating per field.
#external
pub type FormReport

///|
/// Derived UI validation state for a form field, suitable for MoonBit pattern matching.
#derive(Eq, Debug)
pub(all) enum FieldView[A] {
  NotValidated(A)
  Validating(A)
  Valid(A)
  Invalid(A, Array[String])
}

///|
pub impl[A : Show] Show for FieldView[A] with fn output(self, logger) {
  match self {
    NotValidated(v) => {
      logger.write_string("NotValidated(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Validating(v) => {
      logger.write_string("Validating(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Valid(v) => {
      logger.write_string("Valid(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Invalid(v, errs) => {
      logger.write_string("Invalid(")
      Show::output(v, logger)
      logger.write_string(", [")
      for i, err in errs {
        if i > 0 {
          logger.write_string(", ")
        }
        Show::output(err, logger)
      }
      logger.write_string("])")
    }
  }
}

///|
/// Controls when a validated field begins displaying its validation result.
#derive(Eq, Debug)
pub(all) enum ValidationMode {
  OnSubmit
  OnBlur
  OnChange
}

///|
pub impl Show for ValidationMode with fn output(self, logger) {
  logger.write_string(self.to_js_str())
}

///|
fn ValidationMode::to_js_str(self : ValidationMode) -> String {
  match self {
    OnSubmit => "onSubmit"
    OnBlur => "onBlur"
    OnChange => "onChange"
  }
}

///|
/// Create a route pattern (`Route.make`), optionally accepting string param names and/or Schema overrides.
///
/// - **Extension**: Route builder wrapper over `@effect/ui/Route.make`.
pub fn UiRoute::make(
  path : String,
  param_names~ : ArrayView[String] = [],
  param_schemas~ : ArrayView[(String, AnySchema[String])] = [],
) -> UiRoute {
  if param_names.is_empty() && param_schemas.is_empty() {
    ffi_route_make_plain(path).cast()
  } else {
    let all_names : Array[String] = []
    let all_schemas : Array[@ffi.Js] = []
    let str_s = @ffi.js(@Schema.string())
    for n in param_names {
      all_names.push(n)
      all_schemas.push(str_s)
    }
    for pair in param_schemas {
      all_names.push(pair.0)
      all_schemas.push(@ffi.js(pair.1))
    }
    let keys = FixedArray::makei(all_names.length(), fn(i) { all_names[i] })
    let vals = FixedArray::makei(all_schemas.length(), fn(i) { all_schemas[i] })
    ffi_route_make_opts(path, ffi_route_params_map_opts(keys, vals)).cast()
  }
}

///|
#module("effect/ui/Route")
extern "js" fn ffi_route_make_plain(path : String) -> @ffi.Js = "make"

///|
#module("effect/ui/Route")
extern "js" fn ffi_route_make_opts(path : String, opts : @ffi.Js) -> @ffi.Js = "make"

///|
extern "js" fn ffi_route_params_map_opts(
  keys : FixedArray[String],
  schemas : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (keys, schemas) => {
  #|   const params = {};
  #|   for (let i = 0; i < keys.length; i++) params[keys[i]] = schemas[i];
  #|   return { params };
  #| }

///|
/// Construct a `MatchedRoute` value from variant `_tag` and key-value route params.
///
/// - **Extension**: Manual constructor for encoding MoonBit route ADTs into `MatchedRoute`.
pub fn MatchedRoute::make(
  tag : String,
  params~ : ArrayView[(String, String)] = [],
) -> MatchedRoute {
  let keys = FixedArray::makei(params.length(), fn(i) { params[i].0 })
  let vals = FixedArray::makei(params.length(), fn(i) { params[i].1 })
  ffi_matched_make(tag, keys, vals).cast()
}

///|
extern "js" fn ffi_matched_make(
  tag : String,
  keys : FixedArray[String],
  vals : FixedArray[String],
) -> @ffi.Js =
  #| (tag, keys, vals) => {
  #|   const params = {};
  #|   for (let i = 0; i < keys.length; i++) params[keys[i]] = vals[i];
  #|   return { _tag: tag, params };
  #| }

///|
/// Combine named routes into a discriminated union (`Route.union`).
///
/// - **Extension**: Route union builder wrapper over `@effect/ui/Route.union`.
pub fn UiRoutes::union(routes : ArrayView[(String, UiRoute)]) -> UiRoutes {
  let keys = FixedArray::makei(routes.length(), fn(i) { routes[i].0 })
  let vals = FixedArray::makei(routes.length(), fn(i) { @ffi.js(routes[i].1) })
  ffi_route_union(ffi_route_build_record(keys, vals)).cast()
}

///|
#module("effect/ui/Route")
extern "js" fn ffi_route_union(rec : @ffi.Js) -> @ffi.Js = "union"

///|
extern "js" fn ffi_route_build_record(
  keys : FixedArray[String],
  vals : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (keys, vals) => {
  #|   const rec = {};
  #|   for (let i = 0; i < keys.length; i++) rec[keys[i]] = vals[i];
  #|   return rec;
  #| }

///|
/// Parse an href path string against a `UiRoutes` union (`None` if no route matches).
///
/// - **Extension**: Nullable route parser wrapper over `@effect/ui/Route.Union.parse`.
pub fn UiRoutes::parse(self : UiRoutes, href : String) -> MatchedRoute? {
  let raw = ffi_routes_parse(@ffi.js(self), href)
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_routes_parse(routes : @ffi.Js, href : String) -> @ffi.Js =
  #| (routes, href) => {
  #|   const opt = routes.parse(href);
  #|   return opt && opt._tag === "Some" ? opt.value : undefined;
  #| }

///|
/// Print a `MatchedRoute` back into its canonical URL path string.
///
/// - **Extension**: Canonical URL printer wrapper over `@effect/ui/Route.Union.print`.
pub fn UiRoutes::print(self : UiRoutes, route : MatchedRoute) -> String {
  ffi_routes_print(@ffi.js(self), @ffi.js(route))
}

///|
extern "js" fn ffi_routes_print(routes : @ffi.Js, route : @ffi.Js) -> String =
  #| (routes, route) => routes.print(route)

///|
/// Read the variant `_tag` of a `MatchedRoute`.
///
/// - **Extension**: Tag accessor on decoded `MatchedRoute`.
pub fn MatchedRoute::tag(self : MatchedRoute) -> String {
  ffi_matched_tag(@ffi.js(self))
}

///|
/// Read a named route parameter from `MatchedRoute.params`, if present.
///
/// - **Extension**: Parameter accessor on decoded `MatchedRoute`.
pub fn MatchedRoute::param(self : MatchedRoute, name : String) -> String? {
  let raw = ffi_matched_param(@ffi.js(self), name)
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_matched_tag(r : @ffi.Js) -> String =
  #| (r) => String(r._tag ?? "")

///|
extern "js" fn ffi_matched_param(r : @ffi.Js, name : String) -> @ffi.Js =
  #| (r, name) => r && r.params && r.params[name] !== undefined ? String(r.params[name]) : undefined

///|
/// Build a bi-directional `TypedRoutes[R]` router backed by MoonBit decode/encode codecs.
///
/// - **Extension**: Idiomatic ADT router constructor over `UiRoutes::union`.
pub fn[R] TypedRoutes::make(
  routes : ArrayView[(String, UiRoute)],
  decode~ : (MatchedRoute) -> R?,
  encode~ : (R) -> MatchedRoute,
) -> TypedRoutes[R] {
  { raw: UiRoutes::union(routes), decode, encode, }
}

///|
/// Parse an href string directly into a typed route `R?`.
///
/// - **Extension**: ADT route parser on `TypedRoutes`.
pub fn[R] TypedRoutes::parse(self : TypedRoutes[R], href : String) -> R? {
  match self.raw.parse(href) {
    Some(m) => (self.decode)(m)
    None => None
  }
}

///|
/// Encode a typed route `R` back into its canonical URL string.
///
/// - **Extension**: Canonical ADT route printer on `TypedRoutes`.
pub fn[R] TypedRoutes::print(self : TypedRoutes[R], route : R) -> String {
  self.raw.print((self.encode)(route))
}

///|
/// Print a typed route `R` to its URL path string (alias for `TypedRoutes::print`, matching upstream `Route.href`).
///
/// - **Extension**: Typed route href formatter over `TypedRoutes::print`.
pub fn[R] TypedRoutes::href(self : TypedRoutes[R], route : R) -> String {
  self.print(route)
}

///|
/// Provide an in-memory `Router` Layer initialized to the canonical URL of `initial`.
///
/// - **Extension**: Typed initial-route memory Layer helper on `TypedRoutes`.
pub fn[R, E, RIn] TypedRoutes::memory_layer(
  self : TypedRoutes[R],
  initial : R,
  restore? : Bool,
) -> @Effect.Layer[RouterProvided, E, RIn] {
  router_memory_layer(self.raw, initial_url=self.print(initial), restore?)
}

///|
/// Read and decode the current URL route from `Router`. Returns `None` only when `decode` rejects the
/// matched route; upstream `Router.currentRoute` dies (defect) if the URL matches no route in the union.
///
/// - **Extension**: Typed current-route Effect reader on `TypedRoutes`.
pub fn[R, E, Env : HasRouter] TypedRoutes::current(
  self : TypedRoutes[R],
) -> @Effect.Effect[R?, E, Env] {
  router_current(self.raw).map(self.decode)
}

///|
/// Provide a static SSR `Router` Layer fixed at the canonical URL of `initial`.
///
/// - **Extension**: Typed static-route SSR Layer helper on `TypedRoutes`.
pub fn[R, E, RIn] TypedRoutes::static_layer(
  self : TypedRoutes[R],
  initial : R,
) -> @Effect.Layer[RouterProvided, E, RIn] {
  router_static_layer(self.raw, url=self.print(initial))
}

///|
/// Issue a typed `Push` navigation command for route `R`.
///
/// - **Extension**: Typed Push Command helper on `TypedRoutes`.
pub fn[R, Env : HasPush] TypedRoutes::push(
  self : TypedRoutes[R],
  route : R,
) -> IssuedCmd[String, Env] {
  let _cap : (Env) -> @Effect.Provided[Push] = HasPush::push_cap
  ignore(_cap)
  ffi_router_push_exec(@ffi.js(self.raw), @ffi.js((self.encode)(route))).cast()
}

///|
/// Issue a typed `Replace` navigation command for route `R`.
///
/// - **Extension**: Typed Replace Command helper on `TypedRoutes`.
pub fn[R, Env : HasReplace] TypedRoutes::replace(
  self : TypedRoutes[R],
  route : R,
) -> IssuedCmd[String, Env] {
  let _cap : (Env) -> @Effect.Provided[Replace] = HasReplace::replace_cap
  ignore(_cap)
  @ffi.js(
    ffi_router_replace(@ffi.js(self.raw), @ffi.js((self.encode)(route)).cast()),
  ).cast()
}

///|
/// Read and decode the current URL route from `Router`, falling back to `fallback` if `decode` returns `None`.
///
/// - **Extension**: Fallback-safe current-route Effect reader on `TypedRoutes`.
pub fn[R, E, Env : HasRouter] TypedRoutes::current_or(
  self : TypedRoutes[R],
  fallback : R,
) -> @Effect.Effect[R, E, Env] {
  self
  .current()
  .map(fn(opt) {
    match opt {
      Some(r) => r
      None => fallback
    }
  })
}

///|
/// Subscribe to typed route changes from `Router`, suppressing duplicate initial delivery.
///
/// - **Extension**: Typed route change Subscription helper over `@effect/ui/Router.subscription`.
pub fn[R, Msg, Env : HasRouter] TypedRoutes::subscription(
  self : TypedRoutes[R],
  held : R,
  to_msg : (R) -> Msg,
  on_unmatched? : (String) -> Msg,
) -> SubItem[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  let raw = self.raw
  let decode = self.decode
  router_route_sub(raw, (self.encode)(held), fn(matched) -> Msg? {
    match decode(matched) {
      Some(r) => Some(to_msg(r))
      None =>
        match on_unmatched {
          Some(cb) => Some(cb(raw.print(matched)))
          None => None
        }
    }
  }).filter_map(fn(m) { m })
}

///|
/// Subscribe to typed route changes from `Router`, delivering `Some(route)` on matched routes and `None` when `decode` returns `None`.
///
/// - **Extension**: Optional typed route-change Subscription helper over `@effect/ui/Router.subscription`.
pub fn[R, Msg, Env : HasRouter] TypedRoutes::subscription_opt(
  self : TypedRoutes[R],
  held : R,
  to_msg : (R?) -> Msg,
) -> SubItem[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  let raw = self.raw
  let decode = self.decode
  router_route_sub(raw, (self.encode)(held), fn(matched) {
    to_msg(decode(matched))
  })
}

///|
/// Unwrap the underlying untyped `UiRoutes`.
///
/// - **Extension**: Zero-cost bridge to `UiRoutes`.
pub fn[R] TypedRoutes::raw(self : TypedRoutes[R]) -> UiRoutes {
  self.raw
}

///|
/// Provide an in-memory Router Layer backed by `routes` starting at `initial_url`.
///
/// - **Extension**: In-memory Router Layer builder over `@effect/ui/Router.memory`.
pub fn[E, RIn] router_memory_layer(
  routes : UiRoutes,
  initial_url~ : String = "/",
  restore? : Bool,
) -> @Effect.Layer[RouterProvided, E, RIn] {
  let rest = match restore {
    Some(r) => @ffi.js(r)
    None => @ffi.ffi_undefined()
  }
  ffi_router_memory(ffi_router_memory_opts(@ffi.js(routes), initial_url, rest)).cast()
}

///|
#module("effect/ui/Router")
extern "js" fn ffi_router_memory(opts : @ffi.Js) -> @ffi.Js = "memory"

///|
/// Provide a static Router Layer backed by `routes` fixed at `url` (for server rendering).
///
/// - **Extension**: Static Router Layer builder over `@effect/ui/Router.static`.
pub fn[E, RIn] router_static_layer(
  routes : UiRoutes,
  url~ : String = "/",
) -> @Effect.Layer[RouterProvided, E, RIn] {
  ffi_router_static_(
    ffi_router_memory_opts(@ffi.js(routes), url, @ffi.ffi_undefined()).cast(),
  ).cast()
}

///|
extern "js" fn ffi_router_memory_opts(
  routes : @ffi.Js,
  url : String,
  restore : @ffi.Js,
) -> @ffi.Js =
  #| (routes, url, restore) => {
  #|   const o = { routes, url };
  #|   if (restore !== undefined) o.restore = restore;
  #|   return o;
  #| }

///|
/// Issue a typed Router `Push` command navigating to a `MatchedRoute`.
///
/// - **Extension**: Typed Push command helper over `@effect/ui/Router.push`.
pub fn[Env : HasPush] router_push_route(
  route : MatchedRoute,
) -> IssuedCmd[String, Env] {
  let _cap : (Env) -> @Effect.Provided[Push] = HasPush::push_cap
  ignore(_cap)
  ffi_router_push_exec(@ffi.ffi_undefined(), @ffi.js(route)).cast()
}

///|
#module("effect/ui/Router")
extern "js" fn ffi_router_push_exec(
  routes : @ffi.Js,
  route : @ffi.Js,
) -> @ffi.Js = "push"

///|
/// Issue a typed Router `Replace` command replacing the current history entry with `MatchedRoute`.
///
/// - **Extension**: Typed Replace command helper over `@effect/ui/Router.replace`.
pub fn[Env : HasReplace] router_replace_route(
  route : MatchedRoute,
) -> IssuedCmd[String, Env] {
  let _cap : (Env) -> @Effect.Provided[Replace] = HasReplace::replace_cap
  ignore(_cap)
  @ffi.js(ffi_router_replace(@ffi.ffi_undefined(), @ffi.js(route).cast())).cast()
}

///|
/// Issue an upstream `@effect/ui/Router/Back` command (`Router.Back.make({})`) moving back one history entry.
/// Resolves with `"navigated"` or `"blocked"`.
///
/// - **Extension**: Typed Back command helper over upstream `@effect/ui/Router.Back`.
pub fn[Env : HasBack] router_back_cmd() -> IssuedCmd[String, Env] {
  let _cap : (Env) -> @Effect.Provided[Back] = HasBack::back_cap
  ignore(_cap)
  @ffi.ffi_router_back_make().cast()
}

///|
/// Issue an upstream `@effect/ui/Router/Forward` command (`Router.Forward.make({})`) moving forward one history entry.
/// Resolves with `"navigated"` or `"blocked"`.
///
/// - **Extension**: Typed Forward command helper over upstream `@effect/ui/Router.Forward`.
pub fn[Env : HasForward] router_forward_cmd() -> IssuedCmd[String, Env] {
  let _cap : (Env) -> @Effect.Provided[Forward] = HasForward::forward_cap
  ignore(_cap)
  @ffi.ffi_router_forward_make().cast()
}

///|
/// Subscribe to route changes from `Router`, mapping each `MatchedRoute` to `Msg`.
///
/// - **Extension**: Typed route-change Subscription helper over `@effect/ui/Router.subscription`.
pub fn[Msg, Env : HasRouter] router_route_sub(
  routes : UiRoutes,
  held : MatchedRoute,
  to_msg : (MatchedRoute) -> Msg,
) -> SubItem[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  ffi_router_subscription(
    @ffi.js(routes),
    @ffi.js(held).cast(),
    @ffi.js(fn(route : @ffi.Js) -> @ffi.Js {
      @ffi.box_value(to_msg(route.cast()))
    }).cast(),
  ).cast()
}

///|
/// Return the Router `currentRoute` Effect reading and parsing the current URL.
///
/// - **Extension**: Current route reader over `@effect/ui/Router.currentRoute`.
pub fn[E, R : HasRouter] router_current(
  routes : UiRoutes,
) -> @Effect.Effect[MatchedRoute, E, R] {
  let _cap : (R) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  ffi_router_current_route(@ffi.js(routes)).cast()
}

///|
#module("effect/ui/Router")
extern "js" fn ffi_router_current_route(routes : @ffi.Js) -> @ffi.Js = "currentRoute"

///|
/// Build a navigation-blocking Subscription (`Router.blocked(key)`).
///
/// - **Extension**: Navigation-blocking subscription helper over `@effect/ui/Router.blocked`.
pub fn[Msg, Env : HasRouter] router_blocked_sub(
  key : String,
) -> SubItem[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  ffi_router_blocked_exec(key).cast()
}

///|
#module("effect/ui/Router")
extern "js" fn ffi_router_blocked_exec(key : String) -> @ffi.Js = "blocked"

///|
#module("effect/Effect")
extern "js" fn ffi_router_eff_promise(f : () -> @ffi.Js) -> @ffi.Js = "promise"

///|
extern "js" fn ffi_router_unsettled_raw(
  make_sub : (String, @ffi.Js) -> @ffi.Js,
  empty_stream : @ffi.Js,
  eff_promise : (() -> @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (() => {
  #|   let cached = undefined;
  #|   let pending = undefined;
  #|   const load = () => {
  #|     if (cached !== undefined) return Promise.resolve(cached);
  #|     if (pending === undefined) {
  #|       pending = import("effect/ui/Router").then((m) => {
  #|         cached = m.unsettled;
  #|         return cached;
  #|       });
  #|     }
  #|     return pending;
  #|   };
  #|   return (makeSub, emptyStream, effPromise) => {
  #|     if (cached !== undefined) return cached;
  #|     if (typeof require === "function") {
  #|       cached = require("effect/ui/Router").unsettled;
  #|       return cached;
  #|     }
  #|     const p = load();
  #|     const directSym = Symbol.for("effect/ui/Subscription/direct");
  #|     return Object.assign(makeSub("effect/ui/Router/unsettled", emptyStream), {
  #|       [directSym]: (ctx) => {
  #|         if (cached !== undefined && typeof cached[directSym] === "function") {
  #|           return cached[directSym](ctx);
  #|         }
  #|         let closed = false;
  #|         let release = undefined;
  #|         const initial = effPromise(() =>
  #|           p.then((u) => {
  #|             if (closed || !u || typeof u[directSym] !== "function") return;
  #|             const attached = u[directSym](ctx);
  #|             if (attached && typeof attached.close === "function") release = attached.close;
  #|           })
  #|         );
  #|         return {
  #|           initial,
  #|           close: () => {
  #|             closed = true;
  #|             if (release) {
  #|               const r = release;
  #|               release = undefined;
  #|               r();
  #|             }
  #|           },
  #|         };
  #|       },
  #|     });
  #|   };
  #| })()

///|
/// Defer navigation settlement (`Router.unsettled`) while this subscription is active (`#11261`).
/// Release it from `subscriptions` once destination data finishes loading so scroll, focus,
/// announcements, and `router_settled_sub` run after the destination commits.
///
/// - **Upstream**: `effect/ui/Router.unsettled`
pub fn[Msg, Env : HasRouter] router_unsettled_sub() -> SubItem[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  let empty_stream : @Stream.Stream[Unit, @Effect.NoError, @Effect.NoEnv] = @Stream.Stream::from_array([],
  )
  ffi_router_unsettled_raw(
    fn(k, s) { ffi_sub_make(k, s, @ffi.ffi_undefined()) },
    @ffi.js(empty_stream),
    fn(f) { ffi_router_eff_promise(f) },
  ).cast()
}

///|
/// Information about a navigation attempt intercepted by `router_blocked_on_sub`.
#derive(Eq, Debug)
pub(all) struct BlockedAttempt {
  kind : String
  url : String
}

///|
/// Build a navigation-blocking Subscription (`Router.blocked(key, f)`) that reports each blocked attempt.
///
/// - **Extension**: Navigation-blocking subscription helper with attempt callback over `@effect/ui/Router.blocked`.
pub fn[Msg, Env : HasRouter] router_blocked_on_sub(
  key : String,
  on_blocked : (BlockedAttempt) -> Msg,
) -> SubItem[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  ffi_router_blocked_with_cb(key, fn(attempt : @ffi.Js) -> @ffi.Js {
    let kind = ffi_attempt_kind(attempt)
    let url = ffi_attempt_url(attempt)
    @ffi.box_value(on_blocked({ kind, url, }))
  }).cast()
}

///|
#module("effect/ui/Router")
extern "js" fn ffi_router_blocked_with_cb(
  key : String,
  cb : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "blocked"

///|
extern "js" fn ffi_attempt_kind(a : @ffi.Js) -> String =
  #| (a) => String(a?._tag ?? a?.kind ?? "")

///|
extern "js" fn ffi_attempt_url(a : @ffi.Js) -> String =
  #| (a) => String(a?.url ?? "")

///|
/// A settled navigation event emitted by `router_settled_sub` (`Router.Settled`).
#derive(Eq, Debug)
pub(all) struct SettledNav {
  url : String
  from : String
  index : Int32
  quiet : Bool
  scroll : Bool
}

///|
/// Subscribe to `router.settled` events (replaying the latest settled navigation, then emitting subsequent settles).
///
/// - **Extension**: Typed subscription over `Router.settled` stream.
pub fn[Msg, Env : HasRouter] router_settled_sub(
  on_settled : (SettledNav) -> Msg,
) -> SubItem[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[Router] = HasRouter::router_cap
  ignore(_cap)
  SubItem::make("@opraying/effect-ui/Router/settled", fn() {
    let r_eff : @Effect.Effect[Router, @Effect.NoError, Env] = router()
    let stream_eff = @ffi.js(
      r_eff.map(fn(r) { ffi_router_get_settled(@ffi.js(r)) }),
    )
    let raw_stream = ffi_stream_unwrap_raw(stream_eff)
    let mapped : @Stream.Stream[Msg, @Effect.NoError, Env] = ffi_stream_map_raw(
      raw_stream,
      fn(s : @ffi.Js) -> @ffi.Js {
        @ffi.js(
          on_settled({
            url: ffi_settled_url(s),
            from: ffi_settled_from(s),
            index: @ffi.ffi_to_int32(ffi_settled_index_raw(s)),
            quiet: ffi_settled_quiet(s),
            scroll: ffi_settled_scroll(s),
          }),
        )
      },
    ).cast()
    mapped
  })
}

///|
#module("effect/Stream")
extern "js" fn ffi_stream_map_raw(
  stream : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "map"

///|
#module("effect/Stream")
extern "js" fn ffi_stream_unwrap_raw(eff : @ffi.Js) -> @ffi.Js = "unwrap"

///|
extern "js" fn ffi_router_get_settled(r : @ffi.Js) -> @ffi.Js =
  #| (r) => r.settled

///|
extern "js" fn ffi_settled_url(s : @ffi.Js) -> String =
  #| (s) => String(s?.location?.url ?? "")

///|
extern "js" fn ffi_settled_from(s : @ffi.Js) -> String =
  #| (s) => String(s?.from ?? "")

///|
extern "js" fn ffi_settled_index_raw(s : @ffi.Js) -> @ffi.Js =
  #| (s) => (s?.index ?? 0) | 0

///|
extern "js" fn ffi_settled_quiet(s : @ffi.Js) -> Bool =
  #| (s) => Boolean(s?.quiet)

///|
extern "js" fn ffi_settled_scroll(s : @ffi.Js) -> Bool =
  #| (s) => Boolean(s?.scroll)

///|
/// A single entry on a `RouterStack[R]` (`@effect/ui/RouterStack.Entry`).
#derive(Eq, Debug)
pub(all) struct StackEntry[R] {
  key : String
  route : R
}

///|
/// Immutable screen stack over typed routes `R` (`@effect/ui/RouterStack.Stack`).
#derive(Eq, Debug)
pub struct RouterStack[R] {
  priv next_seq : Int32
  priv stack : Array[StackEntry[R]]
}

///|
/// Create a `RouterStack[R]` seeded with `initial` as the root screen.
///
/// - **Extension**: Pure-MoonBit screen stack constructor mirroring `@effect/ui/RouterStack`.
pub fn[R] RouterStack::make(initial : R) -> RouterStack[R] {
  { next_seq: 2, stack: [{ key: "screen-1", route: initial, }], }
}

///|
/// Return the currently active top `StackEntry[R]`.
///
/// - **Extension**: Top-entry reader on `RouterStack`.
pub fn[R] RouterStack::current(self : RouterStack[R]) -> StackEntry[R] {
  self.stack[self.stack.length() - 1]
}

///|
/// Return the number of screens currently in the stack.
///
/// - **Extension**: Depth reader on `RouterStack`.
pub fn[R] RouterStack::depth(self : RouterStack[R]) -> Int32 {
  self.stack.length()
}

///|
/// Return `true` when there is a previous screen to pop back to (`depth > 1`).
///
/// - **Extension**: Back-navigation predicate on `RouterStack`.
pub fn[R] RouterStack::can_go_back(self : RouterStack[R]) -> Bool {
  self.stack.length() > 1
}

///|
/// Return a snapshot copy of all entries from root to top.
///
/// - **Extension**: Entry-list accessor on `RouterStack`.
pub fn[R] RouterStack::entries(self : RouterStack[R]) -> Array[StackEntry[R]] {
  self.stack.copy()
}

///|
/// Push a new screen onto the stack.
///
/// - **Extension**: Immutable push transition on `RouterStack`.
pub fn[R] RouterStack::push(self : RouterStack[R], route : R) -> RouterStack[R] {
  let next = self.stack.copy()
  next.push({ key: "screen-" + self.next_seq.to_string(), route, })
  { next_seq: self.next_seq + 1, stack: next, }
}

///|
/// Replace the top screen on the stack with `route`.
///
/// - **Extension**: Immutable replace transition on `RouterStack`.
pub fn[R] RouterStack::replace(
  self : RouterStack[R],
  route : R,
) -> RouterStack[R] {
  let next = self.stack.copy()
  next[next.length() - 1] = {
    key: "screen-" + self.next_seq.to_string(),
    route,
  }
  { next_seq: self.next_seq + 1, stack: next, }
}

///|
/// Pop the top screen if `can_go_back()` is true; otherwise return unchanged.
///
/// - **Extension**: Immutable pop transition on `RouterStack`.
pub fn[R] RouterStack::pop(self : RouterStack[R]) -> RouterStack[R] {
  if self.stack.length() <= 1 {
    return self
  }
  let next = self.stack.copy()
  ignore(next.pop())
  { next_seq: self.next_seq, stack: next, }
}

///|
/// Reset the stack to a single root screen `route`.
///
/// - **Extension**: Immutable reset transition on `RouterStack`.
pub fn[R] RouterStack::reset(
  self : RouterStack[R],
  route : R,
) -> RouterStack[R] {
  {
    next_seq: self.next_seq + 1,
    stack: [{ key: "screen-" + self.next_seq.to_string(), route, }],
  }
}

///|
/// Return the title string stored in a `Head` record, if set.
///
/// - **Extension**: Nullable-safe title reader on `Head`.
pub fn head_get_title(head : Head) -> String? {
  let raw = ffi_head_get_title(@ffi.js(head))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_head_get_title(h : @ffi.Js) -> @ffi.Js =
  #| (h) => h && typeof h.title === "string" ? h.title : undefined

///|
/// Minimum-length validation rule (`Validation.Rule.minLength`).
///
/// - **Extension**: Typed string length rule over `@effect/ui/Validation.Rule.minLength`.
pub fn FormRule::min_length(min : Int32, message? : String) -> FormRule {
  ffi_rule_min_length(
    min.to_double(),
    match message {
      Some(m) => @ffi.js(m)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
/// Maximum-length validation rule (`Validation.Rule.maxLength`).
///
/// - **Extension**: Typed string length rule over `@effect/ui/Validation.Rule.maxLength`.
pub fn FormRule::max_length(max : Int32, message? : String) -> FormRule {
  ffi_rule_max_length(
    max.to_double(),
    match message {
      Some(m) => @ffi.js(m)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
/// Email format validation rule (`Validation.Rule.email`).
///
/// - **Extension**: Email validation rule over `@effect/ui/Validation.Rule.email`.
pub fn FormRule::email(message? : String) -> FormRule {
  ffi_rule_email(
    match message {
      Some(m) => @ffi.js(m)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
/// Custom predicate validation rule returning `message` when `pred(value)` returns `false`.
///
/// - **Extension**: Predicate rule constructor matching `@effect/ui/Validation.Rule`.
pub fn FormRule::custom(pred : (String) -> Bool, message : String) -> FormRule {
  ffi_rule_custom(pred, message).cast()
}

///|
/// Schema-backed validation rule checking whether a string decodes cleanly via `AnySchema`.
///
/// - **Extension**: Effect Schema rule wrapper over `@effect/ui/Validation.Rule.fromSchema`.
pub fn FormRule::from_schema(
  schema : AnySchema[String],
  message : String,
) -> FormRule {
  ffi_rule_from_schema(ffi_schema_decode_option(@ffi.js(schema)), message).cast()
}

///|
/// Define a named string field specification with initial value, optional `required` error, and rules.
///
/// - **Extension**: Field config constructor for `FormValidator::make_strings`.
pub fn form_field(
  name : String,
  initial~ : String = "",
  required? : String,
  rules~ : ArrayView[FormRule] = [],
) -> FormFieldDef {
  let rs = FixedArray::makei(rules.length(), fn(i) { @ffi.js(rules[i]) })
  ffi_form_field_def(
    name,
    initial,
    match required {
      Some(m) => @ffi.js(m)
      None => @ffi.ffi_undefined()
    },
    rs,
  ).cast()
}

///|
/// Construct a `FormValidator` over string form fields using `@effect/ui/Validation.make`.
///
/// - **Extension**: Typed form validation builder over `@effect/ui/Validation`.
pub fn FormValidator::make_strings(
  fields : ArrayView[FormFieldDef],
  mode~ : ValidationMode = OnChange,
  all_errors~ : Bool = false,
) -> FormValidator {
  let arr = FixedArray::makei(fields.length(), fn(i) { @ffi.js(fields[i]) })
  ffi_make_form_validator(
    fn(spec : @ffi.Js, opts : @ffi.Js) -> @ffi.Js {
      ffi_validation_make_raw(spec, opts)
    },
    arr,
    mode.to_js_str(),
    if all_errors {
      "all"
    } else {
      "first"
    },
  ).cast()
}

///|
/// Extract the Effect Schema for serializing `FormState` in URLs, SSR, or component Models.
///
/// - **Extension**: Schema accessor for `Validation.State`.
pub fn FormValidator::state_schema(
  self : FormValidator,
) -> AnySchema[FormState] {
  ffi_val_state_schema(@ffi.js(self)).cast()
}

///|
/// Create the initial `FormState` from all field initial values.
///
/// - **Extension**: Initializer wrapper over `Validation.init`.
pub fn FormValidator::init(self : FormValidator) -> FormState {
  ffi_val_init(@ffi.js(self)).cast()
}

///|
/// Record a user input change for `field` and return the updated `FormState`.
///
/// - **Extension**: Change transition wrapper over `Validation.change`.
pub fn FormValidator::change(
  self : FormValidator,
  state : FormState,
  field : String,
  value : String,
) -> FormState {
  ffi_val_change(@ffi.js(self), @ffi.js(state), field, value).cast()
}

///|
/// Record a blur event for `field` and return the updated `FormState`.
///
/// - **Extension**: Blur transition wrapper over `Validation.blur`.
pub fn FormValidator::blur(
  self : FormValidator,
  state : FormState,
  field : String,
) -> FormState {
  ffi_val_blur(@ffi.js(self), @ffi.js(state), field).cast()
}

///|
/// Mark the form submitted, returning `(next_state, is_valid)` so all fields reveal errors when invalid.
///
/// - **Extension**: Submit transition wrapper returning `(FormState, Bool)` validity flag.
pub fn FormValidator::submit(
  self : FormValidator,
  state : FormState,
) -> (FormState, Bool) {
  let next : FormState = ffi_val_submit(@ffi.js(self), @ffi.js(state)).cast()
  (next, self.is_valid(next))
}

///|
/// Return `true` when all fields currently satisfy validation (`!validate(state).invalid`).
///
/// - **Extension**: Aggregate form validity helper over `Validation.validate`.
pub fn FormValidator::is_valid(self : FormValidator, state : FormState) -> Bool {
  self.validate(state).is_valid()
}

///|
/// Run one validation pass over `state` and return a `FormReport` that answers every field query.
/// Prefer this over repeated `FormValidator::field_view` calls when rendering several fields:
/// each `field_view` call validates the whole form again.
///
/// - **Extension**: Single-pass `Validation.validate(state)` snapshot.
pub fn FormValidator::validate(
  self : FormValidator,
  state : FormState,
) -> FormReport {
  ffi_val_validate(@ffi.js(self), @ffi.js(state)).cast()
}

///|
/// Return `true` when every field in this report satisfies validation (`!report.invalid`).
///
/// - **Extension**: Aggregate validity accessor on a `Validation.validate` snapshot.
pub fn FormReport::is_valid(self : FormReport) -> Bool {
  !ffi_report_invalid(@ffi.js(self))
}

///|
/// Derive the `FieldView[String]` algebraic state for `field` from this report without re-validating.
///
/// - **Extension**: ADT field projection over `Validation.validate(state).fields[field]`.
pub fn FormReport::field_view(
  self : FormReport,
  field : String,
) -> FieldView[String] {
  let raw_f = ffi_report_field(@ffi.js(self), field)
  let tag = ffi_val_field_tag(raw_f)
  let val = ffi_val_field_value(raw_f)
  match tag {
    "Valid" => Valid(val)
    "Validating" => Validating(val)
    "Invalid" => {
      let n = @ffi.ffi_to_int32(ffi_val_field_err_len(raw_f))
      let errs = Array::makei(n, fn(i) { ffi_val_field_err_at(raw_f, i) })
      Invalid(val, errs)
    }
    _ => NotValidated(val)
  }
}

///|
/// Derive the `FieldView[String]` algebraic state for `field` at `state`.
///
/// - **Extension**: ADT field projection over `Validation.validate(state).fields[field]`.
pub fn FormValidator::field_view(
  self : FormValidator,
  state : FormState,
  field : String,
) -> FieldView[String] {
  self.validate(state).field_view(field)
}

///|
#module("effect/Schema")
extern "js" fn ffi_schema_decode_option(schema : @ffi.Js) -> @ffi.Js = "decodeOption"

///|
#module("effect/ui/Validation")
extern "js" fn ffi_validation_make_raw(
  spec : @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "make"

///|
extern "js" fn ffi_rule_min_length(min : Double, msg : @ffi.Js) -> @ffi.Js =
  #| (min, msg) => [(value) => value.length >= min, msg === undefined ? ("Must be at least " + min + " characters") : msg]

///|
extern "js" fn ffi_rule_max_length(max : Double, msg : @ffi.Js) -> @ffi.Js =
  #| (max, msg) => [(value) => value.length <= max, msg === undefined ? ("Must be at most " + max + " characters") : msg]

///|
extern "js" fn ffi_rule_email(msg : @ffi.Js) -> @ffi.Js =
  #| (msg) => [(value) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value), msg === undefined ? "Invalid email address" : msg]

///|
extern "js" fn ffi_rule_custom(
  pred : (String) -> Bool,
  msg : String,
) -> @ffi.Js =
  #| (pred, msg) => [pred, msg]

///|
extern "js" fn ffi_rule_from_schema(
  decode_opt : @ffi.Js,
  msg : String,
) -> @ffi.Js =
  #| (decodeOpt, msg) => [(value) => decodeOpt(value)._tag === "Some", msg]

///|
extern "js" fn ffi_form_field_def(
  name : String,
  initial : String,
  required : @ffi.Js,
  rules : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (name, initial, required, rules) => ({ name, initial, required, rules })

///|
extern "js" fn ffi_make_form_validator(
  make_fn : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  defs : FixedArray[@ffi.Js],
  mode : String,
  errors : String,
) -> @ffi.Js =
  #| (makeFn, defs, mode, errors) => {
  #|   const spec = {};
  #|   const initials = {};
  #|   for (const d of defs) {
  #|     const f = { rules: Array.from(d.rules) };
  #|     if (d.required !== undefined) f.required = d.required;
  #|     spec[d.name] = f;
  #|     initials[d.name] = d.initial;
  #|   }
  #|   return { validator: makeFn(spec, { mode, errors }), initials };
  #| }

///|
extern "js" fn ffi_val_state_schema(v : @ffi.Js) -> @ffi.Js =
  #| (v) => v.validator.State

///|
extern "js" fn ffi_val_init(v : @ffi.Js) -> @ffi.Js =
  #| (v) => v.validator.init(v.initials)

///|
extern "js" fn ffi_val_change(
  v : @ffi.Js,
  state : @ffi.Js,
  field : String,
  val : String,
) -> @ffi.Js =
  #| (v, s, f, val) => v.validator.change(s, f, val)

///|
extern "js" fn ffi_val_blur(
  v : @ffi.Js,
  state : @ffi.Js,
  field : String,
) -> @ffi.Js =
  #| (v, s, f) => v.validator.blur(s, f)

///|
extern "js" fn ffi_val_submit(v : @ffi.Js, state : @ffi.Js) -> @ffi.Js =
  #| (v, s) => v.validator.submit(s)

///|
extern "js" fn ffi_val_validate(v : @ffi.Js, state : @ffi.Js) -> @ffi.Js =
  #| (v, s) => v.validator.validate(s)

///|
extern "js" fn ffi_report_invalid(report : @ffi.Js) -> Bool =
  #| (r) => Boolean(r.invalid)

///|
extern "js" fn ffi_report_field(report : @ffi.Js, field : String) -> @ffi.Js =
  #| (r, f) => r.fields[f]

///|
extern "js" fn ffi_val_field_tag(f : @ffi.Js) -> String =
  #| (f) => f && f._tag ? String(f._tag) : "NotValidated"

///|
extern "js" fn ffi_val_field_value(f : @ffi.Js) -> String =
  #| (f) => f && typeof f.value === "string" ? f.value : ""

///|
extern "js" fn ffi_val_field_err_len(f : @ffi.Js) -> @ffi.Js =
  #| (f) => f && Array.isArray(f.errors) ? f.errors.length : 0

///|
extern "js" fn ffi_val_field_err_at(f : @ffi.Js, i : Int32) -> String =
  #| (f, i) => String(f.errors[i] ?? "")
