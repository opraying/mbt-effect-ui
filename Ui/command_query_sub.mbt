/// - **Overlay**: raii-async — Typed Command definitions, Command services, Queries (with AsyncResult/Duration), and Subscriptions over @effect/ui.

///|
/// An issued Command instance ready to be scheduled by `Step::run`.
#external
pub type IssuedCmd[Msg, R]

///|
/// A reusable Command definition created with `CmdDef::make` or `CmdDef::make_stream`.
#external
pub type CmdDef[Args, A, R]

///|
/// A Command service definition created with `CmdService::make` (`@effect/ui/Command.Service`).
#external
pub type CmdService[Args, A, E, R]

///|
/// A defined shared Query backed by `@effect/ui/Query.Service`.
#external
pub type QueryKey[Args, A, E, R]

///|
/// A keyed Subscription stream returned from a component's `subscriptions` callback.
#external
pub type SubItem[Msg, R]

///|
/// Concurrency policy for Commands sharing the same group key.
///
/// - **Extension**: Typed concurrency policy enum matching `@effect/ui/Command.Mode`.
#derive(Eq, Debug)
pub(all) enum CmdMode {
  Concurrent
  Switch
  Queue
}

///|
pub impl Show for CmdMode with fn output(self, logger) {
  logger.write_string(self.to_js_str())
}

///|
fn CmdMode::to_js_str(self : CmdMode) -> String {
  match self {
    Concurrent => "concurrent"
    Switch => "switch"
    Queue => "queue"
  }
}

///|
fn[T] resolve_any_schema(schema : AnySchema[T]?) -> @ffi.Js {
  match schema {
    Some(s) => @ffi.js(s)
    None => @ffi.ffi_schema_any()
  }
}

///|
/// Define a named Command whose Effect body transforms `Args` into `A` (usually a message).
///
/// - **Extension**: Typed polymorphic Command builder wrapping `@effect/ui/Command.make`.
pub fn[Args, A, R] CmdDef::make(
  name : String,
  run : (Args) -> @Effect.Effect[A, @Effect.NoError, R],
  mode~ : CmdMode = Concurrent,
  args_schema? : AnySchema[Args],
) -> CmdDef[Args, A, R] {
  let opts = ffi_cmd_opts(
    resolve_any_schema(args_schema),
    mode.to_js_str(),
    false,
  )
  ffi_command_make(name, opts, fn(args : @ffi.Js) -> @ffi.Js {
    @ffi.js(run(args.cast()))
  }).cast()
}

