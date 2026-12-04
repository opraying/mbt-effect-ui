/// - **Overlay**: builder-values — Real browser History router Layers (`BrowserRouterOptionsHandle`, `browser_router`, `typed_browser_router`) and typed DOM Subscription Handler constructors over `@effect/ui/html/{BrowserRouter, HtmlSubscription}`.

///|
extern "js" fn ffi_browser_router_opts(
  routes : @ffi.Js,
  base : @ffi.Js,
  scroll : @ffi.Js,
  announce : @ffi.Js,
  focus : @ffi.Js,
  restore : @ffi.Js,
  warn_on_unload : @ffi.Js,
  window : @ffi.Js,
) -> @ffi.Js =
  #| (routes, base, scroll, announce, focus, restore, warnOnUnload, win) => {
  #|   const opts = { routes };
  #|   if (base !== undefined) opts.base = base;
  #|   if (scroll !== undefined) opts.scroll = scroll;
  #|   if (announce !== undefined) opts.announce = announce;
  #|   if (focus !== undefined) opts.focus = focus;
  #|   if (restore !== undefined) opts.restore = restore;
  #|   if (warnOnUnload !== undefined) opts.warnOnUnload = warnOnUnload;
  #|   if (win !== undefined) opts.window = win;
  #|   return opts;
  #| }

