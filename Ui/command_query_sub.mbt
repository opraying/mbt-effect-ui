/// - **Overlay**: raii-async — Typed Command definitions, Queries, and Subscriptions over @effect/ui.

///|
/// An issued Command instance ready to be scheduled by `Step::run`.
#external
pub type IssuedCmd[Msg, R]

///|
/// A reusable Command definition created with `CmdDef::define`.
#external
pub type CmdDef[Args, A, R]

///|
/// A defined shared Query backed by `@effect/ui/Query.Service`.
#external
pub type QueryKey[Args, A, E, R]

///|
/// A keyed Subscription stream returned from a component's `subscriptions` callback.
#external
pub type SubItem[Msg, R]

///|
/// Define a named Command whose Effect body transforms `Args` into `A` (usually a message).
///
/// - **Extension**: Typed polymorphic Command builder wrapping `@effect/ui/Command.make`.
pub fn[Args, A, R] CmdDef::make(
  name : String,
  run : (Args) -> @Effect.Effect[A, @Effect.NoError, R],
  mode~ : String = "concurrent",
) -> CmdDef[Args, A, R] {
  ffi_command_define(name, mode, fn(args : @ffi.Js) -> @ffi.Js {
    @ffi.js(run(args.cast()))
  }).cast()
}

///|
#module("@effect/ui/Command")
extern "js" fn ffi_command_make(
  name : String,
  options : @ffi.Js,
  body : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "make"

///|
#module("effect/SchemaRepresentation")
extern "js" fn ffi_schema_from_repr(doc : @ffi.Js, rev : @ffi.Js) -> @ffi.Js = "fromRepresentation"

///|
extern "js" fn ffi_any_repr_doc() -> @ffi.Js =
  #| () => ({ representation: { _tag: "Any", checks: [] }, references: {} })

///|
extern "js" fn ffi_empty_revivers() -> @ffi.Js =
  #| () => ({ revivers: [] })

///|
fn ffi_effect_schema_any() -> @ffi.Js {
  ffi_schema_from_repr(ffi_any_repr_doc(), ffi_empty_revivers())
}

///|
fn ffi_command_define(
  name : String,
  mode : String,
  body : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js {
  let opts = ffi_cmd_opts(ffi_effect_schema_any(), mode)
  ffi_command_make(name, opts, body)
}

///|
extern "js" fn ffi_cmd_opts(schema_any : @ffi.Js, mode : String) -> @ffi.Js =
  #| (anySchema, mode) => ({ args: anySchema, mode })

///|
/// Issue a defined Command with concrete arguments.
///
/// - **Extension**: Typed Command invocation wrapper over `@effect/ui/Command.make`.
pub fn[Args, A, R] CmdDef::issue(
  self : CmdDef[Args, A, R],
  args : Args,
) -> IssuedCmd[A, R] {
  ffi_cmd_call(@ffi.js(self), @ffi.js(args)).cast()
}

///|
extern "js" fn ffi_cmd_call(def : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (def, args) => def.make(args)

///|
/// Map the output value/message emitted by an issued Command.
///
/// - **Extension**: Typed Command functor map over `@effect/ui/Command.map`.
pub fn[A, B, R] IssuedCmd::map(
  self : IssuedCmd[A, R],
  f : (A) -> B,
) -> IssuedCmd[B, R] {
  ffi_command_map(@ffi.js(self), fn(a : @ffi.Js) -> @ffi.Js {
    @ffi.js(f(a.cast()))
  }).cast()
}

///|
#module("@effect/ui/Command")
extern "js" fn ffi_command_map(
  cmd : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "map"

///|
/// Wrap an Effect into an ad-hoc `IssuedCmd[Msg, R]`.
///
/// - **Extension**: One-shot Command helper from an Effect returning `Msg`.
pub fn[Msg, R] cmd_from_effect(
  name : String,
  effect : @Effect.Effect[Msg, @Effect.NoError, R],
) -> IssuedCmd[Msg, R] {
  let def : CmdDef[Unit, Msg, R] = CmdDef::make(name, fn(_u) { effect })
  def.issue(())
}

///|
/// Construct a Command that immediately emits a message.
///
/// - **Extension**: Immediate message Command helper.
pub fn[Msg, R] cmd_succeed(msg : Msg) -> IssuedCmd[Msg, R] {
  cmd_from_effect("succeed", @Effect.succeed(msg))
}

///|
/// Interrupt a running `CmdDef` by definition name and optional group key.
///
/// - **Extension**: Typed interruption wrapper over `@effect/ui/Command.interrupt`.
pub fn[Args, A, Msg, R] cmd_interrupt(
  cmd : CmdDef[Args, A, R],
  group_key? : String,
) -> IssuedCmd[Msg, R] {
  ffi_command_interrupt(
    @ffi.js(cmd),
    match group_key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
#module("@effect/ui/Command")
extern "js" fn ffi_command_interrupt(
  cmd : @ffi.Js,
  group_key : @ffi.Js,
) -> @ffi.Js = "interrupt"

///|
/// Wrap an issued typed command into the raw generated `Issued` handle.
///
/// - **Extension**: Zero-cost bridge to generated Command APIs.
pub fn[Msg, R] IssuedCmd::to_raw(self : IssuedCmd[Msg, R]) -> Issued = "%identity"

///|
/// Define a keyed `QueryKey` backed by `@effect/ui/Query.Service` with the given `stale_time` (e.g. `"5 minutes"` or `"Infinity"`).
///
/// - **Extension**: Typed Query definition builder over `@effect/ui/Query.Service`.
pub fn[Args, A, E, R] QueryKey::make(
  name : String,
  stale_time~ : String = "5 minutes",
) -> QueryKey[Args, A, E, R] {
  ffi_build_query_service(
    ffi_query_service_factory(),
    name,
    ffi_effect_schema_any(),
    stale_time,
  ).cast()
}

///|
#module("@effect/ui/Query")
extern "js" fn ffi_query_service_factory() -> @ffi.Js = "Service"

///|
#module("@effect/ui/Query")
extern "js" fn ffi_query_cache_layer() -> @ffi.Js = "layer"

///|
extern "js" fn ffi_build_query_service(
  service_factory : @ffi.Js,
  name : String,
  any_schema : @ffi.Js,
  stale_time : String,
) -> @ffi.Js =
  #| (ServiceFn, name, anySchema, staleTime) => ServiceFn(name, {
  #|   args: anySchema,
  #|   success: anySchema,
  #|   error: anySchema,
  #|   staleTime,
  #| })

///|
/// Build a Query fetcher layer for `QueryKey`, providing the query service for cache reads.
///
/// - **Extension**: Typed Query fetcher Layer builder over `@effect/ui/Query.Service.toLayer`.
pub fn[Args, A, E, R] QueryKey::to_layer(
  self : QueryKey[Args, A, E, R],
  fetcher : (Args) -> @Effect.Effect[A, E, R],
) -> @Effect.Layer[@Effect.NoEnv, Error, R] {
  ffi_query_to_layer(@ffi.js(self), fn(args : @ffi.Js) -> @ffi.Js {
    @ffi.js(fetcher(args.cast()))
  }).cast()
}

///|
extern "js" fn ffi_query_to_layer(
  q : @ffi.Js,
  fetcher : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (q, fetcher) => q.toLayer(fetcher)

///|
/// Read a query entry from the cache (fetching once via its layer if cold or stale).
///
/// - **Extension**: Typed Query cache read wrapper over `@effect/ui/Query.Service.get`.
pub fn[Args, A, E, RC, R : HasCache] QueryKey::get(
  self : QueryKey[Args, A, E, RC],
  args : Args,
) -> @Effect.Effect[A, Error, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_get(@ffi.js(self), @ffi.js(args)).cast()
}

///|
extern "js" fn ffi_query_get(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.get(args)

///|
/// Invalidate one entry or all entries of this query in the `Cache`.
///
/// - **Extension**: Typed Query invalidation wrapper over `@effect/ui/Query.Service.invalidate`.
pub fn[Args, A, E, R] QueryKey::invalidate(
  self : QueryKey[Args, A, E, R],
  args? : Args,
) -> @Effect.Effect[Unit, Error, @Effect.Provided[Cache]] {
  ffi_query_invalidate(
    @ffi.js(self),
    match args {
      Some(a) => @ffi.js(a)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
extern "js" fn ffi_query_invalidate(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => args === undefined ? q.invalidate() : q.invalidate(args)

///|
/// Provide the shared in-memory query cache (`Query.layer()`).
///
/// - **Extension**: Typed Query cache Layer helper over `@effect/ui/Query.layer`.
pub fn query_cache_layer() -> @Effect.Layer[
  @Effect.Provided[Cache],
  Error,
  @Effect.NoEnv,
] {
  ffi_query_cache_layer().cast()
}

///|
/// Construct a keyed Subscription driven by an Effect `Stream`.
///
/// - **Extension**: Typed Stream subscription wrapper over `@effect/ui/Subscription.make`.
pub fn[Msg, R] SubItem::from_stream(
  name : String,
  stream : @Stream.Stream[Msg, @Effect.NoError, R],
  dep_key? : String,
) -> SubItem[Msg, R] {
  ffi_sub_from_stream(
    name,
    @ffi.js(stream),
    match dep_key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
#module("@effect/ui/Subscription")
extern "js" fn ffi_sub_make(
  name : String,
  deps_or_stream : @ffi.Js,
  build : @ffi.Js,
) -> @ffi.Js = "make"

///|
fn ffi_sub_from_stream(
  name : String,
  stream : @ffi.Js,
  dep_key : @ffi.Js,
) -> @ffi.Js {
  if @ffi.ffi_is_nullish(dep_key) {
    ffi_sub_make(name, stream, @ffi.ffi_undefined())
  } else {
    ffi_sub_make(name, dep_key, ffi_const_fn(stream))
  }
}

///|
extern "js" fn ffi_const_fn(val : @ffi.Js) -> @ffi.Js =
  #| (val) => () => val

///|
/// Unwrap a typed `SubItem[Msg, R]` into an untyped `UiAny` handle for interop.
///
/// - **Extension**: Zero-cost bridge to generated Subscription APIs.
pub fn[Msg, R] SubItem::to_raw(self : SubItem[Msg, R]) -> UiAny = "%identity"
