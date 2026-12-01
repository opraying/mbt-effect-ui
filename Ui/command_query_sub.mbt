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
pub type QueryKey[Args, A, E]

///|
/// What a Command run invalidates when it exits (`Query.Target`): a whole query or one entry.
#external
pub type QueryTarget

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
let cached_query_value_schema : Ref[@ffi.Js?] = { val: None, }

///|
/// Query values are dehydrated into the SSR state, so the default only ships values that survive
/// JSON (see `@ffi.ffi_mbt_data_schema`); others are left out and the client refetches them.
fn[T] resolve_query_value_schema(schema : AnySchema[T]?) -> @ffi.Js {
  match schema {
    Some(s) => @ffi.js(s)
    None =>
      match cached_query_value_schema.val {
        Some(s) => s
        None => {
          let s = @ffi.ffi_mbt_data_schema(
            "no value_schema: this MoonBit query value doesn't survive JSON, so it is left out of the SSR " +
            "state and the client fetches it again (pass value_schema=AnySchema::from(schema_from_json()))",
          )
          cached_query_value_schema.val = Some(s)
          s
        }
      }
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
    @ffi.js(run(args.cast()).map(@ffi.box_value))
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
    @ffi.js(run(args.cast()).map(@ffi.box_value))
  }).cast()
}

///|
#module("effect/ui/Command")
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
  invalidates? : (Args) -> Array[QueryTarget],
  optimistic? : (Args) -> Array[Patch],
) -> CmdService[Args, A, E, R] {
  let to_targets = fn(f : (Args) -> Array[QueryTarget]) -> @ffi.Js {
    @ffi.js(fn(args : @ffi.Js) -> FixedArray[@ffi.Js] {
      let ts = f(args.cast())
      FixedArray::makei(ts.length(), fn(i) { @ffi.js(ts[i]) })
    })
  }
  let to_patches = fn(f : (Args) -> Array[Patch]) -> @ffi.Js {
    @ffi.js(fn(args : @ffi.Js) -> FixedArray[@ffi.Js] {
      let ps = f(args.cast())
      FixedArray::makei(ps.length(), fn(i) { @ffi.js(ps[i]) })
    })
  }
  let opts = ffi_cmd_service_opts(
    resolve_any_schema(args_schema),
    resolve_any_schema(success_schema),
    resolve_any_schema(error_schema),
    mode.to_js_str(),
    match invalidates {
      Some(f) => to_targets(f)
      None => @ffi.ffi_undefined()
    },
    match optimistic {
      Some(f) => to_patches(f)
      None => @ffi.ffi_undefined()
    },
  )
  ffi_build_cmd_service(ffi_command_service_factory(), key, opts).cast()
}

///|
#module("effect/ui/Command")
extern "js" fn ffi_command_service_factory() -> @ffi.Js = "Service"

///|
extern "js" fn ffi_cmd_service_opts(
  args_schema : @ffi.Js,
  success_schema : @ffi.Js,
  error_schema : @ffi.Js,
  mode : String,
  invalidates : @ffi.Js,
  optimistic : @ffi.Js,
) -> @ffi.Js =
  #| (args, success, error, mode, invalidates, optimistic) => {
  #|   const o = { args, success, error, mode };
  #|   if (invalidates !== undefined) o.invalidates = invalidates;
  #|   if (optimistic !== undefined) o.optimistic = optimistic;
  #|   return o;
  #| }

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
  let layer : @Effect.Layer[R, Error, @Effect.NoEnv] = ffi_cmd_service_to_layer(
    @ffi.js(self),
    @ffi.js(fn(args : @ffi.Js) -> @ffi.Js { @ffi.js(run(args.cast())) }),
  ).cast()
  layer.decode_error_to_upstream()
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
  let layer : @Effect.Layer[R, Error, RImpl] = ffi_cmd_service_to_layer(
    @ffi.js(self),
    @ffi.js(eff),
  ).cast()
  layer.decode_error_to_upstream()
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
    fn(a : @ffi.Js) -> @ffi.Js { @ffi.box_value(on_success(a.cast())) },
    fn(e : @ffi.Js) -> @ffi.Js { @ffi.box_value(on_failure(e.cast())) },
  )
  ffi_cmd_match(unmatched, opts).cast()
}