///|
/// Build options for `browser_router_layer` and `browser_router_layer_hash`.
///
/// - **Extension**: Constructor for `@effect/ui/html/BrowserRouter.Options`.
pub fn BrowserRouterOptionsHandle::make(
  routes : @Ui.UiRoutes,
  base? : String,
  scroll? : Bool,
  announce? : Bool,
  focus? : Bool,
  restore? : Bool,
  warn_on_unload? : Bool,
  window? : DomWindow,
) -> BrowserRouterOptionsHandle {
  ffi_browser_router_opts(
    @ffi.js(routes),
    match base {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
    match scroll {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    match announce {
      Some(a) => @ffi.js(a)
      None => @ffi.ffi_undefined()
    },
    match focus {
      Some(f) => @ffi.js(f)
      None => @ffi.ffi_undefined()
    },
    match restore {
      Some(r) => @ffi.js(r)
      None => @ffi.ffi_undefined()
    },
    match warn_on_unload {
      Some(w) => @ffi.js(w)
      None => @ffi.ffi_undefined()
    },
    match window {
      Some(w) => @ffi.js(w)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
/// Provide a real browser History Router Layer (`@Ui.RouterProvided`) over `window.history` paths.
///
/// - **Extension**: Browser path Router Layer builder over `@effect/ui/html/BrowserRouter.layer`.
pub fn[E, RIn] browser_router(
  routes : @Ui.UiRoutes,
  base? : String,
  scroll? : Bool,
  announce? : Bool,
  focus? : Bool,
  restore? : Bool,
  warn_on_unload? : Bool,
  window? : DomWindow,
) -> @Effect.Layer[@Ui.RouterProvided, E, RIn] {
  let opts = BrowserRouterOptionsHandle::make(
    routes,
    base?,
    scroll?,
    announce?,
    focus?,
    restore?,
    warn_on_unload?,
    window?,
  )
  @Effect.unsafe_layer_from_js(ffi_browser_router_layer(opts))
}

///|
/// Provide a real browser Hash Router Layer (`@Ui.RouterProvided`) storing routes in `location.hash`.
///
/// - **Extension**: Browser hash Router Layer builder over `@effect/ui/html/BrowserRouter.layerHash`.
pub fn[E, RIn] browser_router_hash(
  routes : @Ui.UiRoutes,
  scroll? : Bool,
  announce? : Bool,
  focus? : Bool,
  restore? : Bool,
  warn_on_unload? : Bool,
  window? : DomWindow,
) -> @Effect.Layer[@Ui.RouterProvided, E, RIn] {
  let opts = BrowserRouterOptionsHandle::make(
    routes,
    scroll?,
    announce?,
    focus?,
    restore?,
    warn_on_unload?,
    window?,
  )
  @Effect.unsafe_layer_from_js(ffi_browser_router_layer_hash(opts))
}

///|
/// Provide a real browser History Router Layer for typed ADT routes `TypedRoutes[R]`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/BrowserRouter.layer`.
pub fn[Route, E, RIn] typed_browser_router(
  routes : @Ui.TypedRoutes[Route],
  base? : String,
  scroll? : Bool,
  announce? : Bool,
  focus? : Bool,
  restore? : Bool,
  warn_on_unload? : Bool,
  window? : DomWindow,
) -> @Effect.Layer[@Ui.RouterProvided, E, RIn] {
  browser_router(
    routes.raw(),
    base?,
    scroll?,
    announce?,
    focus?,
    restore?,
    warn_on_unload?,
    window?,
  )
}

///|
/// Provide a real browser Hash Router Layer for typed ADT routes `TypedRoutes[Route]`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/BrowserRouter.layerHash`.
pub fn[Route, E, RIn] typed_browser_router_hash(
  routes : @Ui.TypedRoutes[Route],
  scroll? : Bool,
  announce? : Bool,
  focus? : Bool,
  restore? : Bool,
  warn_on_unload? : Bool,
  window? : DomWindow,
) -> @Effect.Layer[@Ui.RouterProvided, E, RIn] {
  browser_router_hash(
    routes.raw(),
    scroll?,
    announce?,
    focus?,
    restore?,
    warn_on_unload?,
    window?,
  )
}

///|
/// Wrap a constant MoonBit message `Msg` as an untyped HTML Subscription `Handler`.
/// Prefer typed wrappers (`on_document_event`, `on_window_event`, `on_custom_event_typed`).
///
/// - **Extension**: Constant message constructor for `@effect/ui/View.Handler`.
pub fn[Msg] Handler::unsafe_from_msg(msg : Msg) -> Handler {
  @ffi.box_value(msg).cast()
}

///|
/// Wrap a predicate/decoder callback on `@Ui.DomEventPayload` into an untyped HTML Subscription `Handler`.
/// Prefer typed wrappers (`on_document_event`, `on_window_event`, `on_custom_event_typed`).
///
/// - **Extension**: Callback constructor for `@effect/ui/View.Handler`.
pub fn[Msg] Handler::unsafe_from_fn(
  f : (@Ui.DomEventPayload) -> Msg?,
) -> Handler {
  @ffi.js(fn(ev : @ffi.Js) -> @ffi.Js {
    match f(ev.cast()) {
      Some(m) => @ffi.box_value(m)
      None => @ffi.ffi_undefined()
    }
  }).cast()
}

///|
/// Subscribe to a document event (e.g. `"keydown"`, `"click"`) and decode payloads into `Msg`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/HtmlSubscription.onDocument`.
pub fn[Msg, R] on_document_event(
  event : String,
  on_event : (@Ui.DomEventPayload) -> Msg?,
  capture? : Bool,
) -> @Ui.SubItem[Msg, R] {
  @ffi.js(
    html_subscription_on_document(
      event,
      Handler::unsafe_from_fn(on_event),
      capture?,
    ),
  ).cast()
}

///|
/// Subscribe to a window event (e.g. `"focus"`, `"blur"`) and decode payloads into `Msg`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/HtmlSubscription.onWindow`.
pub fn[Msg, R] on_window_event(
  event : String,
  on_event : (@Ui.DomEventPayload) -> Msg?,
  capture? : Bool,
) -> @Ui.SubItem[Msg, R] {
  @ffi.js(
    html_subscription_on_window(
      event,
      Handler::unsafe_from_fn(on_event),
      capture?,
    ),
  ).cast()
}

///|
/// Subscribe to a custom document event (`CustomEvent`) and decode payloads into `Msg`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/HtmlSubscription.onCustomEvent`.
pub fn[Msg, R] on_custom_event_typed(
  event : String,
  on_event : (@Ui.DomEventPayload) -> Msg?,
  capture? : Bool,
) -> @Ui.SubItem[Msg, R] {
  @ffi.js(
    html_subscription_on_custom_event(
      event,
      Handler::unsafe_from_fn(on_event),
      capture?,
    ),
  ).cast()
}

///|
/// Subscribe to CSS media query match state changes (`true`/`false`), emitting `Msg`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/HtmlSubscription.onMediaQuery`.
pub fn[Msg, R] on_media_query_change(
  query : String,
  to_msg : (Bool) -> Msg,
) -> @Ui.SubItem[Msg, R] {
  let handler : Handler = @ffi.js(fn(matched : @ffi.Js) -> @ffi.Js {
    @ffi.box_value(to_msg(@ffi.ffi_to_bool(matched)))
  }).cast()
  @ffi.js(html_subscription_on_media_query(query, handler)).cast()
}

///|
/// Subscribe to tab visibility changes (`true` when visible), emitting `Msg`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/HtmlSubscription.onVisibility`.
pub fn[Msg, R] on_visibility_change(
  to_msg : (Bool) -> Msg,
) -> @Ui.SubItem[Msg, R] {
  let handler : Handler = @ffi.js(fn(visible : @ffi.Js) -> @ffi.Js {
    @ffi.box_value(to_msg(@ffi.ffi_to_bool(visible)))
  }).cast()
  @ffi.js(html_subscription_on_visibility(handler)).cast()
}

///|
/// Subscribe to browser online/offline connectivity changes (`true` when online), emitting `Msg`.
///
/// - **Extension**: Typed wrapper over `@effect/ui/html/HtmlSubscription.onConnectivity`.
pub fn[Msg, R] on_connectivity_change(
  to_msg : (Bool) -> Msg,
) -> @Ui.SubItem[Msg, R] {
  let handler : Handler = @ffi.js(fn(online : @ffi.Js) -> @ffi.Js {
    @ffi.box_value(to_msg(@ffi.ffi_to_bool(online)))
  }).cast()
  @ffi.js(html_subscription_on_connectivity(handler)).cast()
}
