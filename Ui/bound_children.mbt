/// - **Overlay**: higher-order — Strongly-typed Bound Children (#11276) over effect/ui/Component.{child, childMany} and View.Helper.children.

///|
/// A declarative bound-child entry passed to `UiComp::make(children=[...])` (`#11276`).
/// Bound children start with their parent, keep their Model, queries, Subscriptions, and running Commands
/// while unplaced, and propagate their requirements `R` into the parent even when unplaced.
#external
pub type CompChild[Props, Model, Msg, R]

///|
/// A typed handle to a single (always-bound or optional) bound child declared via
/// `UiComp::{bind_child, bind_child_opt}` or `UiEmitComp::{bind_child, bind_child_opt}`.
/// Pass `.decl()` to the parent's `children=[...]` and call `.place(h, ...)` inside `view`.
#external
pub type BoundChildSlot[Props, Model, Msg, R]

///|
/// A typed handle to a keyed collection of bound children declared via
/// `UiComp::bind_child_many` or `UiEmitComp::bind_child_many` (`effect/ui/Component.childMany`).
/// Pass `.decl()` to the parent's `children=[...]` and call `.place(h, key, ...)` inside `view`.
#external
pub type BoundChildManySlot[Props, Model, Msg, R]

///|
#module("effect/ui/Component")
extern "js" fn ffi_bound_child_raw(
  component : @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "child"

///|
#module("effect/ui/Component")
extern "js" fn ffi_bound_child_many_raw(
  component : @ffi.Js,
  opts : @ffi.Js,
) -> @ffi.Js = "childMany"

///|
extern "js" fn ffi_bound_child_entry(
  name : String,
  eval_fn : (@ffi.Js, @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (name, evalFn) => ({ name, eval: evalFn })

///|
extern "js" fn ffi_bound_child_name(entry : @ffi.Js) -> String =
  #| (entry) => entry.name

///|
extern "js" fn ffi_bound_child_opts(
  props : @ffi.Js,
  key : @ffi.Js,
  on_emit : @ffi.Js,
) -> @ffi.Js =
  #| (props, key, onEmit) => {
  #|   const o = { props };
  #|   if (key !== undefined) o.key = key;
  #|   if (onEmit !== undefined) o.onEmit = onEmit;
  #|   return o;
  #| }

///|
extern "js" fn ffi_bound_child_many_opts(
  keys : FixedArray[String],
  props : (String) -> @ffi.Js,
  on_emit : @ffi.Js,
) -> @ffi.Js =
  #| (keys, props, onEmit) => {
  #|   const o = { keys, props };
  #|   if (onEmit !== undefined) o.onEmit = onEmit;
  #|   return o;
  #| }

///|
extern "js" fn ffi_bound_children_to_fn(
  entries : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (entries) => ($) => {
  #|   const rec = {};
  #|   for (let i = 0; i < entries.length; i++) {
  #|     const e = entries[i];
  #|     rec[e.name] = e.eval($.model, $.props);
  #|   }
  #|   return rec;
  #| }

///|
extern "js" fn ffi_place_bound_child(
  h : @ffi.Js,
  name : String,
  fallback : @ffi.Js,
) -> @ffi.Js =
  #| (h, name, fallback) => {
  #|   const placers = h && h.children;
  #|   const fn = placers && placers[name];
  #|   if (typeof fn !== "function") return null;
  #|   return fallback === undefined ? fn() : fn({ fallback });
  #| }

///|
extern "js" fn ffi_place_bound_child_many(
  h : @ffi.Js,
  name : String,
  key : String,
  fallback : @ffi.Js,
) -> @ffi.Js =
  #| (h, name, key, fallback) => {
  #|   const placers = h && h.children;
  #|   const fn = placers && placers[name];
  #|   if (typeof fn !== "function") return null;
  #|   return fallback === undefined ? fn(key) : fn(key, { fallback });
  #| }

///|
/// Pack a slice of `CompChild[Props, Model, Msg, R]` entries into an upstream `children: ($) => ({ ... })` callback.
///
/// - **Extension**: Cross-package serializer for declarative `Component.define({ children })` bindings.
pub fn[Props, Model, Msg, R] CompChild::to_fn_raw(
  children : ArrayView[CompChild[Props, Model, Msg, R]],
) -> UiAny {
  let arr : FixedArray[@ffi.Js] = FixedArray::makei(children.length(), fn(i) {
    @ffi.js(children[i])
  })
  ffi_bound_children_to_fn(arr).cast()
}

///|
/// Widen a requirement-free bound child entry (`NoEnv`) into a parent component requiring `R`.
///
/// - **Extension**: Zero-cost requirement widening (counterpart of `ViewNode::relax`).
pub fn[Props, Model, Msg, R] CompChild::relax(
  self : CompChild[Props, Model, Msg, @Effect.NoEnv],
) -> CompChild[Props, Model, Msg, R] = "%identity"

///|
/// Return the binding slot name (`h.children[name]`) of this `BoundChildSlot`.
///
/// - **Extension**: Slot name accessor on `BoundChildSlot`.
pub fn[Props, Model, Msg, R] BoundChildSlot::name(
  self : BoundChildSlot[Props, Model, Msg, R],
) -> String {
  ffi_bound_child_name(@ffi.js(self))
}

///|
/// Convert this `BoundChildSlot` into a `CompChild` entry for `children=[...]`.
///
/// - **Extension**: Zero-cost declaration projection on `BoundChildSlot`.
pub fn[Props, Model, Msg, R] BoundChildSlot::decl(
  self : BoundChildSlot[Props, Model, Msg, R],
) -> CompChild[Props, Model, Msg, R] = "%identity"

///|
/// Widen a requirement-free `BoundChildSlot` (`NoEnv`) for use inside a parent requiring `R`.
///
/// - **Extension**: Zero-cost requirement widening (counterpart of `ViewNode::relax`).
pub fn[Props, Model, Msg, R] BoundChildSlot::relax(
  self : BoundChildSlot[Props, Model, Msg, @Effect.NoEnv],
) -> BoundChildSlot[Props, Model, Msg, R] = "%identity"

///|
/// Place this bound child in the parent's `view` (`h.children[name](opts?)`).
/// Returns `ViewNode::empty()` when an optional binding (`bind_child_opt`) is currently unbound.
///
/// - **Upstream**: `effect/ui/View.Helper` (`h.children.<name>`)
pub fn[Props, Model, Msg, R] BoundChildSlot::place(
  self : BoundChildSlot[Props, Model, Msg, R],
  h : ViewCtx[Props],
  fallback? : () -> ViewNode[Msg, R],
) -> ViewNode[Msg, R] {
  let fb = match fallback {
    Some(f) => @ffi.js(fn() -> @ffi.Js { @ffi.js(f()) })
    None => @ffi.ffi_undefined()
  }
  let raw = ffi_place_bound_child(@ffi.js(h), self.name(), fb)
  if @ffi.ffi_is_nullish(raw) {
    ViewNode::empty()
  } else {
    ffi_view_to_node(raw).cast()
  }
}

///|
/// Return the binding slot name (`h.children[name]`) of this `BoundChildManySlot`.
///
/// - **Extension**: Slot name accessor on `BoundChildManySlot`.
pub fn[Props, Model, Msg, R] BoundChildManySlot::name(
  self : BoundChildManySlot[Props, Model, Msg, R],
) -> String {
  ffi_bound_child_name(@ffi.js(self))
}

///|
/// Convert this `BoundChildManySlot` into a `CompChild` entry for `children=[...]`.
///
/// - **Extension**: Zero-cost declaration projection on `BoundChildManySlot`.
pub fn[Props, Model, Msg, R] BoundChildManySlot::decl(
  self : BoundChildManySlot[Props, Model, Msg, R],
) -> CompChild[Props, Model, Msg, R] = "%identity"

///|
/// Widen a requirement-free `BoundChildManySlot` (`NoEnv`) for use inside a parent requiring `R`.
///
/// - **Extension**: Zero-cost requirement widening (counterpart of `ViewNode::relax`).
pub fn[Props, Model, Msg, R] BoundChildManySlot::relax(
  self : BoundChildManySlot[Props, Model, Msg, @Effect.NoEnv],
) -> BoundChildManySlot[Props, Model, Msg, R] = "%identity"

///|
/// Place the bound child at `key` in the parent's `view` (`h.children[name](key, opts?)`).
/// Returns `ViewNode::empty()` when `key` is not currently bound in `keys`.
///
/// - **Upstream**: `effect/ui/View.Helper` (`h.children.<name>(key)`)
pub fn[Props, Model, Msg, R] BoundChildManySlot::place(
  self : BoundChildManySlot[Props, Model, Msg, R],
  h : ViewCtx[Props],
  key : String,
  fallback? : () -> ViewNode[Msg, R],
) -> ViewNode[Msg, R] {
  let fb = match fallback {
    Some(f) => @ffi.js(fn() -> @ffi.Js { @ffi.js(f()) })
    None => @ffi.ffi_undefined()
  }
  let raw = ffi_place_bound_child_many(@ffi.js(h), self.name(), key, fb)
  if @ffi.ffi_is_nullish(raw) {
    ViewNode::empty()
  } else {
    ffi_view_to_node(raw).cast()
  }
}

///|
/// Bind a single `UiComp` child to a parent component (`effect/ui/Component.child`).
/// The child lives while the parent lives (changing `key` restarts it) and keeps its state while unplaced.
///
/// - **Upstream**: `effect/ui/Component.child`
pub fn[CProps, CModel, CMsg, R, PProps, PModel, PMsg] UiComp::bind_child(
  self : UiComp[CProps, CModel, CMsg, R],
  name : String,
  props~ : (PModel, PProps) -> CProps,
  key? : (PModel, PProps) -> String,
) -> BoundChildSlot[PProps, PModel, PMsg, R] {
  let comp_js = @ffi.js(self)
  ffi_bound_child_entry(name, fn(m : @ffi.Js, p : @ffi.Js) -> @ffi.Js {
    let model : PModel = m.cast()
    let p_props : PProps = p.cast()
    let c_props = props(model, p_props)
    let k_js = match key {
      Some(kf) => @ffi.js(kf(model, p_props))
      None => @ffi.ffi_undefined()
    }
    ffi_bound_child_raw(
      comp_js,
      ffi_bound_child_opts(@ffi.js(c_props), k_js, @ffi.ffi_undefined()),
    )
  }).cast()
}

///|
/// Bind an optional `UiComp` child to a parent component (`effect/ui/Component.child`).
/// Returning `None` from `props` unbinds and disposes the child; returning `Some(p)` binds or updates it.
///
/// - **Upstream**: `effect/ui/Component.child`
pub fn[CProps, CModel, CMsg, R, PProps, PModel, PMsg] UiComp::bind_child_opt(
  self : UiComp[CProps, CModel, CMsg, R],
  name : String,
  props~ : (PModel, PProps) -> CProps?,
  key? : (PModel, PProps) -> String,
) -> BoundChildSlot[PProps, PModel, PMsg, R] {
  let comp_js = @ffi.js(self)
  ffi_bound_child_entry(name, fn(m : @ffi.Js, p : @ffi.Js) -> @ffi.Js {
    let model : PModel = m.cast()
    let p_props : PProps = p.cast()
    match props(model, p_props) {
      None => @ffi.ffi_undefined()
      Some(c_props) => {
        let k_js = match key {
          Some(kf) => @ffi.js(kf(model, p_props))
          None => @ffi.ffi_undefined()
        }
        ffi_bound_child_raw(
          comp_js,
          ffi_bound_child_opts(@ffi.js(c_props), k_js, @ffi.ffi_undefined()),
        )
      }
    }
  }).cast()
}

///|
/// Bind a keyed collection of `UiComp` children to a parent component (`effect/ui/Component.childMany`).
/// Each key in `keys(model, props)` keeps its own child instance while present; leaving `keys` ends it.
///
/// - **Upstream**: `effect/ui/Component.childMany`
pub fn[CProps, CModel, CMsg, R, PProps, PModel, PMsg] UiComp::bind_child_many(
  self : UiComp[CProps, CModel, CMsg, R],
  name : String,
  keys~ : (PModel, PProps) -> Array[String],
  props~ : (PModel, PProps, String) -> CProps,
) -> BoundChildManySlot[PProps, PModel, PMsg, R] {
  let comp_js = @ffi.js(self)
  ffi_bound_child_entry(name, fn(m : @ffi.Js, p : @ffi.Js) -> @ffi.Js {
    let model : PModel = m.cast()
    let p_props : PProps = p.cast()
    let ks = keys(model, p_props)
    let k_arr = FixedArray::makei(ks.length(), fn(i) { ks[i] })
    ffi_bound_child_many_raw(
      comp_js,
      ffi_bound_child_many_opts(
        k_arr,
        fn(k : String) -> @ffi.Js { @ffi.js(props(model, p_props, k)) },
        @ffi.ffi_undefined(),
      ),
    )
  }).cast()
}

///|
/// Bind a single event-emitting `UiEmitComp` child to a parent component (`effect/ui/Component.child`).
/// Emitted events are unboxed and mapped through `on_emit` into boxed parent messages even while unplaced.
///
/// - **Upstream**: `effect/ui/Component.child`
pub fn[CProps, CModel, CMsg, Ev, R, PProps, PModel, PMsg] UiEmitComp::bind_child(
  self : UiEmitComp[CProps, CModel, CMsg, Ev, R],
  name : String,
  props~ : (PModel, PProps) -> CProps,
  on_emit~ : (Ev) -> PMsg?,
  key? : (PModel, PProps) -> String,
) -> BoundChildSlot[PProps, PModel, PMsg, R] {
  let comp_js = @ffi.js(self)
  let emit_cb = @ffi.js(fn(ev : @ffi.Js) -> @ffi.Js {
    match on_emit(@ffi.ffi_unbox_msg(ev).cast()) {
      Some(msg) => @ffi.box_value(msg)
      None => @ffi.ffi_undefined()
    }
  })
  ffi_bound_child_entry(name, fn(m : @ffi.Js, p : @ffi.Js) -> @ffi.Js {
    let model : PModel = m.cast()
    let p_props : PProps = p.cast()
    let c_props = props(model, p_props)
    let k_js = match key {
      Some(kf) => @ffi.js(kf(model, p_props))
      None => @ffi.ffi_undefined()
    }
    ffi_bound_child_raw(
      comp_js,
      ffi_bound_child_opts(@ffi.js(c_props), k_js, emit_cb),
    )
  }).cast()
}

///|
/// Bind an optional event-emitting `UiEmitComp` child to a parent component (`effect/ui/Component.child`).
/// Returning `None` from `props` unbinds and disposes the child; returning `Some(p)` binds or updates it.
///
/// - **Upstream**: `effect/ui/Component.child`
pub fn[CProps, CModel, CMsg, Ev, R, PProps, PModel, PMsg] UiEmitComp::bind_child_opt(
  self : UiEmitComp[CProps, CModel, CMsg, Ev, R],
  name : String,
  props~ : (PModel, PProps) -> CProps?,
  on_emit~ : (Ev) -> PMsg?,
  key? : (PModel, PProps) -> String,
) -> BoundChildSlot[PProps, PModel, PMsg, R] {
  let comp_js = @ffi.js(self)
  let emit_cb = @ffi.js(fn(ev : @ffi.Js) -> @ffi.Js {
    match on_emit(@ffi.ffi_unbox_msg(ev).cast()) {
      Some(msg) => @ffi.box_value(msg)
      None => @ffi.ffi_undefined()
    }
  })
  ffi_bound_child_entry(name, fn(m : @ffi.Js, p : @ffi.Js) -> @ffi.Js {
    let model : PModel = m.cast()
    let p_props : PProps = p.cast()
    match props(model, p_props) {
      None => @ffi.ffi_undefined()
      Some(c_props) => {
        let k_js = match key {
          Some(kf) => @ffi.js(kf(model, p_props))
          None => @ffi.ffi_undefined()
        }
        ffi_bound_child_raw(
          comp_js,
          ffi_bound_child_opts(@ffi.js(c_props), k_js, emit_cb),
        )
      }
    }
  }).cast()
}

///|
/// Bind a keyed collection of event-emitting `UiEmitComp` children (`effect/ui/Component.childMany`).
/// `on_emit(ev, key)` receives each child's event and key even while that child is unplaced.
///
/// - **Upstream**: `effect/ui/Component.childMany`
pub fn[CProps, CModel, CMsg, Ev, R, PProps, PModel, PMsg] UiEmitComp::bind_child_many(
  self : UiEmitComp[CProps, CModel, CMsg, Ev, R],
  name : String,
  keys~ : (PModel, PProps) -> Array[String],
  props~ : (PModel, PProps, String) -> CProps,
  on_emit~ : (Ev, String) -> PMsg?,
) -> BoundChildManySlot[PProps, PModel, PMsg, R] {
  let comp_js = @ffi.js(self)
  let emit_cb = @ffi.js(fn(ev : @ffi.Js, k : String) -> @ffi.Js {
    match on_emit(@ffi.ffi_unbox_msg(ev).cast(), k) {
      Some(msg) => @ffi.box_value(msg)
      None => @ffi.ffi_undefined()
    }
  })
  ffi_bound_child_entry(name, fn(m : @ffi.Js, p : @ffi.Js) -> @ffi.Js {
    let model : PModel = m.cast()
    let p_props : PProps = p.cast()
    let ks = keys(model, p_props)
    let k_arr = FixedArray::makei(ks.length(), fn(i) { ks[i] })
    ffi_bound_child_many_raw(
      comp_js,
      ffi_bound_child_many_opts(
        k_arr,
        fn(k : String) -> @ffi.Js { @ffi.js(props(model, p_props, k)) },
        emit_cb,
      ),
    )
  }).cast()
}