///|
#module("effect/ui/Command")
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
#module("effect/ui/Command")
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
  ffi_cmd_call(get_succeed_def(), @ffi.box_value(msg)).cast()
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
#module("effect/ui/Command")
extern "js" fn ffi_command_interrupt(
  cmd : @ffi.Js,
  group_key : @ffi.Js,
) -> @ffi.Js = "interrupt"

///|
/// Mark an issued command so history restore skips it when replaying `init` (`Command.skipOnRestore`).
///
/// - **Extension**: Typed wrapper over `effect/ui/Command.skipOnRestore`.
pub fn[Msg, R] IssuedCmd::skip_on_restore(
  self : IssuedCmd[Msg, R],
) -> IssuedCmd[Msg, R] {
  ffi_command_skip_on_restore(@ffi.js(self)).cast()
}

///|
/// Return `true` when this issued command is marked `skipOnRestore`.
///
/// - **Extension**: Reader for `Issued.skipOnRestore` (`effect/ui/Command`).
pub fn[Msg, R] IssuedCmd::is_skip_on_restore(self : IssuedCmd[Msg, R]) -> Bool {
  ffi_command_is_skip_on_restore(@ffi.js(self))
}

///|
extern "js" fn ffi_command_is_skip_on_restore(cmd : @ffi.Js) -> Bool =
  #| (cmd) => Boolean(cmd && cmd.skipOnRestore === true)

///|
/// Wrap an issued typed command into the raw generated `Issued` handle.
///
/// - **Extension**: Zero-cost bridge to generated Command APIs.
pub fn[Msg, R] IssuedCmd::to_raw(self : IssuedCmd[Msg, R]) -> Issued = "%identity"

///|
/// Define a keyed `QueryKey` backed by `@effect/ui/Query.Service` with `@Effect.Duration` `stale_time` (defaults to 5 minutes).
/// Optionally enables persistence (`persist=true`) and `reactivity_keys` mapping args to reactivity key strings.
///
/// - **Extension**: Typed Query definition builder over `@effect/ui/Query.Service`.
pub fn[Args, A, E] QueryKey::make(
  name : String,
  stale_time~ : @Effect.Duration = @Effect.Duration::minutes(5),
  args_schema? : AnySchema[Args],
  value_schema? : AnySchema[A],
  error_schema? : AnySchema[E],
  persist? : Bool,
  reactivity_keys? : (Args) -> Array[String],
) -> QueryKey[Args, A, E] {
  let rk = match reactivity_keys {
    Some(f) =>
      @ffi.js(fn(raw_args : @ffi.Js) -> FixedArray[String] {
        let ks = f(@ffi.ffi_unbox_msg(raw_args).cast())
        FixedArray::makei(ks.length(), fn(i) { ks[i] })
      })
    None => @ffi.ffi_undefined()
  }
  let persist_js = match persist {
    Some(b) => @ffi.js(b)
    None => @ffi.ffi_undefined()
  }
  ffi_build_query_service(
    ffi_query_service_factory(),
    name,
    resolve_any_schema(args_schema),
    resolve_query_value_schema(value_schema),
    resolve_any_schema(error_schema),
    @ffi.js(stale_time),
    persist_js,
    rk,
  ).cast()
}

///|
#module("effect/ui/Query")
extern "js" fn ffi_query_service_factory() -> @ffi.Js = "Service"

///|
#module("effect/ui/Query")
extern "js" fn ffi_query_stream_service_factory() -> @ffi.Js = "StreamService"

///|
#module("effect/ui/Query")
extern "js" fn ffi_query_cache_layer() -> @ffi.Js = "layer"

///|
extern "js" fn ffi_build_query_service(
  service_factory : @ffi.Js,
  name : String,
  args_schema : @ffi.Js,
  success_schema : @ffi.Js,
  error_schema : @ffi.Js,
  stale_time : @ffi.Js,
  persist : @ffi.Js,
  reactivity_keys : @ffi.Js,
) -> @ffi.Js =
  #| (ServiceFn, name, args, success, error, staleTime, persist, reactivityKeys) => {
  #|   const opts = { args, success, error, staleTime };
  #|   if (persist !== undefined) opts.persist = persist;
  #|   if (reactivityKeys !== undefined) opts.reactivityKeys = reactivityKeys;
  #|   return ServiceFn(name, opts);
  #| }

///|
fn[Args, A, E] wrap_fetcher(
  fetcher : (Args) -> @Effect.Effect[A, E, @Effect.NoEnv],
) -> (@ffi.Js) -> @ffi.Js {
  fn(args) { @ffi.js(fetcher(@ffi.ffi_unbox_msg(args).cast())) }
}

