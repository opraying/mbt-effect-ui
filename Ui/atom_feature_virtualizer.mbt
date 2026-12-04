/// - **Overlay**: higher-order — Typed UiAtom sharing, Feature services, QueryPersistence, StreamQuery, SettableSignal, Virtualizer models, Host hooks, Root, and Renderer.slowPhases over effect/ui.

// ============================================================================
// 1. UiAtom — SharedAtom / WritableSharedAtom / AtomFamilyKey / CompRead
// ============================================================================

///|
/// A read-only shared Atom key produced by `SharedAtom::make` (`effect/ui/UiAtom.share`).
#external
pub type SharedAtom[A]

///|
/// A writable shared Atom key produced by `WritableSharedAtom::make` (`effect/ui/UiAtom.share`).
#external
pub type WritableSharedAtom[R, W]

///|
/// A read-only shared Atom family key produced by `AtomFamilyKey::make` (`effect/ui/UiAtom.family`).
#external
pub type AtomFamilyKey[Arg, A]

///|
/// A writable shared Atom family key produced by `WritableAtomFamilyKey::make` (`effect/ui/UiAtom.family`).
#external
pub type WritableAtomFamilyKey[Arg, R, W]

///|
/// A declarative shared-state read entry passed to `UiComp::make(reads=[...])`.
#external
pub type CompRead[Props, Model]

///|
#module("effect/ui/UiAtom")
extern "js" fn ffi_ui_atom_share(atom : @ffi.Js, opts : @ffi.Js) -> @ffi.Js = "share"

