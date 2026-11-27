/// - **Overlay**: builder-values — Route pattern builders, in-memory Router helpers, document Head, and MessageLog helpers over @effect/ui.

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
/// Create a route pattern (`Route.make`), optionally accepting string param names.
///
/// - **Extension**: Route builder wrapper over `@effect/ui/Route.make`.
pub fn UiRoute::make(
  path : String,
  param_names~ : ArrayView[String] = [],
) -> UiRoute {
  if param_names.is_empty() {
    ffi_route_make_plain(path).cast()
  } else {
    let names = FixedArray::makei(param_names.length(), fn(i) { param_names[i] })
    let opts = ffi_route_params_opts(names, @ffi.js(@Schema.string()))
    ffi_route_make_opts(path, opts).cast()
  }
}

///|
#module("@effect/ui/Route")
extern "js" fn ffi_route_make_plain(path : String) -> @ffi.Js = "make"

///|
#module("@effect/ui/Route")
extern "js" fn ffi_route_make_opts(path : String, opts : @ffi.Js) -> @ffi.Js = "make"

///|
extern "js" fn ffi_route_params_opts(
  param_names : FixedArray[String],
  str_schema : @ffi.Js,
) -> @ffi.Js =
  #| (paramNames, strSchema) => {
  #|   const params = {};
  #|   for (const name of paramNames) params[name] = strSchema;
  #|   return { params };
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
#module("@effect/ui/Route")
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
/// Provide an in-memory Router Layer backed by `routes` starting at `initial_url`.
///
/// - **Extension**: In-memory Router Layer builder over `@effect/ui/Router.memory`.
pub fn[E, RIn] router_memory_layer(
  routes : UiRoutes,
  initial_url~ : String = "/",
) -> @Effect.Layer[RouterProvided, E, RIn] {
  ffi_router_memory(ffi_router_memory_opts(@ffi.js(routes), initial_url)).cast()
}

///|
#module("@effect/ui/Router")
extern "js" fn ffi_router_memory(opts : @ffi.Js) -> @ffi.Js = "memory"

///|
extern "js" fn ffi_router_memory_opts(
  routes : @ffi.Js,
  url : String,
) -> @ffi.Js =
  #| (routes, url) => ({ routes, url })

///|
/// Issue a typed Router `Push` command navigating to a `MatchedRoute`.
///
/// - **Extension**: Typed Push command helper over `@effect/ui/Router.push`.
pub fn router_push_route(
  route : MatchedRoute,
) -> IssuedCmd[String, @Effect.Provided[Push]] {
  ffi_router_push_exec(@ffi.js(route)).cast()
}

///|
#module("@effect/ui/Router")
extern "js" fn ffi_router_push_exec(route : @ffi.Js) -> @ffi.Js = "push"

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
#module("@effect/ui/Router")
extern "js" fn ffi_router_current_route(routes : @ffi.Js) -> @ffi.Js = "currentRoute"

///|
/// Build a navigation-blocking Subscription (`Router.blocked(key)`).
///
/// - **Extension**: Navigation-blocking subscription helper over `@effect/ui/Router.blocked`.
pub fn[Msg] router_blocked_sub(
  key : String,
) -> SubItem[Msg, @Effect.Provided[Router]] {
  ffi_router_blocked_exec(key).cast()
}

///|
#module("@effect/ui/Router")
extern "js" fn ffi_router_blocked_exec(key : String) -> @ffi.Js = "blocked"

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