///|
/// Build the fetcher Layer for this query (`Query.Service.toLayer(fn)`).
/// Upstream calls the fetcher with no services, so it must be self-contained (`NoEnv`);
/// build fetchers that need services with `QueryKey::to_layer_effect`.
///
/// - **Extension**: Typed Query fetcher Layer builder over `@effect/ui/Query.Service.toLayer`.
pub fn[Args, A, E] QueryKey::to_layer(
  self : QueryKey[Args, A, E],
  fetcher : (Args) -> @Effect.Effect[A, E, @Effect.NoEnv],
) -> @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] {
  let layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = ffi_query_to_layer(
    @ffi.js(self),
    @ffi.js(wrap_fetcher(fetcher)),
  ).cast()
  layer.decode_error_to_upstream()
}

///|
/// Build the fetcher Layer from an Effect that resolves services `RImpl` once per Layer build
/// and returns the self-contained fetcher (`Query.Service.toLayer(Effect.gen(...))`).
///
/// - **Extension**: Typed effectful Query fetcher Layer builder over `@effect/ui/Query.Service.toLayer`.
pub fn[Args, A, E, RImpl] QueryKey::to_layer_effect(
  self : QueryKey[Args, A, E],
  build : @Effect.Effect[
    (Args) -> @Effect.Effect[A, E, @Effect.NoEnv],
    Error,
    RImpl,
  ],
) -> @Effect.Layer[@Effect.NoEnv, Error, RImpl] {
  let eff = build.map(fn(f) { wrap_fetcher(f) })
  let layer : @Effect.Layer[@Effect.NoEnv, Error, RImpl] = ffi_query_to_layer(
    @ffi.js(self),
    @ffi.js(eff),
  ).cast()
  layer.decode_error_to_upstream()
}

///|
extern "js" fn ffi_query_to_layer(q : @ffi.Js, fetcher : @ffi.Js) -> @ffi.Js =
  #| (q, fetcher) => q.toLayer(fetcher)

///|
/// Raw `Query.Service.get`: needs the fetcher service in context, which the types cannot track,
/// so it stays private. Public reads go through `BoundQuery` (`QueryKey::bind`), which supplies it.
fn[Args, A, E, R : HasCache] QueryKey::get(
  self : QueryKey[Args, A, E],
  args : Args,
) -> @Effect.Effect[A, E, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_get(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args))).cast()
}

///|
extern "js" fn ffi_query_get(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.get(args)

///|
/// Inspect the current cached `AsyncResult[A, E]` without triggering a fetch.
///
/// - **Extension**: Typed non-fetching cache peek returning `@Atom.AsyncResult[A, E]`.
pub fn[Args, A, E, Err, R : HasCache] QueryKey::peek(
  self : QueryKey[Args, A, E],
  args : Args,
) -> @Effect.Effect[@Atom.AsyncResult[A, E], Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_peek(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args))).cast()
}

///|
extern "js" fn ffi_query_peek(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.peek(args)

///|
/// Raw `Query.Service.changes` (private, see `QueryKey::get`).
fn[Args, A, E, Err, R : HasCache] QueryKey::changes(
  self : QueryKey[Args, A, E],
  args : Args,
) -> @Stream.Stream[@Atom.AsyncResult[A, E], Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_changes(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args))).cast()
}

///|
extern "js" fn ffi_query_changes(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.changes(args)

///|
/// Raw `Query.Service.prefetch` (private, see `QueryKey::get`).
fn[Args, A, E, Err, R : HasCache] QueryKey::prefetch(
  self : QueryKey[Args, A, E],
  args : Args,
) -> @Effect.Effect[Unit, Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_prefetch(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args))).cast()
}

///|
extern "js" fn ffi_query_prefetch(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.prefetch(args)

///|
/// Build an optimistic cache `Patch` for `args` over `@effect/ui/Query.Service.patch`.
///
/// - **Extension**: Typed optimistic cache patch builder.
pub fn[Args, A, E] QueryKey::patch(
  self : QueryKey[Args, A, E],
  args : Args,
  f : (A) -> A,
) -> Patch {
  ffi_query_patch(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args)), fn(
    v : @ffi.Js,
  ) -> @ffi.Js {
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
/// Every entry of this query, as a Command invalidation target (`Query.Target`).
///
/// - **Extension**: Whole-query invalidation target for `CmdService::make(invalidates=...)`.
pub fn[Args, A, E] QueryKey::target(self : QueryKey[Args, A, E]) -> QueryTarget = "%identity"

///|
/// One entry of this query, as a Command invalidation target (`Query.Service.entry(args)`).
///
/// - **Extension**: Single-entry invalidation target for `CmdService::make(invalidates=...)`.
pub fn[Args, A, E] QueryKey::entry(
  self : QueryKey[Args, A, E],
  args : Args,
) -> QueryTarget {
  ffi_query_entry(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args))).cast()
}