///|
#module("effect/ui/UiAtom")
extern "js" fn ffi_ui_atom_family(
  family : (@ffi.Js) -> @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "family"

///|
extern "js" fn ffi_ui_atom_opts(name : String, schema : @ffi.Js) -> @ffi.Js =
  #| (name, schema) => schema === undefined ? { name } : { name, schema }

///|
extern "js" fn ffi_ui_atom_refresh0(key : @ffi.Js) -> @ffi.Js =
  #| (k) => k.refresh()

///|
extern "js" fn ffi_ui_atom_set1(key : @ffi.Js, value : @ffi.Js) -> @ffi.Js =
  #| (k, v) => k.set(v)

///|
extern "js" fn ffi_ui_atom_refresh1(key : @ffi.Js, arg : @ffi.Js) -> @ffi.Js =
  #| (k, a) => k.refresh(a)

///|
extern "js" fn ffi_ui_atom_set2(
  key : @ffi.Js,
  arg : @ffi.Js,
  value : @ffi.Js,
) -> @ffi.Js =
  #| (k, a, v) => k.set(a, v)

///|
extern "js" fn ffi_comp_read_direct(name : String, owner : @ffi.Js) -> @ffi.Js =
  #| (name, owner) => ({ name, entry: owner })

///|
extern "js" fn ffi_comp_read_select(
  name : String,
  owner : @ffi.Js,
  select : (@ffi.Js, @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (name, owner, select) => ({ name, entry: { owner, select } })

///|
extern "js" fn ffi_comp_reads_to_record(
  entries : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (entries) => {
  #|   const rec = {};
  #|   for (let i = 0; i < entries.length; i++) {
  #|     rec[entries[i].name] = entries[i].entry;
  #|   }
  #|   return rec;
  #| }

///|
extern "js" fn ffi_ctx_read_shared(ctx : @ffi.Js, name : String) -> @ffi.Js =
  #| (ctx, name) => ctx.reads[name]

///|
/// Pack a slice of `CompRead[Props, Model]` entries into an opaque `@effect/ui` `reads` record.
///
/// - **Extension**: Cross-package serializer for declarative component `reads` records.
pub fn[Props, Model] CompRead::to_record_raw(
  reads : ArrayView[CompRead[Props, Model]],
) -> UiAny {
  let arr : FixedArray[@ffi.Js] = FixedArray::makei(reads.length(), fn(i) {
    @ffi.js(reads[i])
  })
  ffi_comp_reads_to_record(arr).cast()
}

///|
/// Share an `@Atom.Atom[A, W]` as a read-only `SharedAtom[A]` (`effect/ui/UiAtom.share`).
///
/// - **Upstream**: `effect/ui/UiAtom.share`
pub fn[A, W] SharedAtom::make(
  atom : @Atom.Atom[A, W],
  name~ : String,
  schema? : AnySchema[A],
) -> SharedAtom[A] {
  let sc = match schema {
    Some(s) => @ffi.js(s)
    None => @ffi.ffi_undefined()
  }
  ffi_ui_atom_share(@ffi.js(atom), ffi_ui_atom_opts(name, sc)).cast()
}

///|
/// Refresh a shared Atom in the issuing component's `@Atom.Registry` (`key.refresh()`).
///
/// - **Upstream**: `effect/ui/UiAtom.Shared.refresh`
pub fn[A, Msg, R : @Atom.HasRegistry] SharedAtom::refresh(
  self : SharedAtom[A],
) -> IssuedCmd[Msg, R] {
  let _cap : (R) -> @Effect.Provided[@Atom.Registry] = @Atom.HasRegistry::registry_cap
  ignore(_cap)
  ffi_ui_atom_refresh0(@ffi.js(self)).cast()
}

///|
/// Share a writable `@Atom.Atom[R, W]` as a `WritableSharedAtom[R, W]` (`effect/ui/UiAtom.share`).
///
/// - **Upstream**: `effect/ui/UiAtom.share`
pub fn[R, W] WritableSharedAtom::make(
  atom : @Atom.Atom[R, W],
  name~ : String,
  schema? : AnySchema[R],
) -> WritableSharedAtom[R, W] {
  let sc = match schema {
    Some(s) => @ffi.js(s)
    None => @ffi.ffi_undefined()
  }
  ffi_ui_atom_share(@ffi.js(atom), ffi_ui_atom_opts(name, sc)).cast()
}

///|
/// Write `value` to a shared Atom via a silent Command (`key.set(value)`).
///
/// - **Upstream**: `effect/ui/UiAtom.Writable.set`
pub fn[R, W, Msg, Env : @Atom.HasRegistry] WritableSharedAtom::set(
  self : WritableSharedAtom[R, W],
  value : W,
) -> IssuedCmd[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[@Atom.Registry] = @Atom.HasRegistry::registry_cap
  ignore(_cap)
  ffi_ui_atom_set1(@ffi.js(self), @ffi.js(value)).cast()
}

///|
/// Refresh a writable shared Atom via a silent Command (`key.refresh()`).
///
/// - **Upstream**: `effect/ui/UiAtom.Writable.refresh`
pub fn[R, W, Msg, Env : @Atom.HasRegistry] WritableSharedAtom::refresh(
  self : WritableSharedAtom[R, W],
) -> IssuedCmd[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[@Atom.Registry] = @Atom.HasRegistry::registry_cap
  ignore(_cap)
  ffi_ui_atom_refresh0(@ffi.js(self)).cast()
}

///|
/// Share a read-only `Atom.family` as an `AtomFamilyKey[Arg, A]` (`effect/ui/UiAtom.family`).
///
/// - **Upstream**: `effect/ui/UiAtom.family`
pub fn[Arg, A, W] AtomFamilyKey::make(
  family : (Arg) -> @Atom.Atom[A, W],
  name~ : String,
  schema? : AnySchema[A],
) -> AtomFamilyKey[Arg, A] {
  let sc = match schema {
    Some(s) => @ffi.js(s)
    None => @ffi.ffi_undefined()
  }
  ffi_ui_atom_family(
    fn(a) { @ffi.js(family(a.cast())) },
    ffi_ui_atom_opts(name, sc),
  ).cast()
}

///|
/// Refresh the member for `arg` in this shared Atom family (`key.refresh(arg)`).
///
/// - **Upstream**: `effect/ui/UiAtom.Family.refresh`
pub fn[Arg, A, Msg, Env : @Atom.HasRegistry] AtomFamilyKey::refresh(
  self : AtomFamilyKey[Arg, A],
  arg : Arg,
) -> IssuedCmd[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[@Atom.Registry] = @Atom.HasRegistry::registry_cap
  ignore(_cap)
  ffi_ui_atom_refresh1(@ffi.js(self), @ffi.js(arg)).cast()
}

///|
/// Share a writable `Atom.family` as a `WritableAtomFamilyKey[Arg, R, W]` (`effect/ui/UiAtom.family`).
///
/// - **Upstream**: `effect/ui/UiAtom.family`
pub fn[Arg, R, W] WritableAtomFamilyKey::make(
  family : (Arg) -> @Atom.Atom[R, W],
  name~ : String,
  schema? : AnySchema[R],
) -> WritableAtomFamilyKey[Arg, R, W] {
  let sc = match schema {
    Some(s) => @ffi.js(s)
    None => @ffi.ffi_undefined()
  }
  ffi_ui_atom_family(
    fn(a) { @ffi.js(family(a.cast())) },
    ffi_ui_atom_opts(name, sc),
  ).cast()
}

///|
/// Write `value` to the family member for `arg` via a silent Command (`key.set(arg, value)`).
///
/// - **Upstream**: `effect/ui/UiAtom.WritableFamily.set`
pub fn[Arg, R, W, Msg, Env : @Atom.HasRegistry] WritableAtomFamilyKey::set(
  self : WritableAtomFamilyKey[Arg, R, W],
  arg : Arg,
  value : W,
) -> IssuedCmd[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[@Atom.Registry] = @Atom.HasRegistry::registry_cap
  ignore(_cap)
  ffi_ui_atom_set2(@ffi.js(self), @ffi.js(arg), @ffi.js(value)).cast()
}

///|
/// Refresh the writable family member for `arg` via a silent Command (`key.refresh(arg)`).
///
/// - **Upstream**: `effect/ui/UiAtom.WritableFamily.refresh`
pub fn[Arg, R, W, Msg, Env : @Atom.HasRegistry] WritableAtomFamilyKey::refresh(
  self : WritableAtomFamilyKey[Arg, R, W],
  arg : Arg,
) -> IssuedCmd[Msg, Env] {
  let _cap : (Env) -> @Effect.Provided[@Atom.Registry] = @Atom.HasRegistry::registry_cap
  ignore(_cap)
  ffi_ui_atom_refresh1(@ffi.js(self), @ffi.js(arg)).cast()
}

///|
/// Declare a component `reads` entry for a read-only `SharedAtom[A]`.
///
/// - **Extension**: Declarative `reads` entry builder for `UiComp::make(reads=[...])`.
pub fn[Props, Model, A] CompRead::atom(
  name : String,
  owner : SharedAtom[A],
) -> CompRead[Props, Model] {
  ffi_comp_read_direct(name, @ffi.js(owner)).cast()
}

///|
/// Declare a component `reads` entry for a `WritableSharedAtom[R, W]`.
///
/// - **Extension**: Declarative `reads` entry builder for `UiComp::make(reads=[...])`.
pub fn[Props, Model, R, W] CompRead::writable(
  name : String,
  owner : WritableSharedAtom[R, W],
) -> CompRead[Props, Model] {
  ffi_comp_read_direct(name, @ffi.js(owner)).cast()
}

///|
/// Declare a component `reads` entry selecting a member of an `AtomFamilyKey[Arg, A]` by `(model, props) -> Arg`.
///
/// - **Extension**: Declarative `reads` entry builder for `UiAtom.family`.
pub fn[Props, Model, Arg, A] CompRead::family(
  name : String,
  owner : AtomFamilyKey[Arg, A],
  select : (Model, Props) -> Arg,
) -> CompRead[Props, Model] {
  ffi_comp_read_select(name, @ffi.js(owner), fn(m, p) {
    @ffi.js(select(m.cast(), p.cast()))
  }).cast()
}

///|
/// Declare a component `reads` entry selecting a member of a `WritableAtomFamilyKey[Arg, R, W]` by `(model, props) -> Arg`.
///
/// - **Extension**: Declarative `reads` entry builder for `UiAtom.family`.
pub fn[Props, Model, Arg, R, W] CompRead::writable_family(
  name : String,
  owner : WritableAtomFamilyKey[Arg, R, W],
  select : (Model, Props) -> Arg,
) -> CompRead[Props, Model] {
  ffi_comp_read_select(name, @ffi.js(owner), fn(m, p) {
    @ffi.js(select(m.cast(), p.cast()))
  }).cast()
}

///|
/// Read a declared `reads[name]` shared Atom value inside `view` (`h.reads[name]`).
///
/// - **Extension**: Typed shared-state reader on `ViewCtx`.
pub fn[Props, A] ViewCtx::read_shared(
  self : ViewCtx[Props],
  name : String,
) -> A {
  ffi_ctx_read_shared(@ffi.js(self), name).cast()
}

///|
/// Read a declared `reads[name]` shared Atom value inside `update` (`$.reads[name]`).
///
/// - **Extension**: Typed shared-state reader on `UpdateCtx`.
pub fn[Props, Model, Msg, R, A] UpdateCtx::read_shared(
  self : UpdateCtx[Props, Model, Msg, R],
  name : String,
) -> A {
  ffi_ctx_read_shared(@ffi.js(self), name).cast()
}

///|
/// Read a declared `reads[name]` shared Atom value inside `EmitUpdateCtx` (`$.reads[name]`).
///
/// - **Extension**: Typed shared-state reader on `EmitUpdateCtx`.
pub fn[Props, Model, Msg, Ev, R, A] EmitUpdateCtx::read_shared(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  name : String,
) -> A {
  ffi_ctx_read_shared(@ffi.js(self), name).cast()
}

// ============================================================================
// 2. Feature — Swappable Component Services (`effect/ui/Feature`)
// ============================================================================

///|
/// A typed Feature service contract (`effect/ui/Feature.Service`) holding Props & Events schemas.
#external
pub type Feature[Props, Ev]

///|
#module("effect/ui/Feature")
extern "js" fn ffi_feature_service_factory() -> @ffi.Js = "Service"

///|
extern "js" fn ffi_feature_build(
  factory : @ffi.Js,
  name : String,
  props_schema : @ffi.Js,
  events_schema : @ffi.Js,
) -> @ffi.Js =
  #| (factory, name, props, events) => events === undefined ? factory(name, { props }) : factory(name, { props, events })

///|
extern "js" fn ffi_feature_to_layer(feat : @ffi.Js, comp : @ffi.Js) -> @ffi.Js =
  #| (feat, comp) => feat.toLayer(comp)

///|
extern "js" fn ffi_feature_render(
  feat : @ffi.Js,
  h : @ffi.Js,
  props : @ffi.Js,
  fallback : (@ffi.Js) -> @ffi.Js,
  on_emit : @ffi.Js,
  key : @ffi.Js,
) -> @ffi.Js =
  #| (feat, h, props, fallback, onEmit, key) => {
  #|   const opts = { props, fallback };
  #|   if (onEmit !== undefined) opts.onEmit = onEmit;
  #|   if (key !== undefined) opts.key = key;
  #|   return feat.render(h, opts);
  #| }

///|
/// Declare a swappable `Feature[Props, Ev]` service (`effect/ui/Feature.Service`).
///
/// - **Upstream**: `effect/ui/Feature.Service`
pub fn[Props, Ev] Feature::make(
  name : String,
  props_schema? : AnySchema[Props],
  events_schema? : AnySchema[Ev],
) -> Feature[Props, Ev] {
  let ev_sc = match events_schema {
    Some(s) => @ffi.js(s)
    None => @ffi.ffi_undefined()
  }
  ffi_feature_build(
    ffi_feature_service_factory(),
    name,
    resolve_any_schema(props_schema),
    ev_sc,
  ).cast()
}

///|
#module("effect/ui/Feature")
extern "js" fn ffi_ov_feature_is_service(u : @ffi.Js) -> Bool = "isService"

///|
/// Return `true` when `value` is a `Feature` service (`effect/ui/Feature.isService`).
///
/// - **Upstream**: `effect/ui/Feature.isService`
pub fn[A] Feature::is_service(value : A) -> Bool {
  ffi_ov_feature_is_service(@ffi.js(value))
}

///|
/// Provide an event-emitting `UiEmitComp` implementation for this `Feature` as a `Layer`.
///
/// - **Upstream**: `effect/ui/Feature.Service.toLayer`
pub fn[Props, Model, Msg, Ev, R] Feature::to_layer(
  self : Feature[Props, Ev],
  comp : UiEmitComp[Props, Model, Msg, Ev, R],
) -> @Effect.Layer[@Effect.NoEnv, Error, R] {
  let layer : @Effect.Layer[@Effect.NoEnv, Error, R] = ffi_feature_to_layer(
    @ffi.js(self),
    @ffi.js(comp),
  ).cast()
  layer.decode_error_to_upstream()
}

///|
/// Provide a non-emitting `UiComp` implementation for this `Feature` as a `Layer`.
///
/// - **Upstream**: `effect/ui/Feature.Service.toLayer`
pub fn[Props, Model, Msg, Ev, R] Feature::to_layer_comp(
  self : Feature[Props, Ev],
  comp : UiComp[Props, Model, Msg, R],
) -> @Effect.Layer[@Effect.NoEnv, Error, R] {
  let layer : @Effect.Layer[@Effect.NoEnv, Error, R] = ffi_feature_to_layer(
    @ffi.js(self),
    @ffi.js(comp),
  ).cast()
  layer.decode_error_to_upstream()
}

///|
/// Render this `Feature` inside a parent `ViewCtx` with a required `fallback` for loading/failure states.
///
/// - **Upstream**: `effect/ui/Feature.Service.render`
pub fn[Props, Ev, PProps, Msg, RF] Feature::render(
  self : Feature[Props, Ev],
  h : ViewCtx[PProps],
  props : Props,
  fallback~ : (@Atom.AsyncResult[Unit, Error]) -> ViewNode[Msg, RF],
  on_emit? : (Ev) -> Msg?,
  key? : String,
) -> ViewNode[Msg, RF] {
  let fb = fn(res : @ffi.Js) -> @ffi.Js { @ffi.js(fallback(res.cast())) }
  let on_emit_js = match on_emit {
    Some(f) =>
      @ffi.js(fn(ev : @ffi.Js) -> @ffi.Js {
        match f(@ffi.ffi_unbox_msg(ev).cast()) {
          Some(m) => @ffi.ffi_box_msg(@ffi.js(m))
          None => @ffi.ffi_undefined()
        }
      })
    None => @ffi.ffi_undefined()
  }
  let key_js = match key {
    Some(k) => @ffi.js(k)
    None => @ffi.ffi_undefined()
  }
  ffi_view_to_node(
    ffi_feature_render(
      @ffi.js(self),
      @ffi.js(h),
      @ffi.js(props),
      fb,
      on_emit_js,
      key_js,
    ),
  ).cast()
}

// ============================================================================
// 3. QueryPersistence — Typed Namespace Helper (`effect/ui/QueryPersistence`)
// ============================================================================

///|
/// Namespace handle for `effect/ui/QueryPersistence` helpers.
pub(all) struct QueryPersistence {}

///|
#module("effect/ui/QueryPersistence")
extern "js" fn ffi_ov_qp_layer_kvs(opts : @ffi.Js) -> @ffi.Js = "layerKvs"

///|
extern "js" fn ffi_ov_qp_opts(
  prefix : String,
  max_age : @ffi.Js,
  version : @ffi.Js,
) -> @ffi.Js =
  #| (prefix, maxAge, version) => version === undefined ? { prefix, maxAge } : { prefix, maxAge, version }

///|
/// Build a `Layer` that persists `persist=true` queries to `@Persistence.KeyValueStore` under `prefix`.
///
/// - **Upstream**: `effect/ui/QueryPersistence.layerKvs`
pub fn[E, RIn : @Persistence.HasKeyValueStore] QueryPersistence::layer_kvs(
  prefix~ : String,
  max_age~ : @Effect.Duration,
  version? : String,
) -> @Effect.Layer[@Effect.NoEnv, E, RIn] {
  let _cap_kvs : (RIn) -> @Effect.Provided[@Persistence.KeyValueStore] = @Persistence.HasKeyValueStore::key_value_store_cap
  ignore(_cap_kvs)
  let opts = ffi_ov_qp_opts(
    prefix,
    @ffi.js(max_age),
    match version {
      Some(v) => @ffi.js(v)
      None => @ffi.ffi_undefined()
    },
  )
  @Effect.unsafe_layer_from_js(ffi_ov_qp_layer_kvs(opts))
}

// ============================================================================
// 4. Query.StreamService — StreamQueryKey & BoundStreamQuery
// ============================================================================

///|
/// A stream-backed Query definition (`effect/ui/Query.StreamService`).
#external
pub type StreamQueryKey[Args, A, E]

///|
/// Self-contained stream-backed Query paired with its stream producer.
pub struct BoundStreamQuery[Args, A, E] {
  priv key : StreamQueryKey[Args, A, E]
  priv stream_fn : (Args) -> @Stream.Stream[A, E, @Effect.NoEnv]
  priv raw_stream_fn : @ffi.Js
}

///|
extern "js" fn ffi_build_stream_query_service(
  service_factory : @ffi.Js,
  name : String,
  args_schema : @ffi.Js,
  success_schema : @ffi.Js,
  error_schema : @ffi.Js,
  idle_ttl : @ffi.Js,
  persist : @ffi.Js,
  reactivity_keys : @ffi.Js,
) -> @ffi.Js =
  #| (ServiceFn, name, args, success, error, idleTimeToLive, persist, reactivityKeys) => {
  #|   const opts = { args, success, error };
  #|   if (idleTimeToLive !== undefined) opts.idleTimeToLive = idleTimeToLive;
  #|   if (persist !== undefined) opts.persist = persist;
  #|   if (reactivityKeys !== undefined) opts.reactivityKeys = reactivityKeys;
  #|   return ServiceFn(name, opts);
  #| }

///|
fn[Args, A, E] wrap_stream_producer(
  producer : (Args) -> @Stream.Stream[A, E, @Effect.NoEnv],
) -> (@ffi.Js) -> @ffi.Js {
  fn(args) { @ffi.js(producer(@ffi.ffi_unbox_msg(args).cast())) }
}

///|
/// Define a stream-backed `StreamQueryKey` (`effect/ui/Query.StreamService`).
///
/// - **Upstream**: `effect/ui/Query.StreamService`
pub fn[Args, A, E] StreamQueryKey::make(
  name : String,
  idle_ttl? : @Effect.Duration,
  args_schema? : AnySchema[Args],
  value_schema? : AnySchema[A],
  error_schema? : AnySchema[E],
  persist? : Bool,
  reactivity_keys? : (Args) -> Array[String],
) -> StreamQueryKey[Args, A, E] {
  let ttl = match idle_ttl {
    Some(d) => @ffi.js(d)
    None => @ffi.ffi_undefined()
  }
  let persist_js = match persist {
    Some(p) => @ffi.js(p)
    None => @ffi.ffi_undefined()
  }
  let rk = match reactivity_keys {
    Some(f) =>
      @ffi.js(fn(raw_args : @ffi.Js) -> FixedArray[String] {
        let ks = f(@ffi.ffi_unbox_msg(raw_args).cast())
        FixedArray::makei(ks.length(), fn(i) { ks[i] })
      })
    None => @ffi.ffi_undefined()
  }
  ffi_build_stream_query_service(
    ffi_query_stream_service_factory(),
    name,
    resolve_any_schema(args_schema),
    resolve_query_value_schema(value_schema),
    resolve_any_schema(error_schema),
    ttl,
    persist_js,
    rk,
  ).cast()
}

///|
/// Build the stream producer Layer for this stream query (`StreamService.toLayer`).
///
/// - **Upstream**: `effect/ui/Query.StreamService.toLayer`
pub fn[Args, A, E] StreamQueryKey::to_layer(
  self : StreamQueryKey[Args, A, E],
  producer : (Args) -> @Stream.Stream[A, E, @Effect.NoEnv],
) -> @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] {
  let layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = ffi_query_to_layer(
    @ffi.js(self),
    @ffi.js(wrap_stream_producer(producer)),
  ).cast()
  layer.decode_error_to_upstream()
}

///|
/// Build the stream producer Layer from an Effect resolving services `RImpl`.
///
/// - **Upstream**: `effect/ui/Query.StreamService.toLayer`
pub fn[Args, A, E, RImpl] StreamQueryKey::to_layer_effect(
  self : StreamQueryKey[Args, A, E],
  build : @Effect.Effect[
    (Args) -> @Stream.Stream[A, E, @Effect.NoEnv],
    Error,
    RImpl,
  ],
) -> @Effect.Layer[@Effect.NoEnv, Error, RImpl] {
  let eff = build.map(fn(f) { wrap_stream_producer(f) })
  let layer : @Effect.Layer[@Effect.NoEnv, Error, RImpl] = ffi_query_to_layer(
    @ffi.js(self),
    @ffi.js(eff),
  ).cast()
  layer.decode_error_to_upstream()
}

///|
/// Pair an existing `StreamQueryKey` with its stream producer into a self-contained `BoundStreamQuery`.
///
/// - **Extension**: Self-contained stream query binding over `StreamQueryKey`.
pub fn[Args, A, E] StreamQueryKey::bind(
  self : StreamQueryKey[Args, A, E],
  producer : (Args) -> @Stream.Stream[A, E, @Effect.NoEnv],
) -> BoundStreamQuery[Args, A, E] {
  {
    key: self,
    stream_fn: producer,
    raw_stream_fn: @ffi.js(wrap_stream_producer(producer)),
  }
}

///|
/// Inspect the current cached `AsyncResult[A, E]` without opening the stream.
///
/// - **Upstream**: `effect/ui/Query.StreamService.peek`
pub fn[Args, A, E, Err, R : HasCache] StreamQueryKey::peek(
  self : StreamQueryKey[Args, A, E],
  args : Args,
) -> @Effect.Effect[@Atom.AsyncResult[A, E], Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  ffi_query_peek(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args))).cast()
}

///|
/// Close and invalidate one entry or all entries of this stream query.
///
/// - **Upstream**: `effect/ui/Query.StreamService.invalidate`
pub fn[Args, A, E, Err, R : HasCache] StreamQueryKey::invalidate(
  self : StreamQueryKey[Args, A, E],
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
/// Whole-query invalidation target for `CmdService::make(invalidates=...)`.
///
/// - **Extension**: Stream query invalidation target.
pub fn[Args, A, E] StreamQueryKey::target(
  self : StreamQueryKey[Args, A, E],
) -> QueryTarget = "%identity"

///|
/// Single-entry invalidation target (`StreamService.entry(args)`).
///
/// - **Upstream**: `effect/ui/Query.StreamService.entry`
pub fn[Args, A, E] StreamQueryKey::entry(
  self : StreamQueryKey[Args, A, E],
  args : Args,
) -> QueryTarget {
  ffi_query_entry(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(args))).cast()
}

///|
/// Build an optimistic cache `Patch` for one entry (`StreamService.patch`).
///
/// - **Upstream**: `effect/ui/Query.StreamService.patch`
pub fn[Args, A, E] StreamQueryKey::patch(
  self : StreamQueryKey[Args, A, E],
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
/// Declare this stream query as a typed `QuerySlot` for `UiComp::make(queries=[...])`.
///
/// - **Extension**: Typed declarative query slot over `StreamQueryKey`.
pub fn[Args, A, E, Props, Model] StreamQueryKey::slot(
  self : StreamQueryKey[Args, A, E],
  name : String,
  args : (Props, Model) -> Args?,
) -> QuerySlot[Props, Model, A, E] {
  let qk : QueryKey[Args, A, E] = @ffi.js(self).cast()
  qk.slot(name, args)
}

///|
/// Define a self-contained `BoundStreamQuery` pairing a `StreamQueryKey` with its stream producer.
///
/// - **Extension**: Self-contained stream query constructor.
pub fn[Args, A, E] BoundStreamQuery::make(
  name : String,
  producer : (Args) -> @Stream.Stream[A, E, @Effect.NoEnv],
  idle_ttl? : @Effect.Duration,
  args_schema? : AnySchema[Args],
  value_schema? : AnySchema[A],
  error_schema? : AnySchema[E],
  persist? : Bool,
  reactivity_keys? : (Args) -> Array[String],
) -> BoundStreamQuery[Args, A, E] {
  let key : StreamQueryKey[Args, A, E] = StreamQueryKey::make(
    name,
    idle_ttl?,
    args_schema?,
    value_schema?,
    error_schema?,
    persist?,
    reactivity_keys?,
  )
  key.bind(producer)
}

///|
/// Return the underlying `StreamQueryKey`.
///
/// - **Extension**: Accessor for the `StreamQueryKey` inside a `BoundStreamQuery`.
pub fn[Args, A, E] BoundStreamQuery::key(
  self : BoundStreamQuery[Args, A, E],
) -> StreamQueryKey[Args, A, E] {
  self.key
}

///|
/// Build the producer Layer for this `BoundStreamQuery`.
///
/// - **Extension**: Delegates to `StreamQueryKey::to_layer`.
pub fn[Args, A, E] BoundStreamQuery::to_layer(
  self : BoundStreamQuery[Args, A, E],
) -> @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] {
  self.key.to_layer(self.stream_fn)
}

///|
/// Build a combined `Cache` + stream producer `Layer`.
///
/// - **Extension**: Combined `Query.layer()` + `toLayer` builder on `BoundStreamQuery`.
pub fn[Args, A, E] BoundStreamQuery::into_cache_layer(
  self : BoundStreamQuery[Args, A, E],
) -> @Effect.Layer[@Effect.Provided[Cache], Error, @Effect.NoEnv] {
  query_cache_layer().merge2(self.to_layer(), fn(cache, _) { cache })
}

///|
/// Read the latest element from this stream query, opening the stream if needed.
///
/// - **Upstream**: `effect/ui/Query.StreamService.get`
pub fn[Args, A, E, R : HasCache] BoundStreamQuery::get(
  self : BoundStreamQuery[Args, A, E],
  args : Args,
) -> @Effect.Effect[A, E, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  let raw = ffi_query_get(@ffi.js(self.key), @ffi.ffi_box_msg(@ffi.js(args)))
  ffi_effect_provide_service(raw, @ffi.js(self.key), self.raw_stream_fn).cast()
}

///|
/// Open the stream in the background if not already open.
///
/// - **Upstream**: `effect/ui/Query.StreamService.prefetch`
pub fn[Args, A, E, Err, R : HasCache] BoundStreamQuery::prefetch(
  self : BoundStreamQuery[Args, A, E],
  args : Args,
) -> @Effect.Effect[Unit, Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  let raw = ffi_query_prefetch(
    @ffi.js(self.key),
    @ffi.ffi_box_msg(@ffi.js(args)),
  )
  ffi_effect_provide_service(raw, @ffi.js(self.key), self.raw_stream_fn).cast()
}

///|
/// Watch live `AsyncResult[A, E]` updates from this stream query.
///
/// - **Upstream**: `effect/ui/Query.StreamService.changes`
pub fn[Args, A, E, Err, R : HasCache] BoundStreamQuery::changes(
  self : BoundStreamQuery[Args, A, E],
  args : Args,
) -> @Stream.Stream[@Atom.AsyncResult[A, E], Err, R] {
  let _cap : (R) -> @Effect.Provided[Cache] = HasCache::cache_cap
  ignore(_cap)
  let raw = ffi_query_changes(
    @ffi.js(self.key),
    @ffi.ffi_box_msg(@ffi.js(args)),
  )
  ffi_stream_provide_service(raw, @ffi.js(self.key), self.raw_stream_fn).cast()
}

///|
/// Inspect the current cached `AsyncResult[A, E]` without opening the stream.
///
/// - **Extension**: Delegates to `StreamQueryKey::peek`.
pub fn[Args, A, E, Err, R : HasCache] BoundStreamQuery::peek(
  self : BoundStreamQuery[Args, A, E],
  args : Args,
) -> @Effect.Effect[@Atom.AsyncResult[A, E], Err, R] {
  self.key.peek(args)
}

///|
/// Close and invalidate one or all entries of this stream query.
///
/// - **Extension**: Delegates to `StreamQueryKey::invalidate`.
pub fn[Args, A, E, Err, R : HasCache] BoundStreamQuery::invalidate(
  self : BoundStreamQuery[Args, A, E],
  args? : Args,
) -> @Effect.Effect[Unit, Err, R] {
  self.key.invalidate(args?)
}

///|
/// Declare a typed `QuerySlot` for this `BoundStreamQuery`.
///
/// - **Extension**: Delegates to `StreamQueryKey::slot`.
pub fn[Args, A, E, Props, Model] BoundStreamQuery::slot(
  self : BoundStreamQuery[Args, A, E],
  name : String,
  args : (Props, Model) -> Args?,
) -> QuerySlot[Props, Model, A, E] {
  self.key.slot(name, args)
}

// ============================================================================
// 5. Virtualizer — ScrollTarget / ScrollTo / VirtualProps / VirtualEvents / Plan
// ============================================================================

///|
/// Where a virtual list scroll request goes (`effect/ui/Virtualizer.ScrollTarget`).
#derive(Eq, Debug)
pub(all) enum ScrollTarget {
  End
  Index(Int32)
  Key(String)
  Offset(Double)
}

///|
pub impl Show for ScrollTarget with fn output(self, logger) {
  match self {
    End => logger.write_string("End")
    Index(i) => logger.write_string("Index(\{i})")
    Key(k) => logger.write_string("Key(\{k})")
    Offset(o) => logger.write_string("Offset(\{o})")
  }
}

///|
/// Alignment of a requested item within the viewport (`effect/ui/Virtualizer.Align`).
#derive(Eq, Debug)
pub(all) enum ScrollAlign {
  Start
  Center
  End
  Nearest
}

///|
pub impl Show for ScrollAlign with fn output(self, logger) {
  let s = match self {
    Start => "start"
    Center => "center"
    End => "end"
    Nearest => "nearest"
  }
  logger.write_string(s)
}

///|
fn ScrollAlign::to_js_str(self : ScrollAlign) -> String {
  match self {
    Start => "start"
    Center => "center"
    End => "end"
    Nearest => "nearest"
  }
}

///|
/// Scroll animation behavior (`effect/ui/Virtualizer.ScrollTo.behavior`).
#derive(Eq, Debug)
pub(all) enum ScrollBehavior {
  Instant
  Smooth
}

///|
pub impl Show for ScrollBehavior with fn output(self, logger) {
  let s = match self {
    Instant => "instant"
    Smooth => "smooth"
  }
  logger.write_string(s)
}

///|
fn ScrollBehavior::to_js_str(self : ScrollBehavior) -> String {
  match self {
    Instant => "instant"
    Smooth => "smooth"
  }
}

///|
/// A typed scroll request (`effect/ui/Virtualizer.ScrollTo`).
#derive(Eq, Debug)
pub(all) struct ScrollTo {
  target : ScrollTarget
  align : ScrollAlign?
  id : String?
  behavior : ScrollBehavior?
}

///|
/// Construct a typed `ScrollTo` request.
///
/// - **Upstream**: `effect/ui/Virtualizer.ScrollTo`
pub fn ScrollTo::make(
  target : ScrollTarget,
  align? : ScrollAlign,
  id? : String,
  behavior? : ScrollBehavior,
) -> ScrollTo {
  { target, align, id, behavior, }
}

///|
/// Item placement mode for a virtual list (`"flow"` or `"absolute"`).
#derive(Eq, Debug)
pub(all) enum VirtualLayout {
  Flow
  Absolute
}

///|
pub impl Show for VirtualLayout with fn output(self, logger) {
  let s = match self {
    Flow => "flow"
    Absolute => "absolute"
  }
  logger.write_string(s)
}

///|
fn VirtualLayout::to_js_str(self : VirtualLayout) -> String {
  match self {
    Flow => "flow"
    Absolute => "absolute"
  }
}

///|
/// Typed props for a virtual list (`effect/ui/Virtualizer.Props`).
#derive(Eq, Debug)
pub(all) struct VirtualProps {
  count : Int32?
  item_size : Double
  sizes : Array[Double]?
  measure : Bool?
  keys : Array[String]?
  overscan : Int32?
  initial_count : Int32?
  dataset : String?
  scroll_to : ScrollTo?
  follow_end : Bool?
  reserve_start : Double?
  sticky : Array[Int32]?
  layout : VirtualLayout?
  horizontal : Bool?
  track_scroll : Bool?
}

///|
/// Build typed `VirtualProps` for `effect/ui/Virtualizer` or kit `VirtualList` components.
///
/// - **Upstream**: `effect/ui/Virtualizer.Props`
pub fn VirtualProps::make(
  item_size~ : Double,
  count? : Int32,
  sizes? : ArrayView[Double],
  measure? : Bool,
  keys? : ArrayView[String],
  overscan? : Int32,
  initial_count? : Int32,
  dataset? : String,
  scroll_to? : ScrollTo,
  follow_end? : Bool,
  reserve_start? : Double,
  sticky? : ArrayView[Int32],
  layout? : VirtualLayout,
  horizontal? : Bool,
  track_scroll? : Bool,
) -> VirtualProps {
  {
    count,
    item_size,
    sizes: sizes.map(fn(xs) { xs.to_owned() }),
    measure,
    keys: keys.map(fn(xs) { xs.to_owned() }),
    overscan,
    initial_count,
    dataset,
    scroll_to,
    follow_end,
    reserve_start,
    sticky: sticky.map(fn(xs) { xs.to_owned() }),
    layout,
    horizontal,
    track_scroll,
  }
}

///|
/// Payload of a `Virtualizer.Events.Scrolled` event.
#derive(Eq, Debug)
pub(all) struct ScrolledEvent {
  first : Int32
  last : Int32
  at_start : Bool
  at_end : Bool
  offset : Double
  height : Double
  length : Double
  scrolling : Bool
}

///|
/// Typed virtual list events (`effect/ui/Virtualizer.Events`).
#derive(Eq, Debug)
pub(all) enum VirtualEvents {
  Scrolled(ScrolledEvent)
}

///|
/// A computed render plan returned by `VirtualProps::plan` (`effect/ui/Virtualizer.Plan`).
#external
pub type VirtualPlan

///|
extern "js" fn ffi_scroll_target_end() -> @ffi.Js =
  #| () => ({ _tag: "End" })

///|
extern "js" fn ffi_scroll_target_index(index : Int32) -> @ffi.Js =
  #| (index) => ({ _tag: "Index", index })

///|
extern "js" fn ffi_scroll_target_key(key : String) -> @ffi.Js =
  #| (key) => ({ _tag: "Key", key })

///|
extern "js" fn ffi_scroll_target_offset(offset : Double) -> @ffi.Js =
  #| (offset) => ({ _tag: "Offset", offset })

///|
extern "js" fn ffi_scroll_to_obj(
  target : @ffi.Js,
  align : @ffi.Js,
  id : @ffi.Js,
  behavior : @ffi.Js,
) -> @ffi.Js =
  #| (target, align, id, behavior) => {
  #|   const o = { target };
  #|   if (align !== undefined) o.align = align;
  #|   if (id !== undefined) o.id = id;
  #|   if (behavior !== undefined) o.behavior = behavior;
  #|   return o;
  #| }

///|
fn ScrollTarget::to_js(self : ScrollTarget) -> @ffi.Js {
  match self {
    End => ffi_scroll_target_end()
    Index(i) => ffi_scroll_target_index(i)
    Key(k) => ffi_scroll_target_key(k)
    Offset(o) => ffi_scroll_target_offset(o)
  }
}

///|
fn ScrollTo::to_js(self : ScrollTo) -> @ffi.Js {
  ffi_scroll_to_obj(
    self.target.to_js(),
    match self.align {
      Some(a) => @ffi.js(a.to_js_str())
      None => @ffi.ffi_undefined()
    },
    match self.id {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    match self.behavior {
      Some(b) => @ffi.js(b.to_js_str())
      None => @ffi.ffi_undefined()
    },
  )
}

///|
#module("effect/ui/Virtualizer")
extern "js" fn ffi_virt_same_scroll_to(a : @ffi.Js, b : @ffi.Js) -> Bool = "sameScrollTo"

///|
#module("effect/ui/Virtualizer")
extern "js" fn ffi_virt_init(props : @ffi.Js) -> @ffi.Js = "init"

///|
#module("effect/ui/Virtualizer")
extern "js" fn ffi_virt_plan(model : @ffi.Js, props : @ffi.Js) -> @ffi.Js = "plan"

///|
extern "js" fn ffi_virt_props_build(
  item_size : Double,
  count : @ffi.Js,
  sizes : @ffi.Js,
  measure : @ffi.Js,
  keys : @ffi.Js,
  overscan : @ffi.Js,
  initial_count : @ffi.Js,
  dataset : @ffi.Js,
  scroll_to : @ffi.Js,
  follow_end : @ffi.Js,
  reserve_start : @ffi.Js,
  sticky : @ffi.Js,
  layout : @ffi.Js,
  horizontal : @ffi.Js,
  track_scroll : @ffi.Js,
) -> @ffi.Js =
  #| (itemSize, count, sizes, measure, keys, overscan, initialCount, dataset, scrollTo, followEnd, reserveStart, sticky, layout, horizontal, trackScroll) => {
  #|   const o = { itemSize };
  #|   if (count !== undefined) o.count = count;
  #|   if (sizes !== undefined) o.sizes = sizes;
  #|   if (measure !== undefined) o.measure = measure;
  #|   if (keys !== undefined) o.keys = keys;
  #|   if (overscan !== undefined) o.overscan = overscan;
  #|   if (initialCount !== undefined) o.initialCount = initialCount;
  #|   if (dataset !== undefined) o.dataset = dataset;
  #|   if (scrollTo !== undefined) o.scrollTo = scrollTo;
  #|   if (followEnd !== undefined) o.followEnd = followEnd;
  #|   if (reserveStart !== undefined) o.reserveStart = reserveStart;
  #|   if (sticky !== undefined) o.sticky = sticky;
  #|   if (layout !== undefined) o.layout = layout;
  #|   if (horizontal !== undefined) o.horizontal = horizontal;
  #|   if (trackScroll !== undefined) o.trackScroll = trackScroll;
  #|   return o;
  #| }

///|
/// Compare two `ScrollTo` requests using upstream `Virtualizer.sameScrollTo`.
///
/// - **Upstream**: `effect/ui/Virtualizer.sameScrollTo`
pub fn ScrollTo::same(self : ScrollTo, other : ScrollTo) -> Bool {
  ffi_virt_same_scroll_to(self.to_js(), other.to_js())
}

///|
/// Convert typed `VirtualProps` into the generated `VirtualizerProps` handle.
///
/// - **Extension**: Zero-boilerplate encoder for `effect/ui/Virtualizer.Props`.
pub fn VirtualProps::to_raw(self : VirtualProps) -> VirtualizerProps {
  let sizes_js = match self.sizes {
    Some(arr) => @ffi.js(FixedArray::makei(arr.length(), fn(i) { arr[i] }))
    None => @ffi.ffi_undefined()
  }
  let keys_js = match self.keys {
    Some(arr) => @ffi.js(FixedArray::makei(arr.length(), fn(i) { arr[i] }))
    None => @ffi.ffi_undefined()
  }
  let sticky_js = match self.sticky {
    Some(arr) => @ffi.js(FixedArray::makei(arr.length(), fn(i) { arr[i] }))
    None => @ffi.ffi_undefined()
  }
  ffi_virt_props_build(
    self.item_size,
    match self.count {
      Some(c) => @ffi.js(c)
      None => @ffi.ffi_undefined()
    },
    sizes_js,
    match self.measure {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
    keys_js,
    match self.overscan {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
    match self.initial_count {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
    match self.dataset {
      Some(s) => @ffi.js(s)
      None => @ffi.ffi_undefined()
    },
    match self.scroll_to {
      Some(s) => s.to_js()
      None => @ffi.ffi_undefined()
    },
    match self.follow_end {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
    match self.reserve_start {
      Some(d) => @ffi.js(d)
      None => @ffi.ffi_undefined()
    },
    sticky_js,
    match self.layout {
      Some(l) => @ffi.js(l.to_js_str())
      None => @ffi.ffi_undefined()
    },
    match self.horizontal {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
    match self.track_scroll {
      Some(b) => @ffi.js(b)
      None => @ffi.ffi_undefined()
    },
  ).cast()
}

///|
/// Initialize an unlaid-out `VirtualizerModel` from typed `VirtualProps` (`Virtualizer.init`).
///
/// - **Upstream**: `effect/ui/Virtualizer.init`
pub fn VirtualProps::init(self : VirtualProps) -> VirtualizerModel {
  ffi_virt_init(@ffi.js(self.to_raw())).cast()
}

///|
/// Compute the render `VirtualPlan` for `model` and typed `VirtualProps` (`Virtualizer.plan`).
///
/// - **Upstream**: `effect/ui/Virtualizer.plan`
pub fn VirtualProps::plan(
  self : VirtualProps,
  model : VirtualizerModel,
) -> VirtualPlan {
  ffi_virt_plan(@ffi.js(model), @ffi.js(self.to_raw())).cast()
}

///|
extern "js" fn ffi_plan_int_raw(p : @ffi.Js, k : String) -> @ffi.Js =
  #| (p, k) => (p[k] ?? 0)

///|
fn ffi_plan_int(p : @ffi.Js, k : String) -> Int32 {
  @ffi.ffi_to_int32(ffi_plan_int_raw(p, k))
}

///|
extern "js" fn ffi_plan_num(p : @ffi.Js, k : String) -> Double =
  #| (p, k) => Number(p[k] ?? 0)

///|
extern "js" fn ffi_plan_bool(p : @ffi.Js, k : String) -> Bool =
  #| (p, k) => Boolean(p[k])

///|
extern "js" fn ffi_plan_items_raw(p : @ffi.Js) -> FixedArray[@ffi.Js] =
  #| (p) => (p.items || [])

///|
extern "js" fn ffi_plan_offset_of(p : @ffi.Js, idx : Int32) -> Double =
  #| (p, idx) => Number(p.offsetOf(idx))

///|
/// Total number of items in the virtualized list.
///
/// - **Upstream**: `effect/ui/Virtualizer.Plan.count`
pub fn VirtualPlan::count(self : VirtualPlan) -> Int32 {
  ffi_plan_int(@ffi.js(self), "count")
}

///|
/// Total scroll length of the virtualized list.
///
/// - **Upstream**: `effect/ui/Virtualizer.Plan.total`
pub fn VirtualPlan::total(self : VirtualPlan) -> Double {
  ffi_plan_num(@ffi.js(self), "total")
}

///|
/// Space before the first rendered item.
///
/// - **Upstream**: `effect/ui/Virtualizer.Plan.before`
pub fn VirtualPlan::before(self : VirtualPlan) -> Double {
  ffi_plan_num(@ffi.js(self), "before")
}

///|
/// Space after the last rendered item.
///
/// - **Upstream**: `effect/ui/Virtualizer.Plan.after`
pub fn VirtualPlan::after(self : VirtualPlan) -> Double {
  ffi_plan_num(@ffi.js(self), "after")
}

///|
/// Whether a scroll request is waiting to be applied.
///
/// - **Upstream**: `effect/ui/Virtualizer.Plan.waiting`
pub fn VirtualPlan::waiting(self : VirtualPlan) -> Bool {
  ffi_plan_bool(@ffi.js(self), "waiting")
}

///|
/// Indices of items to render in this pass (window + sticky + focused).
///
/// - **Upstream**: `effect/ui/Virtualizer.Plan.items`
pub fn VirtualPlan::items(self : VirtualPlan) -> Array[Int32] {
  let raw = ffi_plan_items_raw(@ffi.js(self))
  Array::makei(raw.length(), fn(i) { @ffi.ffi_to_int32(raw[i]) })
}

///|
/// Scroll offset of the row holding the item at `index`.
///
/// - **Upstream**: `effect/ui/Virtualizer.Plan.offsetOf`
pub fn VirtualPlan::offset_of(self : VirtualPlan, index : Int32) -> Double {
  ffi_plan_offset_of(@ffi.js(self), index)
}

///|
extern "js" fn ffi_is_scrolled_event(ev : @ffi.Js) -> Bool =
  #| (ev) => Boolean(ev && ev._tag === "Scrolled")

///|
/// Decode a raw upstream `Virtualizer.Events` value into `VirtualEvents?`.
///
/// - **Upstream**: `effect/ui/Virtualizer.Events`
pub fn[T] VirtualEvents::decode(raw : T) -> VirtualEvents? {
  let j = @ffi.js(raw)
  if ffi_is_scrolled_event(j) {
    Some(
      Scrolled({
        first: ffi_plan_int(j, "first"),
        last: ffi_plan_int(j, "last"),
        at_start: ffi_plan_bool(j, "atStart"),
        at_end: ffi_plan_bool(j, "atEnd"),
        offset: ffi_plan_num(j, "offset"),
        height: ffi_plan_num(j, "height"),
        length: ffi_plan_num(j, "length"),
        scrolling: ffi_plan_bool(j, "scrolling"),
      }),
    )
  } else {
    None
  }
}

// ============================================================================
// 6. Query.SettableSignal & Renderer.Host Bound-Child Hooks (`4.2.0`)
// ============================================================================

///|
extern "js" fn ffi_settable_signal_get(sig : @ffi.Js) -> Bool =
  #| (s) => Boolean(s.get())

///|
extern "js" fn ffi_settable_signal_set(sig : @ffi.Js, value : Bool) -> Unit =
  #| (s, v) => { s.set(v); }

///|
/// Read the current boolean value of a `SettableSignal` (`signal.get()`).
///
/// - **Upstream**: `effect/ui/Query.Signal.get`
pub fn SettableSignal::get(self : SettableSignal) -> Bool {
  ffi_settable_signal_get(@ffi.js(self))
}

///|
/// Update a `SettableSignal`'s value and notify subscribers if it changed (`signal.set(value)`).
///
/// - **Upstream**: `effect/ui/Query.SettableSignal.set`
pub fn SettableSignal::set(self : SettableSignal, value : Bool) -> Unit {
  ffi_settable_signal_set(@ffi.js(self), value)
}

///|
extern "js" fn ffi_host_visible(host : @ffi.Js, node : @ffi.Js) -> Bool =
  #| (h, n) => typeof h.visible === "function" ? Boolean(h.visible(n)) : true

///|
extern "js" fn ffi_host_fits(
  host : @ffi.Js,
  parent : @ffi.Js,
  node : @ffi.Js,
) -> Bool =
  #| (h, p, n) => typeof h.fits === "function" ? Boolean(h.fits(p, n)) : true

///|
extern "js" fn ffi_host_with_hooks(
  host : @ffi.Js,
  visible : @ffi.Js,
  fits : @ffi.Js,
) -> @ffi.Js =
  #| (h, visible, fits) => {
  #|   const next = Object.assign({}, h);
  #|   if (visible !== undefined) next.visible = visible;
  #|   if (fits !== undefined) next.fits = fits;
  #|   return next;
  #| }

///|
/// Query whether `host` currently shows `node` (`Host.visible`, defaulting to `true` when omitted).
///
/// - **Upstream**: `effect/ui/Renderer.Host.visible`
pub fn[N] Host::visible(self : Host, node : N) -> Bool {
  ffi_host_visible(@ffi.js(self), @ffi.js(node))
}

///|
/// Query whether `node` can be moved directly under `parent` on `host` (`Host.fits`, defaulting to `true`).
///
/// - **Upstream**: `effect/ui/Renderer.Host.fits`
pub fn[N] Host::fits(self : Host, parent : N, node : N) -> Bool {
  ffi_host_fits(@ffi.js(self), @ffi.js(parent), @ffi.js(node))
}

///|
/// Clone `host` with optional `visible` and/or `fits` hooks for bound-child movement and visibility gating (`#11276`).
///
/// - **Upstream**: `effect/ui/Renderer.Host`
pub fn[N] Host::with_bound_hooks(
  self : Host,
  visible? : (N) -> Bool,
  fits? : (N, N) -> Bool,
) -> Host {
  let vis_js = match visible {
    Some(f) => @ffi.js(fn(n : @ffi.Js) -> Bool { f(n.cast()) })
    None => @ffi.ffi_undefined()
  }
  let fits_js = match fits {
    Some(f) =>
      @ffi.js(fn(p : @ffi.Js, n : @ffi.Js) -> Bool { f(p.cast(), n.cast()) })
    None => @ffi.ffi_undefined()
  }
  ffi_host_with_hooks(@ffi.js(self), vis_js, fits_js).cast()
}

///|
/// Mounted component instance handle returned by `Root::instance` (`effect/ui/Renderer.ControlledInstance`).
#external
pub type ControlledInstance

///|
#module("effect/ui/Renderer")
extern "js" fn ffi_renderer_instance_root(
  root : @ffi.Js,
  number : Double,
) -> @ffi.Js = "instance"

///|
extern "js" fn ffi_ctrl_inst_str(inst : @ffi.Js, k : String) -> String =
  #| (i, k) => String(i && i[k] != null ? i[k] : "")

///|
extern "js" fn ffi_ctrl_inst_num(inst : @ffi.Js) -> @ffi.Js =
  #| (i) => (i && typeof i.instance === "number" ? i.instance : 0)

///|
/// Return the instance's path (`ControlledInstance.path`).
///
/// - **Upstream**: `effect/ui/Renderer.Instance.path`
pub fn ControlledInstance::path(self : ControlledInstance) -> String {
  ffi_ctrl_inst_str(@ffi.js(self), "path")
}

///|
/// Return the instance's `MessageLog` instance number (`ControlledInstance.instance`).
///
/// - **Upstream**: `effect/ui/Renderer.Instance.instance`
pub fn ControlledInstance::number(self : ControlledInstance) -> Int32 {
  @ffi.ffi_to_int32(ffi_ctrl_inst_num(@ffi.js(self)))
}

///|
/// Look up a mounted component instance under `root` by its `MessageLog` instance number (`Renderer.instance`).
///
/// - **Upstream**: `effect/ui/Renderer.instance`
pub fn Root::instance(self : Root, number : Int32) -> ControlledInstance? {
  let raw = ffi_renderer_instance_root(@ffi.js(self), number.to_double())
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

// ============================================================================
// 7. Root::set_props & Renderer::slow_phases
// ============================================================================

///|
extern "js" fn ffi_root_set_props(root : @ffi.Js, props : @ffi.Js) -> Unit =
  #| (r, p) => { r.setProps(p); }

///|
extern "js" fn ffi_root_send(root : @ffi.Js, msg : @ffi.Js) -> Unit =
  #| (r, m) => { r.send(m); }

///|
extern "js" fn ffi_root_model(root : @ffi.Js) -> @ffi.Js =
  #| (r) => r.model()

///|
extern "js" fn ffi_root_str(root : @ffi.Js, k : String) -> String =
  #| (r, k) => String(r[k] ?? "")

///|
extern "js" fn ffi_root_adopted(root : @ffi.Js) -> @ffi.Js =
  #| (r) => r.adopted

///|
/// Give a mounted `Root` new props without remounting (`root.setProps(props)`).
///
/// - **Upstream**: `effect/ui/Renderer.Root.setProps`
pub fn[Props] Root::set_props(self : Root, props : Props) -> Unit {
  ffi_root_set_props(@ffi.js(self), @ffi.js(props))
}

///|
/// Send a typed message to a mounted `Root` (`root.send(msg)`).
///
/// - **Upstream**: `effect/ui/Renderer.Root.send`
pub fn[Msg] Root::send(self : Root, msg : Msg) -> Unit {
  ffi_root_send(@ffi.js(self), @ffi.ffi_box_msg(@ffi.js(msg)))
}

///|
/// Read the current `Model` of a mounted `Root`, or `None` before `init` / after a crash.
///
/// - **Upstream**: `effect/ui/Renderer.Root.model`
pub fn[Model] Root::model(self : Root) -> Model? {
  let raw = ffi_root_model(@ffi.js(self))
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
/// Return the root instance's path (`/<name>` or `/<name>[<key>]`).
///
/// - **Upstream**: `effect/ui/Renderer.Root.path`
pub fn Root::path(self : Root) -> String {
  ffi_root_str(@ffi.js(self), "path")
}

///|
/// Return the root session id recorded in `MessageLog`.
///
/// - **Upstream**: `effect/ui/Renderer.Root.session`
pub fn Root::session(self : Root) -> String {
  ffi_root_str(@ffi.js(self), "session")
}

///|
/// Effect that completes once every instance under this `Root` has adopted server nodes.
///
/// - **Upstream**: `effect/ui/Renderer.Root.adopted`
pub fn[E, R] Root::adopted(self : Root) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_root_adopted(@ffi.js(self)))
}

///|
/// One renderer phase (`update`, `view`, or `flush`) that exceeded its budget (`effect/ui/Renderer.SlowPhase`).
#derive(Eq, Debug)
pub(all) enum SlowPhase {
  Update(
    path~ : String,
    component~ : String,
    duration~ : Double,
    budget~ : Double,
  )
  View(
    path~ : String,
    component~ : String,
    duration~ : Double,
    budget~ : Double,
  )
  Flush(duration~ : Double, budget~ : Double)
}

///|
pub impl Show for SlowPhase with fn output(self, logger) {
  match self {
    Update(path~, component~, duration~, budget~) =>
      logger.write_string(
        "Update(\{path}, \{component}, \{duration}ms > \{budget}ms)",
      )
    View(path~, component~, duration~, budget~) =>
      logger.write_string(
        "View(\{path}, \{component}, \{duration}ms > \{budget}ms)",
      )
    Flush(duration~, budget~) =>
      logger.write_string("Flush(\{duration}ms > \{budget}ms)")
  }
}

///|
#module("effect/ui/Renderer")
extern "js" fn ffi_slow_phases_raw(opts : @ffi.Js) -> @ffi.Js = "slowPhases"

///|
extern "js" fn ffi_slow_phases_opts(
  update : @ffi.Js,
  view : @ffi.Js,
  flush : @ffi.Js,
  on_slow : (@ffi.Js) -> Unit,
) -> @ffi.Js =
  #| (update, view, flush, onSlow) => {
  #|   const o = { onSlow };
  #|   if (update !== undefined) o.update = update;
  #|   if (view !== undefined) o.view = view;
  #|   if (flush !== undefined) o.flush = flush;
  #|   return o;
  #| }

///|
extern "js" fn ffi_slow_str(s : @ffi.Js, k : String) -> String =
  #| (s, k) => String(s && s[k] != null ? s[k] : "")

///|
extern "js" fn ffi_slow_num(s : @ffi.Js, k : String) -> Double =
  #| (s, k) => Number(s && s[k] != null ? s[k] : 0)

///|
/// Build a `Layer` that reports each `update`, `view`, or `flush` exceeding its budget (`Renderer.slowPhases`).
///
/// - **Upstream**: `effect/ui/Renderer.slowPhases`
pub fn[E, RIn] Renderer::slow_phases(
  update? : @Effect.Duration,
  view? : @Effect.Duration,
  flush? : @Effect.Duration,
  on_slow~ : (SlowPhase) -> Unit,
) -> @Effect.Layer[@Effect.NoEnv, E, RIn] {
  let opts = ffi_slow_phases_opts(
    match update {
      Some(d) => @ffi.js(d)
      None => @ffi.ffi_undefined()
    },
    match view {
      Some(d) => @ffi.js(d)
      None => @ffi.ffi_undefined()
    },
    match flush {
      Some(d) => @ffi.js(d)
      None => @ffi.ffi_undefined()
    },
    fn(raw : @ffi.Js) -> Unit {
      let phase = ffi_slow_str(raw, "phase")
      let dur = ffi_slow_num(raw, "duration")
      let bud = ffi_slow_num(raw, "budget")
      match phase {
        "update" =>
          on_slow(
            Update(
              path=ffi_slow_str(raw, "path"),
              component=ffi_slow_str(raw, "component"),
              duration=dur,
              budget=bud,
            ),
          )
        "view" =>
          on_slow(
            View(
              path=ffi_slow_str(raw, "path"),
              component=ffi_slow_str(raw, "component"),
              duration=dur,
              budget=bud,
            ),
          )
        _ => on_slow(Flush(duration=dur, budget=bud))
      }
    },
  )
  @Effect.unsafe_layer_from_js(ffi_slow_phases_raw(opts))
}