///|
/// Define a named streaming Command (`stream: true`) whose Stream body emits values `A`.
///
/// - **Extension**: Typed streaming Command builder wrapping `@effect/ui/Command.make`.
pub fn[Args, A, R] CmdDef::make_stream(
  name : String,
  run : (Args) -> @Stream.Stream[A, @Effect.NoError, R],
  mode~ : CmdMode = Concurrent,
  args_schema? : AnySchema[Args],
) -> CmdDef[Args, A, R] {
  let opts = ffi_cmd_opts(
    resolve_any_schema(args_schema),
    mode.to_js_str(),
    true,
  )
  ffi_command_make(name, opts, fn(args : @ffi.Js) -> @ffi.Js {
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
extern "js" fn ffi_cmd_opts(
  args_schema : @ffi.Js,
  mode : String,
  is_stream : Bool,
) -> @ffi.Js =
  #| (argsSchema, mode, isStream) => isStream ? { args: argsSchema, mode, stream: true } : { args: argsSchema, mode }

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
/// Define a Command Service (`@effect/ui/Command.Service`) separating declaration from Effect implementation.
///
/// - **Extension**: Typed `Command.Service` constructor supporting `to_layer` and `issue_match`.
pub fn[Args, A, E, R] CmdService::make(
  key : String,
  mode~ : CmdMode = Concurrent,
  args_schema? : AnySchema[Args],
  success_schema? : AnySchema[A],
  error_schema? : AnySchema[E],
) -> CmdService[Args, A, E, R] {
  let opts = ffi_cmd_service_opts(
    resolve_any_schema(args_schema),
    resolve_any_schema(success_schema),
    resolve_any_schema(error_schema),
    mode.to_js_str(),
  )
  ffi_build_cmd_service(ffi_command_service_factory(), key, opts).cast()
}

///|
#module("@effect/ui/Command")
extern "js" fn ffi_command_service_factory() -> @ffi.Js = "Service"

///|
extern "js" fn ffi_cmd_service_opts(
  args_schema : @ffi.Js,
  success_schema : @ffi.Js,
  error_schema : @ffi.Js,
  mode : String,
) -> @ffi.Js =
  #| (args, success, error, mode) => ({ args, success, error, mode })

///|
extern "js" fn ffi_build_cmd_service(
  factory : @ffi.Js,
  key : String,
  opts : @ffi.Js,
) -> @ffi.Js =
  #| (factory, key, opts) => factory(key, opts)

///|
/// Build a Layer providing the implementation of `CmdService`.
///
/// - **Extension**: Typed Layer builder over `Command.Service.toLayer`.
pub fn[Args, A, E, R] CmdService::to_layer(
  self : CmdService[Args, A, E, R],
  run : (Args) -> @Effect.Effect[A, E, @Effect.NoEnv],
) -> @Effect.Layer[R, Error, @Effect.NoEnv] {
  ffi_cmd_service_to_layer(
    @ffi.js(self),
    @ffi.js(fn(args : @ffi.Js) -> @ffi.Js { @ffi.js(run(args.cast())) }),
  ).cast()
}

///|
/// Build an effectful Layer constructing the `CmdService` handler from dependencies `RImpl`.
///
/// - **Extension**: Typed effectful Layer builder over `Command.Service.toLayer`.
pub fn[Args, A, E, R, RImpl] CmdService::to_layer_effect(
  self : CmdService[Args, A, E, R],
  build : @Effect.Effect[
    (Args) -> @Effect.Effect[A, E, @Effect.NoEnv],
    Error,
    RImpl,
  ],
) -> @Effect.Layer[R, Error, RImpl] {
  let eff = build.map(fn(f) {
    fn(args : @ffi.Js) -> @ffi.Js { @ffi.js(f(args.cast())) }
  })
  ffi_cmd_service_to_layer(@ffi.js(self), @ffi.js(eff)).cast()
}

///|
extern "js" fn ffi_cmd_service_to_layer(
  svc : @ffi.Js,
  fn_or_eff : @ffi.Js,
) -> @ffi.Js =
  #| (svc, fnOrEff) => svc.toLayer(fnOrEff)

///|
/// Issue a `CmdService` command and exhaustively map success `A` and typed error `E` into `Msg`.
///
/// - **Extension**: Typed `Command.match(svc.make(args), { onSuccess, onFailure })` wrapper.
pub fn[Args, A, E, Msg, R] CmdService::issue_match(
  self : CmdService[Args, A, E, R],
  args : Args,
  on_success~ : (A) -> Msg,
  on_failure~ : (E) -> Msg,
) -> IssuedCmd[Msg, R] {
  let unmatched = ffi_cmd_call(@ffi.js(self), @ffi.js(args))
  let opts = ffi_cmd_match_opts(
    fn(a : @ffi.Js) -> @ffi.Js { @ffi.js(on_success(a.cast())) },
    fn(e : @ffi.Js) -> @ffi.Js { @ffi.js(on_failure(e.cast())) },
  )
  ffi_cmd_match(unmatched, opts).cast()
}

///|
#module("@effect/ui/Command")
extern "js" fn ffi_cmd_match(unmatched : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "match"

///|
extern "js" fn ffi_cmd_match_opts(
  on_success : (@ffi.Js) -> @ffi.Js,
  on_failure : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (onSuccess, onFailure) => ({ onSuccess, onFailure })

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
let cached_succeed_def : Ref[@ffi.Js?] = { val: None, }

///|
fn get_succeed_def() -> @ffi.Js {
  match cached_succeed_def.val {
    Some(d) => d
    None => {
      let opts = ffi_cmd_opts(@ffi.ffi_schema_any(), "concurrent", false)
      let def = ffi_command_make("succeed", opts, fn(
        args : @ffi.Js,
      ) -> @ffi.Js {
        let eff : @Effect.Effect[@ffi.Js, @Effect.NoError, @Effect.NoEnv] = @Effect.succeed(
          args,
        )
        @ffi.js(eff)
      })
      cached_succeed_def.val = Some(def)
      def
    }
  }
}

///|
/// Construct a Command that immediately emits a message (using a shared cached definition).
///
/// - **Extension**: Zero-definition-alloc immediate message Command helper.
pub fn[Msg, R] cmd_succeed(msg : Msg) -> IssuedCmd[Msg, R] {
  ffi_cmd_call(get_succeed_def(), @ffi.js(msg)).cast()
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
/// Define a keyed `QueryKey` backed by `@effect/ui/Query.Service` with `@Effect.Duration` `stale_time` (defaults to 5 minutes).
///
/// - **Extension**: Typed Query definition builder over `@effect/ui/Query.Service`.
pub fn[Args, A, E, R] QueryKey::make(
  name : String,
  stale_time~ : @Effect.Duration = @Effect.Duration::minutes(5),
  args_schema? : AnySchema[Args],
  value_schema? : AnySchema[A],
  error_schema? : AnySchema[E],
) -> QueryKey[Args, A, E, R] {
  ffi_build_query_service(
    ffi_query_service_factory(),
    name,
    resolve_any_schema(args_schema),
    resolve_any_schema(value_schema),
    resolve_any_schema(error_schema),
    @ffi.js(stale_time),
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
  args_schema : @ffi.Js,
  success_schema : @ffi.Js,
  error_schema : @ffi.Js,
  stale_time : @ffi.Js,
) -> @ffi.Js =
  #| (ServiceFn, name, args, success, error, staleTime) => ServiceFn(name, {
  #|   args,
  #|   success,
  #|   error,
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
    @ffi.js(fetcher(@ffi.ffi_unbox_msg(args).cast()))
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
/// Inspect the current cached `AsyncResult[A, E]` without triggering a fetch.
///
/// - **Extension**: Typed non-fetching cache peek returning `@Atom.AsyncResult[A, E]`.
pub fn[Args, A, E, RC, Err, R : HasCache] QueryKey::peek(
  self : QueryKey[Args, A, E, RC],
  args : Args,
) -> @Effect.Effect[@Atom.AsyncResult[A, E], Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_peek(@ffi.js(self), @ffi.js(args)).cast()
}

///|
extern "js" fn ffi_query_peek(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.peek(args)

///|
/// Stream every `@Atom.AsyncResult[A, E]` state transition for `args`.
///
/// - **Extension**: Typed reactive Query watcher over `@effect/ui/Query.Service.changes`.
pub fn[Args, A, E, RC, Err, R : HasCache] QueryKey::changes(
  self : QueryKey[Args, A, E, RC],
  args : Args,
) -> @Stream.Stream[@Atom.AsyncResult[A, E], Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_changes(@ffi.js(self), @ffi.js(args)).cast()
}

///|
extern "js" fn ffi_query_changes(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.changes(args)

///|
/// Trigger a background fetch if `args` is cold or stale.
///
/// - **Extension**: Typed Query prefetch wrapper over `@effect/ui/Query.Service.prefetch`.
pub fn[Args, A, E, RC, Err, R : HasCache] QueryKey::prefetch(
  self : QueryKey[Args, A, E, RC],
  args : Args,
) -> @Effect.Effect[Unit, Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_prefetch(@ffi.js(self), @ffi.js(args)).cast()
}

///|
extern "js" fn ffi_query_prefetch(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.prefetch(args)

///|
/// Build an optimistic cache `Patch` for `args` over `@effect/ui/Query.Service.patch`.
///
/// - **Extension**: Typed optimistic cache patch builder.
pub fn[Args, A, E, R] QueryKey::patch(
  self : QueryKey[Args, A, E, R],
  args : Args,
  f : (A) -> A,
) -> Patch {
  ffi_query_patch(@ffi.js(self), @ffi.js(args), fn(v : @ffi.Js) -> @ffi.Js {
    @ffi.js(f(v.cast()))
  }).cast()
}

///|
extern "js" fn ffi_query_patch(
  q : @ffi.Js,
  args : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (q, args, f) => q.patch(args, f)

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
/// Self-contained Query definition paired with its fetcher function for single-step cache layer setup.
pub struct BoundQuery[Args, A, E, RFetch] {
  priv key : QueryKey[Args, A, E, RFetch]
  priv fetcher : (Args) -> @Effect.Effect[A, E, RFetch]
}

///|
/// Define a self-contained `BoundQuery` pairing a `QueryKey` with its fetcher.
///
/// - **Extension**: Self-contained Query + fetcher constructor.
pub fn[Args, A, E, RFetch] BoundQuery::make(
  name : String,
  fetcher : (Args) -> @Effect.Effect[A, E, RFetch],
  stale_time~ : @Effect.Duration = @Effect.Duration::minutes(5),
  args_schema? : AnySchema[Args],
  value_schema? : AnySchema[A],
  error_schema? : AnySchema[E],
) -> BoundQuery[Args, A, E, RFetch] {
  let key : QueryKey[Args, A, E, RFetch] = QueryKey::make(
    name,
    stale_time~,
    args_schema?,
    value_schema?,
    error_schema?,
  )
  { key, fetcher, }
}

///|
/// Build a combined `Cache` + fetcher `Layer` for this `BoundQuery`.
///
/// - **Extension**: Combined `Query.layer()` + `toLayer` builder on `BoundQuery`.
pub fn[Args, A, E, RFetch] BoundQuery::into_cache_layer(
  self : BoundQuery[Args, A, E, RFetch],
) -> @Effect.Layer[@Effect.Provided[Cache], Error, RFetch] {
  query_cache_layer()
  .relax()
  .merge2(self.key.to_layer(self.fetcher), fn(cache, _) { cache })
}

///|
/// Read a `BoundQuery` entry from `Cache`.
///
/// - **Extension**: Typed cache read delegating to `QueryKey::get`.
pub fn[Args, A, E, RFetch, R : HasCache] BoundQuery::get(
  self : BoundQuery[Args, A, E, RFetch],
  args : Args,
) -> @Effect.Effect[A, Error, R] {
  self.key.get(args)
}

///|
/// Declarative component query entry (`{ name, query, args }`) bound into `Component.define({ queries })`.
#external
pub type CompQuery[Props, Model]

///|
/// Pack a slice of `CompQuery[Props, Model]` entries into an opaque `@effect/ui` `queries` record.
///
/// - **Extension**: Cross-package serializer for declarative component `queries` records.
pub fn[Props, Model] CompQuery::to_record_raw(
  queries : ArrayView[CompQuery[Props, Model]],
) -> UiAny {
  let out = @ffi.ffi_obj_new()
  for q in queries {
    ffi_comp_query_assign(out, @ffi.js(q))
  }
  out.cast()
}

///|
extern "js" fn ffi_comp_query_assign(rec : @ffi.Js, entry : @ffi.Js) -> Unit =
  #| (rec, entry) => {
  #|   rec[entry.name] = { query: entry.query, args: entry.args };
  #| }

///|
extern "js" fn ffi_make_comp_query(
  name : String,
  query : @ffi.Js,
  args_fn : (@ffi.Js, @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (name, query, argsFn) => ({ name, query, args: ({ props, model }) => argsFn(props, model) })

///|
/// Bind this `QueryKey` as a declarative component query for `Component.define({ queries })`.
/// Return `None` from `args` to disable fetching until prerequisites are ready.
///
/// - **Extension**: Declarative component query constructor over `{ query, args }`.
pub fn[Args, A, E, RQ, Props, Model] QueryKey::comp_query(
  self : QueryKey[Args, A, E, RQ],
  name : String,
  args : (Props, Model) -> Args?,
) -> CompQuery[Props, Model] {
  ffi_make_comp_query(name, @ffi.js(self), fn(
    p : @ffi.Js,
    m : @ffi.Js,
  ) -> @ffi.Js {
    match args(p.cast(), m.cast()) {
      Some(a) => @ffi.ffi_box_msg(@ffi.js(a))
      None => @ffi.ffi_undefined()
    }
  }).cast()
}

///|
/// Return the fetcher `Layer` implementing this `BoundQuery` (`Query.Service.toLayer`).
///
/// - **Extension**: Fetcher-only `Layer` builder delegating to `QueryKey::to_layer`.
pub fn[Args, A, E, RFetch] BoundQuery::to_layer(
  self : BoundQuery[Args, A, E, RFetch],
) -> @Effect.Layer[@Effect.NoEnv, Error, RFetch] {
  self.key.to_layer(self.fetcher)
}

///|
/// Bind this `BoundQuery` as a declarative component query (`Component.define({ queries })`).
/// Return `None` from `args` to disable fetching until prerequisites are ready.
///
/// - **Extension**: Declarative component query constructor delegating to `QueryKey::comp_query`.
pub fn[Args, A, E, RFetch, Props, Model] BoundQuery::comp_query(
  self : BoundQuery[Args, A, E, RFetch],
  name : String,
  args : (Props, Model) -> Args?,
) -> CompQuery[Props, Model] {
  self.key.comp_query(name, args)
}

///|
/// Inspect the current cached `AsyncResult` of a `BoundQuery` without fetching.
///
/// - **Extension**: Typed cache peek delegating to `QueryKey::peek`.
pub fn[Args, A, E, RFetch, Err, R : HasCache] BoundQuery::peek(
  self : BoundQuery[Args, A, E, RFetch],
  args : Args,
) -> @Effect.Effect[@Atom.AsyncResult[A, E], Err, R] {
  self.key.peek(args)
}

///|
/// Stream reactive `AsyncResult` changes for a `BoundQuery` entry.
///
/// - **Extension**: Typed reactive watcher delegating to `QueryKey::changes`.
pub fn[Args, A, E, RFetch, Err, R : HasCache] BoundQuery::changes(
  self : BoundQuery[Args, A, E, RFetch],
  args : Args,
) -> @Stream.Stream[@Atom.AsyncResult[A, E], Err, R] {
  self.key.changes(args)
}

///|
/// Invalidate one entry or all entries of this `BoundQuery`.
///
/// - **Extension**: Typed cache invalidation delegating to `QueryKey::invalidate`.
pub fn[Args, A, E, RFetch] BoundQuery::invalidate(
  self : BoundQuery[Args, A, E, RFetch],
  args? : Args,
) -> @Effect.Effect[Unit, Error, @Effect.Provided[Cache]] {
  self.key.invalidate(args?)
}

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
/// Construct a lazy unkeyed Subscription whose Stream builder only runs when started on the client.
///
/// - **Extension**: Lazy client-only Subscription constructor using `Stream.suspend`.
pub fn[Msg, R] SubItem::make(
  name : String,
  build : () -> @Stream.Stream[Msg, @Effect.NoError, R],
) -> SubItem[Msg, R] {
  ffi_sub_make(name, @ffi.js(@Stream.suspend(build)), @ffi.ffi_undefined()).cast()
}

///|
/// Construct a lazy keyed Subscription whose Stream builder receives `dep_key` on client mount.
///
/// - **Extension**: Lazy keyed Subscription constructor wrapping `@effect/ui/Subscription.make`.
pub fn[Msg, R] SubItem::make_keyed(
  name : String,
  dep_key : String,
  build : (String) -> @Stream.Stream[Msg, @Effect.NoError, R],
) -> SubItem[Msg, R] {
  ffi_sub_make(
    name,
    @ffi.js(dep_key),
    @ffi.js(fn(k : @ffi.Js) -> @ffi.Js { @ffi.js(build(k.cast())) }),
  ).cast()
}

///|
/// Map emitted messages of a `SubItem` via `Stream::map` while preserving key metadata.
///
/// - **Extension**: Functor map over `SubItem`.
pub fn[A, B, R] SubItem::map(
  self : SubItem[A, R],
  f : (A) -> B,
) -> SubItem[B, R] {
  let st : @Stream.Stream[A, @Effect.NoError, R] = ffi_sub_stream(@ffi.js(self)).cast()
  ffi_sub_with_stream(@ffi.js(self), @ffi.js(st.map(f))).cast()
}

///|
/// Subscribe a component to an Effect `SubscriptionRef`, emitting mapped messages lazily.
///
/// - **Extension**: Effect `SubscriptionRef` integration for UI Subscriptions.
pub fn[A, Msg] SubItem::from_subscription_ref(
  name : String,
  ref_ : @State.SubscriptionRef[A],
  map : (A) -> Msg,
  dep_key? : String,
) -> SubItem[Msg, @Effect.NoEnv] {
  match dep_key {
    Some(k) =>
      SubItem::make_keyed(name, k, fn(_k) {
        @Stream.Stream::changes(ref_).map(map)
      })
    None => SubItem::make(name, fn() { @Stream.Stream::changes(ref_).map(map) })
  }
}

///|
/// Subscribe a component to an Effect `PubSub`, emitting mapped messages lazily.
///
/// - **Extension**: Effect `PubSub` integration for UI Subscriptions.
pub fn[A, Msg] SubItem::from_pubsub(
  name : String,
  pubsub : @State.PubSub[A],
  map : (A) -> Msg,
  dep_key? : String,
) -> SubItem[Msg, @Effect.NoEnv] {
  match dep_key {
    Some(k) =>
      SubItem::make_keyed(name, k, fn(_k) {
        @Stream.Stream::from_pubsub(pubsub).map(map)
      })
    None =>
      SubItem::make(name, fn() { @Stream.Stream::from_pubsub(pubsub).map(map) })
  }
}

///|
/// Subscribe a component synchronously to an Effect reactive `Atom` in `Registry` via `Subscription.direct`.
///
/// - **Extension**: Direct synchronous `@Atom.Atom` bridge over `@effect/ui/Subscription.direct`.
pub fn[A, W, Msg] SubItem::from_atom(
  name : String,
  registry : @Atom.Registry,
  atom : @Atom.Atom[A, W],
  map : (A) -> Msg,
  immediate~ : Bool = false,
) -> SubItem[Msg, @Effect.NoEnv] {
  ffi_sub_direct(name, @ffi.ffi_undefined(), @ffi.js(map), fn(
    _ctx : @ffi.Js,
    controls : @ffi.Js,
  ) -> () -> Unit {
    ffi_direct_attach_atom(controls, fn(
      on_val : (@ffi.Js) -> Unit,
    ) -> () -> Unit {
      registry.subscribe(atom, fn(a : A) { on_val(@ffi.js(a)) }, immediate~)
    })
  }).cast()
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
#module("@effect/ui/Subscription")
extern "js" fn ffi_sub_direct(
  name : String,
  deps : @ffi.Js,
  state : @ffi.Js,
  attach : (@ffi.Js, @ffi.Js) -> () -> Unit,
) -> @ffi.Js = "direct"

///|
extern "js" fn ffi_direct_attach_atom(
  controls : @ffi.Js,
  subscribe_fn : ((@ffi.Js) -> Unit) -> () -> Unit,
) -> () -> Unit =
  #| (controls, subscribeFn) => subscribeFn((val) => {
  #|   controls.enter((latestMap) => controls.emit(latestMap(val)));
  #| })

///|
extern "js" fn ffi_sub_stream(sub : @ffi.Js) -> @ffi.Js =
  #| (s) => s.stream

///|
extern "js" fn ffi_sub_with_stream(sub : @ffi.Js, st : @ffi.Js) -> @ffi.Js =
  #| (s, st) => ({ ...s, stream: st })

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