///|
extern "js" fn ffi_query_entry(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => q.entry(args)

///|
/// Invalidate one entry or all entries of this query in the `Cache`.
///
/// - **Extension**: Typed Query invalidation wrapper over `@effect/ui/Query.Service.invalidate`.
pub fn[Args, A, E, Err, R : HasCache] QueryKey::invalidate(
  self : QueryKey[Args, A, E],
  args? : Args,
) -> @Effect.Effect[Unit, Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_invalidate(
    @ffi.js(self),
    match args {
      Some(a) => @ffi.ffi_box_msg(@ffi.js(a))
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
extern "js" fn ffi_query_invalidate(q : @ffi.Js, args : @ffi.Js) -> @ffi.Js =
  #| (q, args) => args === undefined ? q.invalidate() : q.invalidate(args)

///|
/// Self-contained Query definition paired with its fetcher.
/// Every read (`get`, `changes`, `prefetch`) supplies the fetcher itself, so callers need only the `Cache`.
pub struct BoundQuery[Args, A, E] {
  priv key : QueryKey[Args, A, E]
  priv fetcher : (Args) -> @Effect.Effect[A, E, @Effect.NoEnv]
  priv raw_fetcher : @ffi.Js
}

///|
/// Define a self-contained `BoundQuery` pairing a `QueryKey` with its self-contained fetcher.
///
/// - **Extension**: Self-contained Query + fetcher constructor.
pub fn[Args, A, E] BoundQuery::make(
  name : String,
  fetcher : (Args) -> @Effect.Effect[A, E, @Effect.NoEnv],
  stale_time~ : @Effect.Duration = @Effect.Duration::minutes(5),
  args_schema? : AnySchema[Args],
  value_schema? : AnySchema[A],
  error_schema? : AnySchema[E],
  persist? : Bool,
  reactivity_keys? : (Args) -> Array[String],
) -> BoundQuery[Args, A, E] {
  let key : QueryKey[Args, A, E] = QueryKey::make(
    name,
    stale_time~,
    args_schema?,
    value_schema?,
    error_schema?,
    persist?,
    reactivity_keys?,
  )
  { key, fetcher, raw_fetcher: @ffi.js(wrap_fetcher(fetcher)), }
}

///|
/// Pair an existing `QueryKey` with a fetcher, sharing its cache entries. Use this for imperative
/// reads whose fetcher needs services: obtain the services first, then `key.bind(fn(args) { ... })`.
///
/// - **Extension**: Typed fetcher binding; the result supplies its own fetcher to every read.
pub fn[Args, A, E] QueryKey::bind(
  self : QueryKey[Args, A, E],
  fetcher : (Args) -> @Effect.Effect[A, E, @Effect.NoEnv],
) -> BoundQuery[Args, A, E] {
  { key: self, fetcher, raw_fetcher: @ffi.js(wrap_fetcher(fetcher)), }
}

///|
/// Return the underlying `QueryKey` (for invalidation targets, patches, or manual layering).
///
/// - **Extension**: Accessor for the `QueryKey` inside a `BoundQuery`.
pub fn[Args, A, E] BoundQuery::key(
  self : BoundQuery[Args, A, E],
) -> QueryKey[Args, A, E] {
  self.key
}

///|
/// Every entry of this `BoundQuery`, as a Command invalidation target.
///
/// - **Extension**: Delegates to `QueryKey::target`.
pub fn[Args, A, E] BoundQuery::target(
  self : BoundQuery[Args, A, E],
) -> QueryTarget {
  self.key.target()
}

///|
/// One entry of this `BoundQuery`, as a Command invalidation target.
///
/// - **Extension**: Delegates to `QueryKey::entry`.
pub fn[Args, A, E] BoundQuery::entry(
  self : BoundQuery[Args, A, E],
  args : Args,
) -> QueryTarget {
  self.key.entry(args)
}

///|
/// Build an optimistic cache `Patch` for one `BoundQuery` entry (`CmdService::make(optimistic=...)`).
///
/// - **Extension**: Delegates to `QueryKey::patch`.
pub fn[Args, A, E] BoundQuery::patch(
  self : BoundQuery[Args, A, E],
  args : Args,
  f : (A) -> A,
) -> Patch {
  self.key.patch(args, f)
}

///|
/// Build a combined `Cache` + fetcher `Layer` for this `BoundQuery`.
///
/// - **Extension**: Combined `Query.layer()` + `toLayer` builder on `BoundQuery`.
pub fn[Args, A, E] BoundQuery::into_cache_layer(
  self : BoundQuery[Args, A, E],
) -> @Effect.Layer[@Effect.Provided[Cache], Error, @Effect.NoEnv] {
  query_cache_layer().merge2(self.to_layer(), fn(cache, _) { cache })
}

///|
#module("effect/Effect")
extern "js" fn ffi_effect_provide_service(
  eff : @ffi.Js,
  key : @ffi.Js,
  service : @ffi.Js,
) -> @ffi.Js = "provideService"

///|
#module("effect/Stream")
extern "js" fn ffi_stream_provide_service(
  st : @ffi.Js,
  key : @ffi.Js,
  service : @ffi.Js,
) -> @ffi.Js = "provideService"

///|
/// Read a `BoundQuery` entry from `Cache`, supplying its own fetcher; fails with the typed `E`.
///
/// - **Extension**: Self-contained cache read (`Effect.provideService(query.get(args), query, fetcher)`).
pub fn[Args, A, E, R : HasCache] BoundQuery::get(
  self : BoundQuery[Args, A, E],
  args : Args,
) -> @Effect.Effect[A, E, R] {
  let inner : @Effect.Effect[A, E, R] = self.key.get(args)
  ffi_effect_provide_service(
    @ffi.js(inner),
    @ffi.js(self.key),
    self.raw_fetcher,
  ).cast()
}

///|
/// Trigger a background fetch for a `BoundQuery` entry if cold or stale, supplying its own fetcher.
///
/// - **Extension**: Self-contained prefetch (`Effect.provideService(query.prefetch(args), query, fetcher)`).
pub fn[Args, A, E, Err, R : HasCache] BoundQuery::prefetch(
  self : BoundQuery[Args, A, E],
  args : Args,
) -> @Effect.Effect[Unit, Err, R] {
  let inner : @Effect.Effect[Unit, Err, R] = self.key.prefetch(args)
  ffi_effect_provide_service(
    @ffi.js(inner),
    @ffi.js(self.key),
    self.raw_fetcher,
  ).cast()
}

///|

///|
/// A typed handle to one declarative component query: the declaration for `queries=[...]`
/// plus a reader whose result type comes from the query itself, so `view`/`update` and Story
/// steps cannot ask for the wrong `A`/`E` (unlike the string-keyed `query_result`).
/// Represented by the same `{ name, query, args }` entry as `CompQuery` (zero cost).
#external
pub type QuerySlot[Props, Model, A, E]

///|
/// Declare `self` as the component query `name` with per-render `args` (`None` disables it).
///
/// - **Extension**: Typed declarative query handle over `Component.define({ queries })`.
pub fn[Args, A, E, Props, Model] QueryKey::slot(
  self : QueryKey[Args, A, E],
  name : String,
  args : (Props, Model) -> Args?,
) -> QuerySlot[Props, Model, A, E] {
  @ffi.js(self.comp_query(name, args)).cast()
}

///|
/// Declare `self` as the component query `name` with per-render `args` (`None` disables it).
///
/// - **Extension**: Typed declarative query handle; delegates to `QueryKey::slot`.
pub fn[Args, A, E, Props, Model] BoundQuery::slot(
  self : BoundQuery[Args, A, E],
  name : String,
  args : (Props, Model) -> Args?,
) -> QuerySlot[Props, Model, A, E] {
  self.key.slot(name, args)
}

///|
/// The query's name inside the component (`h.queries[name]`).
pub fn[Props, Model, A, E] QuerySlot::name(
  self : QuerySlot[Props, Model, A, E],
) -> String {
  ffi_comp_query_name(@ffi.js(self))
}

///|
extern "js" fn ffi_comp_query_name(entry : @ffi.Js) -> String =
  #| (entry) => entry.name

///|
/// The declaration to pass in the component's `queries=[...]`.
pub fn[Props, Model, A, E] QuerySlot::decl(
  self : QuerySlot[Props, Model, A, E],
) -> CompQuery[Props, Model] = "%identity"

///|
/// The query's current result inside `view`.
///
/// - **Extension**: Typed `h.queries[name]` read.
pub fn[Props, Model, A, E] QuerySlot::read(
  self : QuerySlot[Props, Model, A, E],
  h : ViewCtx[Props],
) -> @Atom.AsyncResult[A, E] {
  h.query_result(self.name())
}

///|
/// The query's current result inside `update`.
///
/// - **Extension**: Typed `ctx.queries[name]` read.
pub fn[Props, Model, Msg, R, A, E] QuerySlot::read_update(
  self : QuerySlot[Props, Model, A, E],
  ctx : UpdateCtx[Props, Model, Msg, R],
) -> @Atom.AsyncResult[A, E] {
  ctx.query_result(self.name())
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
pub fn[Args, A, E, Props, Model] QueryKey::comp_query(
  self : QueryKey[Args, A, E],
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
pub fn[Args, A, E] BoundQuery::to_layer(
  self : BoundQuery[Args, A, E],
) -> @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] {
  self.key.to_layer(self.fetcher)
}

///|
/// Bind this `BoundQuery` as a declarative component query (`Component.define({ queries })`).
/// Return `None` from `args` to disable fetching until prerequisites are ready.
///
/// - **Extension**: Declarative component query constructor delegating to `QueryKey::comp_query`.
pub fn[Args, A, E, Props, Model] BoundQuery::comp_query(
  self : BoundQuery[Args, A, E],
  name : String,
  args : (Props, Model) -> Args?,
) -> CompQuery[Props, Model] {
  self.key.comp_query(name, args)
}

///|
/// Inspect the current cached `AsyncResult` of a `BoundQuery` without fetching.
///
/// - **Extension**: Typed cache peek delegating to `QueryKey::peek`.
pub fn[Args, A, E, Err, R : HasCache] BoundQuery::peek(
  self : BoundQuery[Args, A, E],
  args : Args,
) -> @Effect.Effect[@Atom.AsyncResult[A, E], Err, R] {
  self.key.peek(args)
}

///|
/// Stream reactive `AsyncResult` changes for a `BoundQuery` entry, supplying its own fetcher.
///
/// - **Extension**: Self-contained reactive watcher (`Stream.provideService(query.changes(args), query, fetcher)`).
pub fn[Args, A, E, Err, R : HasCache] BoundQuery::changes(
  self : BoundQuery[Args, A, E],
  args : Args,
) -> @Stream.Stream[@Atom.AsyncResult[A, E], Err, R] {
  let inner : @Stream.Stream[@Atom.AsyncResult[A, E], Err, R] = self.key.changes(
    args,
  )
  ffi_stream_provide_service(
    @ffi.js(inner),
    @ffi.js(self.key),
    self.raw_fetcher,
  ).cast()
}

///|
/// Invalidate one entry or all entries of this `BoundQuery`.
///
/// - **Extension**: Typed cache invalidation delegating to `QueryKey::invalidate`.
pub fn[Args, A, E, Err, R : HasCache] BoundQuery::invalidate(
  self : BoundQuery[Args, A, E],
  args? : Args,
) -> @Effect.Effect[Unit, Err, R] {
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
  let layer : @Effect.Layer[@Effect.Provided[Cache], Error, @Effect.NoEnv] = ffi_query_cache_layer().cast()
  layer.decode_error_to_upstream()
}

///|
/// Construct a lazy unkeyed Subscription whose Stream builder only runs when started on the client.
///
/// - **Extension**: Lazy client-only Subscription constructor using `Stream.suspend`.
pub fn[Msg, R] SubItem::make(
  name : String,
  build : () -> @Stream.Stream[Msg, @Effect.NoError, R],
) -> SubItem[Msg, R] {
  ffi_sub_make(
    name,
    @ffi.js(@Stream.suspend(fn() { build().map(@ffi.box_value) })),
    @ffi.ffi_undefined(),
  ).cast()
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
    @ffi.js(fn(k : @ffi.Js) -> @ffi.Js {
      @ffi.js(build(k.cast()).map(@ffi.box_value))
    }),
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
  // Emitted values are boxed (see `@ffi.box_value`): unbox, map, re-box.
  let g = fn(a : @ffi.Js) -> @ffi.Js { @ffi.box_value(f(@ffi.unbox_value(a))) }
  let st : @Stream.Stream[@ffi.Js, @Effect.NoError, R] = ffi_sub_stream(
    @ffi.js(self),
  ).cast()
  ffi_sub_with_stream(@ffi.js(self), @ffi.js(st.map(g)), g).cast()
}

///|
/// Filter and transform emitted messages of a `SubItem`, dropping `None` emissions while keeping `Router` settlement intact.
///
/// - **Extension**: Partial functor map over `SubItem`.
fn[A, B, R] SubItem::filter_map(
  self : SubItem[A, R],
  f : (A) -> B?,
) -> SubItem[B, R] {
  let dispatch = fn(
    a : @ffi.Js,
    on_some : (@ffi.Js) -> Unit,
    on_none : () -> Unit,
  ) -> Unit {
    match f(@ffi.unbox_value(a)) {
      Some(b) => on_some(@ffi.box_value(b))
      None => on_none()
    }
  }
  let stream_fn = fn(a : @ffi.Js) -> @ffi.Js? {
    match f(@ffi.unbox_value(a)) {
      Some(b) => Some(@ffi.box_value(b))
      None => None
    }
  }
  let st : @Stream.Stream[@ffi.Js, @Effect.NoError, R] = ffi_sub_stream(
    @ffi.js(self),
  ).cast()
  ffi_sub_filter_with_stream(
    @ffi.js(self),
    @ffi.js(st.filter_map(stream_fn)),
    dispatch,
  ).cast()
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
    @ffi.js(stream.map(@ffi.box_value)),
    match dep_key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
#module("effect/ui/Subscription")
extern "js" fn ffi_sub_make(
  name : String,
  deps_or_stream : @ffi.Js,
  build : @ffi.Js,
) -> @ffi.Js = "make"

///|
extern "js" fn ffi_sub_stream(sub : @ffi.Js) -> @ffi.Js =
  #| (s) => s.stream

///|
extern "js" fn ffi_sub_with_stream(
  sub : @ffi.Js,
  st : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (s, st, f) => {
  #|   // `Subscription.direct` (host listeners such as OpenTUI's) never runs `stream`:
  #|   // it dispatches through the `direct` connector, so map its `emit` as well.
  #|   const DIRECT = Symbol.for("effect/ui/Subscription/direct");
  #|   const connect = s[DIRECT];
  #|   if (typeof connect !== "function") return { ...s, stream: st };
  #|   return {
  #|     ...s,
  #|     stream: st,
  #|     [DIRECT]: (context, emit, fail, enter) =>
  #|       connect(context, (message, accepted) => emit(f(message), accepted), fail, enter),
  #|   };
  #| }

///|
extern "js" fn ffi_sub_filter_with_stream(
  sub : @ffi.Js,
  st : @ffi.Js,
  dispatch : (@ffi.Js, (@ffi.Js) -> Unit, () -> Unit) -> Unit,
) -> @ffi.Js =
  #| (s, st, dispatch) => {
  #|   const DIRECT = Symbol.for("effect/ui/Subscription/direct");
  #|   const connect = s[DIRECT];
  #|   if (typeof connect !== "function") return { ...s, stream: st };
  #|   return {
  #|     ...s,
  #|     stream: st,
  #|     [DIRECT]: (context, emit, fail, enter) =>
  #|       connect(
  #|         context,
  #|         (message, accepted) =>
  #|           dispatch(
  #|             message,
  #|             (mapped) => emit(mapped, accepted),
  #|             () => { if (typeof accepted === "function") accepted(); },
  #|           ),
  #|         fail,
  #|         enter,
  #|       ),
  #|   };
  #| }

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
/// Use a requirement-free Subscription inside a component that requires services `R`.
///
/// - **Extension**: Zero-cost requirement widening (counterpart of `Effect::relax`).
pub fn[Msg, R] SubItem::relax(
  self : SubItem[Msg, @Effect.NoEnv],
) -> SubItem[Msg, R] = "%identity"

///|
/// Unwrap a typed `SubItem[Msg, R]` into an untyped `UiAny` handle for interop.
///
/// - **Extension**: Zero-cost bridge to generated Subscription APIs.
pub fn[Msg, R] SubItem::to_raw(self : SubItem[Msg, R]) -> UiAny = "%identity"
