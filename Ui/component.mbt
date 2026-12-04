/// - **Overlay**: higher-order — Strongly-typed Elm-Architecture components (`Component.define(...).make(...)`) with immutable steps and commands.

///|
/// Type-erased encoded wrapper for heterogeneous `@Schema.Schema[T, Enc]` codecs (`Props`, `Model`, `Msg`, `Ev`).
#external
pub type AnySchema[T]

///|
/// Wrap any `@Schema.Schema[T, Enc]` regardless of its wire encoding `Enc` into `AnySchema[T]`.
///
/// - **Extension**: Zero-cost schema wrapper for heterogeneous MoonBit UI component codecs.
pub fn[T, Enc] AnySchema::from(schema : @Schema.Schema[T, Enc]) -> AnySchema[T] = "%identity"

///|
/// Derive a JSON-backed Effect `Schema[T, @Schema.Unknown]` from MoonBit `ToJson + @json.FromJson`.
/// Validates incoming JSON during decode and converts JSON-encodeable MoonBit ADTs/structs cleanly across SSR/hydration boundaries.
///
/// - **Extension**: Native MoonBit JSON trait bridge to `effect/Schema`.
pub fn[T : @json.FromJson + ToJson] schema_from_json() -> @Schema.Schema[
  T,
  @Schema.Unknown,
] {
  // Single-pass decode: `from_json` runs exactly once per value and its failure becomes a
  // `SchemaError` issue on the Effect error channel (no double parse, no `abort`).
  @Schema.json().transform_decode_try(
    fn(j) raise @Schema.SchemaError {
      @json.from_json(j) catch {
        err => raise @Schema.SchemaError(message=err.to_string())
      }
    },
    fn(v) { ToJson::to_json(v) },
  )
}

///|
/// A compiled UI component with props `Props`, state `Model`, messages `Msg`, emitted events `Ev`, and required services `R`.
#external
pub type UiEmitComp[Props, Model, Msg, Ev, R]

///|
/// Initialization context passed to an event-emitting component's `init` callback.
#external
pub type EmitInitCtx[Props, Model, Msg, Ev, R]

///|
/// Update context passed to an event-emitting component's `update` callback.
#external
pub type EmitUpdateCtx[Props, Model, Msg, Ev, R]

///|
/// Immutable state transition result for an event-emitting component.
#external
pub type EmitStep[Model, Msg, Ev, R]

///|
/// A compiled UI component with props `Props`, state `Model`, messages `Msg`, and required services `R`.
#external
pub type UiComp[Props, Model, Msg, R]

///|
/// Immutable state transition result returned by `init` or `update`.
#external
pub type UpdateStep[Model, Msg, R]

///|
/// Initialization context passed to `Component`'s `init` callback.
#external
pub type InitCtx[Props, Model, Msg, R]

///|
/// Update context (`$`) passed to `Component`'s `update` callback.
#external
pub type UpdateCtx[Props, Model, Msg, R]

///|
/// Read the initial props inside `init`.
///
/// - **Extension**: Typed accessor for `init($.props)`.
pub fn[Props, Model, Msg, R] InitCtx::props(
  self : InitCtx[Props, Model, Msg, R],
) -> Props {
  ffi_ctx_props(@ffi.js(self)).cast()
}

///|
/// Produce an initial `UpdateStep` carrying `model`.
///
/// - **Extension**: Typed builder for `$.set(model)` in `init`.
pub fn[Props, Model, Msg, R] InitCtx::set(
  self : InitCtx[Props, Model, Msg, R],
  model : Model,
) -> UpdateStep[Model, Msg, R] {
  ffi_init_set(@ffi.js(self), @ffi.js(model)).cast()
}

///|
/// Read the current `model` inside `update`.
///
/// - **Extension**: Typed accessor for `$.model`.
pub fn[Props, Model, Msg, R] UpdateCtx::model(
  self : UpdateCtx[Props, Model, Msg, R],
) -> Model {
  ffi_ctx_model(@ffi.js(self)).cast()
}

///|
/// Read the current `props` inside `update`.
///
/// - **Extension**: Typed accessor for `$.props`.
pub fn[Props, Model, Msg, R] UpdateCtx::props(
  self : UpdateCtx[Props, Model, Msg, R],
) -> Props {
  ffi_ctx_props(@ffi.js(self)).cast()
}

///|
/// Read a declarative component query's current `@Atom.AsyncResult[A, E]` inside `update` (`$.queries[name]`).
///
/// - **Extension**: Typed accessor for `@effect/ui` `$.queries[name]` returning `@Atom.AsyncResult[A, E]`.
pub fn[Props, Model, Msg, R, A, E] UpdateCtx::query_result(
  self : UpdateCtx[Props, Model, Msg, R],
  name : String,
) -> @Atom.AsyncResult[A, E] {
  ffi_read_ctx_query(@ffi.js(self), name, initial_async_result()).cast()
}

///|
/// Transition to a new `Model` without issuing any Commands.
///
/// - **Extension**: Typed builder for `$.set(model)` in `update`.
pub fn[Props, Model, Msg, R] UpdateCtx::set(
  self : UpdateCtx[Props, Model, Msg, R],
  model : Model,
) -> UpdateStep[Model, Msg, R] {
  ffi_update_set(@ffi.js(self), @ffi.js(model)).cast()
}

///|
/// Keep the current `Model` unchanged and schedule one or more Commands.
///
/// - **Extension**: Typed builder for `$.run(...commands)`.
pub fn[Props, Model, Msg, R] UpdateCtx::run(
  self : UpdateCtx[Props, Model, Msg, R],
  commands : ArrayView[IssuedCmd[Msg, R]],
) -> UpdateStep[Model, Msg, R] {
  let arr : FixedArray[@ffi.Js] = FixedArray::makei(commands.length(), fn(i) {
    @ffi.js(commands[i])
  })
  ffi_step_run(@ffi.js(self), arr).cast()
}

///|
/// Replace the `Model` on an existing `UpdateStep`.
///
/// - **Extension**: Chained `.set(model)` helper on `UpdateStep`.
pub fn[Model, Msg, R] UpdateStep::set(
  self : UpdateStep[Model, Msg, R],
  model : Model,
) -> UpdateStep[Model, Msg, R] {
  ffi_update_set(@ffi.js(self), @ffi.js(model)).cast()
}

///|
/// Attach one or more `IssuedCmd`s to run after this state transition commits.
///
/// - **Extension**: Chained `.run(...commands)` helper on `UpdateStep`.
pub fn[Model, Msg, R] UpdateStep::run(
  self : UpdateStep[Model, Msg, R],
  commands : ArrayView[IssuedCmd[Msg, R]],
) -> UpdateStep[Model, Msg, R] {
  let arr : FixedArray[@ffi.Js] = FixedArray::makei(commands.length(), fn(i) {
    @ffi.js(commands[i])
  })
  ffi_step_run(@ffi.js(self), arr).cast()
}

///|
/// Attach a single `IssuedCmd` to this transition step without allocating a command array.
///
/// - **Extension**: Zero-array-allocation single-command overload of `UpdateStep::run`.
pub fn[Model, Msg, R] UpdateStep::run_one(
  self : UpdateStep[Model, Msg, R],
  cmd : IssuedCmd[Msg, R],
) -> UpdateStep[Model, Msg, R] {
  ffi_step_run1(@ffi.js(self), @ffi.js(cmd)).cast()
}

///|
/// Keep the current `Model` unchanged and run a single Command without array allocation.
///
/// - **Extension**: Zero-array-allocation single-command helper on `UpdateCtx`.
pub fn[Props, Model, Msg, R] UpdateCtx::run_one(
  self : UpdateCtx[Props, Model, Msg, R],
  cmd : IssuedCmd[Msg, R],
) -> UpdateStep[Model, Msg, R] {
  ffi_step_run1(@ffi.js(self), @ffi.js(cmd)).cast()
}

///|
/// Read initial props inside `EmitInitCtx`.
///
/// - **Extension**: Typed accessor for `emit-comp init($.props)`.
pub fn[Props, Model, Msg, Ev, R] EmitInitCtx::props(
  self : EmitInitCtx[Props, Model, Msg, Ev, R],
) -> Props {
  ffi_ctx_props(@ffi.js(self)).cast()
}

///|
/// Produce an initial `EmitStep` carrying `model`.
///
/// - **Extension**: Typed builder for `emit-comp $.set(model)`.
pub fn[Props, Model, Msg, Ev, R] EmitInitCtx::set(
  self : EmitInitCtx[Props, Model, Msg, Ev, R],
  model : Model,
) -> EmitStep[Model, Msg, Ev, R] {
  ffi_init_set(@ffi.js(self), @ffi.js(model)).cast()
}

///|
/// Read current `model` inside `EmitUpdateCtx`.
///
/// - **Extension**: Typed accessor for `emit-comp $.model`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::model(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
) -> Model {
  ffi_ctx_model(@ffi.js(self)).cast()
}

///|
/// Read current `props` inside `EmitUpdateCtx`.
///
/// - **Extension**: Typed accessor for `emit-comp $.props`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::props(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
) -> Props {
  ffi_ctx_props(@ffi.js(self)).cast()
}

///|
/// Read a declarative component query's current `@Atom.AsyncResult[A, E]` inside `EmitUpdateCtx` (`$.queries[name]`).
///
/// - **Extension**: Typed accessor for `@effect/ui` `$.queries[name]` returning `@Atom.AsyncResult[A, E]`.
pub fn[Props, Model, Msg, Ev, R, A, E] EmitUpdateCtx::query_result(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  name : String,
) -> @Atom.AsyncResult[A, E] {
  ffi_read_ctx_query(@ffi.js(self), name, initial_async_result()).cast()
}

///|
/// Transition to a new `Model` inside an event-emitting component.
///
/// - **Extension**: Typed `$.set(model)` helper on `EmitUpdateCtx`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::set(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  model : Model,
) -> EmitStep[Model, Msg, Ev, R] {
  ffi_update_set(@ffi.js(self), @ffi.js(model)).cast()
}

///|
/// Emit an event `ev` to the enclosing parent component.
///
/// - **Extension**: Parent-child event emission on `EmitStep`.
pub fn[Model, Msg, Ev, R] EmitStep::emit(
  self : EmitStep[Model, Msg, Ev, R],
  ev : Ev,
) -> EmitStep[Model, Msg, Ev, R] {
  ffi_step_emit(@ffi.js(self), @ffi.box_value(ev)).cast()
}

///|
/// Attach a single `IssuedCmd` to an `EmitStep` without array allocation.
///
/// - **Extension**: Zero-array-allocation command runner on `EmitStep`.
pub fn[Model, Msg, Ev, R] EmitStep::run_one(
  self : EmitStep[Model, Msg, Ev, R],
  cmd : IssuedCmd[Msg, R],
) -> EmitStep[Model, Msg, Ev, R] {
  ffi_step_run1(@ffi.js(self), @ffi.js(cmd)).cast()
}

///|
/// Emit an event `ev` directly from `EmitUpdateCtx` without changing `Model`.
///
/// - **Extension**: Direct event emission on `EmitUpdateCtx`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::emit(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  ev : Ev,
) -> EmitStep[Model, Msg, Ev, R] {
  ffi_step_emit(@ffi.js(self), @ffi.box_value(ev)).cast()
}

///|
extern "js" fn ffi_ctx_props(ctx : @ffi.Js) -> @ffi.Js =
  #| (ctx) => ctx.props

///|
extern "js" fn ffi_ctx_model(ctx : @ffi.Js) -> @ffi.Js =
  #| (ctx) => ctx.model

///|
extern "js" fn ffi_init_set(ctx : @ffi.Js, model : @ffi.Js) -> @ffi.Js =
  #| (ctx, model) => ctx.set(model)

///|
extern "js" fn ffi_update_set(ctx : @ffi.Js, model : @ffi.Js) -> @ffi.Js =
  #| (ctx, model) => ctx.set(model)

///|
extern "js" fn ffi_step_run1(ctx : @ffi.Js, cmd : @ffi.Js) -> @ffi.Js =
  #| (ctx, cmd) => ctx.run(cmd)

///|
extern "js" fn ffi_step_emit(ctx : @ffi.Js, ev : @ffi.Js) -> @ffi.Js =
  #| (ctx, ev) => ctx.emit(ev)

///|
extern "js" fn ffi_step_run(
  ctx : @ffi.Js,
  commands : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (ctx, cmds) => ctx.run(...cmds)

///|
#module("effect/ui/Component")
extern "js" fn ffi_component_provide(
  comp : @ffi.Js,
  layer : @ffi.Js,
) -> @ffi.Js = "provide"

///|
#module("effect/ui/Component")
extern "js" fn ffi_component_define(opts : @ffi.Js) -> @ffi.Js = "define"

///|
/// Build a strongly-typed Elm-Architecture UI component (`Component.define(...).make(...)`).
/// Optionally accepts `@Schema` codecs via `AnySchema::from(...)` for typed SSR serialization, DevTools replay, and Story fuzzing.
///
/// - **Extension**: Typed Elm-Architecture component builder over `@effect/ui/Component.define`.
pub fn[Props, Model, Msg, R] UiComp::make(
  name : String,
  init~ : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R],
  update~ : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[Model, Msg, R],
  view~ : (ViewCtx[Props], Model) -> ViewNode[Msg, R],
  subscriptions? : (Model, Props) -> Array[SubItem[Msg, R]],
  queries? : ArrayView[CompQuery[Props, Model]],
  reads? : ArrayView[CompRead[Props, Model]],
  children? : ArrayView[CompChild[Props, Model, Msg, R]],
  props_schema? : AnySchema[Props],
  model_schema? : AnySchema[Model],
  msg_schema? : AnySchema[Msg],
) -> UiComp[Props, Model, Msg, R] {
  let qs = match queries {
    Some(list) => @ffi.js(CompQuery::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let rds = match reads {
    Some(list) => @ffi.js(CompRead::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let ch = match children {
    Some(list) => @ffi.js(CompChild::to_fn_raw(list))
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_component_define(
    @ffi.ffi_component_def_attach_ext(
      @ffi.ffi_component_def_opts(
        name,
        @ffi.ffi_props_schema_or_data(props_schema),
        @ffi.ffi_model_schema_or_unshipped(model_schema),
        @ffi.ffi_schema_or_any(msg_schema),
        @ffi.ffi_undefined(),
        @ffi.ffi_undefined(),
        qs,
      ),
      rds,
      ch,
    ),
  )
  @ffi.ffi_component_make(
    comp_def,
    @ffi.ffi_component_make_opts(init, update, view, subscriptions),
  ).cast()
}

///|
/// Build an event-emitting child UI component (`UiEmitComp`) that parents mount via `ViewCtx::child_on`.
///
/// - **Extension**: Typed Elm-Architecture component with emitted `Events` over `@effect/ui/Component.define`.
pub fn[Props, Model, Msg, Ev, R] UiEmitComp::make(
  name : String,
  init~ : (EmitInitCtx[Props, Model, Msg, Ev, R]) -> EmitStep[Model, Msg, Ev, R],
  update~ : (EmitUpdateCtx[Props, Model, Msg, Ev, R], Msg) -> EmitStep[
    Model,
    Msg,
    Ev,
    R,
  ],
  view~ : (ViewCtx[Props], Model) -> ViewNode[Msg, R],
  subscriptions? : (Model, Props) -> Array[SubItem[Msg, R]],
  queries? : ArrayView[CompQuery[Props, Model]],
  reads? : ArrayView[CompRead[Props, Model]],
  children? : ArrayView[CompChild[Props, Model, Msg, R]],
  props_schema? : AnySchema[Props],
  model_schema? : AnySchema[Model],
  msg_schema? : AnySchema[Msg],
  events_schema? : AnySchema[Ev],
) -> UiEmitComp[Props, Model, Msg, Ev, R] {
  let qs = match queries {
    Some(list) => @ffi.js(CompQuery::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let rds = match reads {
    Some(list) => @ffi.js(CompRead::to_record_raw(list))
    None => @ffi.ffi_undefined()
  }
  let ch = match children {
    Some(list) => @ffi.js(CompChild::to_fn_raw(list))
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_component_define(
    @ffi.ffi_component_def_attach_ext(
      @ffi.ffi_component_def_opts(
        name,
        @ffi.ffi_props_schema_or_data(props_schema),
        @ffi.ffi_model_schema_or_unshipped(model_schema),
        @ffi.ffi_schema_or_any(msg_schema),
        @ffi.ffi_schema_or_any(events_schema),
        @ffi.ffi_undefined(),
        qs,
      ),
      rds,
      ch,
    ),
  )
  @ffi.ffi_component_make(
    comp_def,
    @ffi.ffi_component_make_opts(init, update, view, subscriptions),
  ).cast()
}

///|
/// Mount a child `UiComp` inside a parent `ViewCtx`, propagating child requirements `RC`.
///
/// - **Extension**: Typed child component composition over `@effect/ui/Component` invocation.
pub fn[PProps, CProps, CModel, CMsg, RC, Msg] ViewCtx::child(
  self : ViewCtx[PProps],
  comp : UiComp[CProps, CModel, CMsg, RC],
  props : CProps,
  key? : String,
) -> ViewNode[Msg, RC] {
  ffi_view_to_node(
    ffi_invoke_child_comp(
      @ffi.js(comp),
      @ffi.js(self),
      @ffi.js(props),
      match key {
        Some(k) => @ffi.js(k)
        None => @ffi.ffi_undefined()
      },
      @ffi.ffi_undefined(),
    ),
  ).cast()
}

///|
/// Mount an event-emitting child `UiEmitComp` inside a parent `ViewCtx`, mapping child events into parent `Msg?`.
///
/// - **Extension**: Typed parent-child component composition with event mapping.
pub fn[PProps, CProps, CModel, CMsg, Ev, RC, Msg] ViewCtx::child_on(
  self : ViewCtx[PProps],
  comp : UiEmitComp[CProps, CModel, CMsg, Ev, RC],
  props : CProps,
  on_emit~ : (Ev) -> Msg?,
  key? : String,
) -> ViewNode[Msg, RC] {
  let cb = fn(ev : @ffi.Js) -> @ffi.Js {
    match on_emit(@ffi.ffi_unbox_msg(ev).cast()) {
      Some(m) => @ffi.ffi_box_msg(@ffi.js(m))
      None => @ffi.ffi_undefined()
    }
  }
  ffi_view_to_node(
    ffi_invoke_child_comp(
      @ffi.js(comp),
      @ffi.js(self),
      @ffi.js(props),
      match key {
        Some(k) => @ffi.js(k)
        None => @ffi.ffi_undefined()
      },
      @ffi.js(cb),
    ),
  ).cast()
}

///|
extern "js" fn ffi_invoke_child_comp(
  comp : @ffi.Js,
  h : @ffi.Js,
  props : @ffi.Js,
  key : @ffi.Js,
  on_emit : @ffi.Js,
) -> @ffi.Js =
  #| (comp, h, props, key, onEmit) => {
  #|   const opts = { props };
  #|   if (key !== undefined) opts.key = key;
  #|   if (onEmit !== undefined) opts.onEmit = onEmit;
  #|   return comp(h, opts);
  #| }

///|
/// Satisfy an event-emitting component's required services with a Layer.
///
/// - **Extension**: Typed capability discharge wrapper over `@effect/ui/Component.provide`.
pub fn[Props, Model, Msg, Ev, R, RIn] UiEmitComp::provide(
  self : UiEmitComp[Props, Model, Msg, Ev, R],
  layer : @Effect.Layer[R, Error, RIn],
) -> UiEmitComp[Props, Model, Msg, Ev, RIn] {
  ffi_component_provide(@ffi.js(self), @ffi.js(layer)).cast()
}

///|
/// Satisfy part of an event-emitting component's requirements (see `UiComp::provide_some`).
///
/// - **Extension**: Partial capability discharge over `@effect/ui/Component.provide`.
pub fn[Props, Model, Msg, Ev, R, P, R2] UiEmitComp::provide_some(
  self : UiEmitComp[Props, Model, Msg, Ev, R],
  layer : @Effect.Layer[P, Error, R2],
  proof : (R2, P) -> R,
) -> UiEmitComp[Props, Model, Msg, Ev, R2] {
  ignore(proof)
  ffi_component_provide(@ffi.js(self), @ffi.js(layer)).cast()
}

///|
/// Satisfy one declarative `BoundQuery` dependency on an event-emitting component.
///
/// - **Extension**: Typed query Layer provision helper over `@effect/ui/Component.provide`.
pub fn[Props, Model, Msg, Ev, R, Args, A, E] UiEmitComp::provide_query(
  self : UiEmitComp[Props, Model, Msg, Ev, R],
  query : BoundQuery[Args, A, E],
) -> UiEmitComp[Props, Model, Msg, Ev, R] {
  ffi_component_provide(@ffi.js(self), @ffi.js(query.to_layer())).cast()
}

///|
/// Convert a typed `UiEmitComp` into a raw `Members` handle.
///
/// - **Extension**: Zero-cost bridge to generated component APIs.
pub fn[Props, Model, Msg, Ev, R] UiEmitComp::to_raw(
  self : UiEmitComp[Props, Model, Msg, Ev, R],
) -> Members = "%identity"

///|
/// Satisfy all of a component's required services `R` with a Layer (`Component.provide`).
/// The component then requires only what the Layer itself needs (`RIn`).
///
/// - **Extension**: Typed capability discharge wrapper over `@effect/ui/Component.provide`
///   (mirrors `Effect::provide_layer`).
pub fn[Props, Model, Msg, R, RIn] UiComp::provide(
  self : UiComp[Props, Model, Msg, R],
  layer : @Effect.Layer[R, Error, RIn],
) -> UiComp[Props, Model, Msg, RIn] {
  ffi_component_provide(@ffi.js(self), @ffi.js(layer)).cast()
}

///|
/// Satisfy part of a component's requirements: `proof` shows that the remaining requirements
/// `R2` together with the Layer's output `P` cover everything the component needs (`R`).
/// `proof` is never called; it only has to type-check.
///
/// - **Extension**: Partial capability discharge over `@effect/ui/Component.provide`
///   (mirrors `Effect::provide_layer_some`).
pub fn[Props, Model, Msg, R, P, R2] UiComp::provide_some(
  self : UiComp[Props, Model, Msg, R],
  layer : @Effect.Layer[P, Error, R2],
  proof : (R2, P) -> R,
) -> UiComp[Props, Model, Msg, R2] {
  ignore(proof)
  ffi_component_provide(@ffi.js(self), @ffi.js(layer)).cast()
}

///|
/// Satisfy one declarative `BoundQuery` dependency on this component (`Component.provide(comp, query.to_layer())`).
///
/// - **Extension**: Typed query Layer provision helper over `@effect/ui/Component.provide`.
pub fn[Props, Model, Msg, R, Args, A, E] UiComp::provide_query(
  self : UiComp[Props, Model, Msg, R],
  query : BoundQuery[Args, A, E],
) -> UiComp[Props, Model, Msg, R] {
  ffi_component_provide(@ffi.js(self), @ffi.js(query.to_layer())).cast()
}

///|
/// Convert a typed `UiComp` into the generated `Members` handle.
///
/// - **Extension**: Zero-cost bridge to generated component APIs (`TestHost`, `Story`, `HtmlServer`, etc.).
pub fn[Props, Model, Msg, R] UiComp::to_raw(
  self : UiComp[Props, Model, Msg, R],
) -> Members = "%identity"

///|
/// Wrap a generated `Members` handle into a typed `UiComp`.
///
/// - **Extension**: Zero-cost bridge from generated components (`UiKit`, etc.).
pub fn[Props, Model, Msg, R] UiComp::from_raw(
  raw : Members,
) -> UiComp[Props, Model, Msg, R] = "%identity"

///|
/// Host-neutral component logic without a view (`effect/ui/Component.Definition.logic` `#713`).
/// Test directly with `to_comp()` in `Story`, or attach any host view (`UiHtml` or `UiOpenTui`) via `with_view`.
pub struct CompLogic[Props, Model, Msg, R] {
  priv name : String
  priv init : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R]
  priv update : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[
    Model,
    Msg,
    R,
  ]
  priv subscriptions : ((Model, Props) -> Array[SubItem[Msg, R]])?
  priv queries : Array[CompQuery[Props, Model]]?
  priv reads : Array[CompRead[Props, Model]]?
  priv children : Array[CompChild[Props, Model, Msg, R]]?
  priv props_schema : AnySchema[Props]?
  priv model_schema : AnySchema[Model]?
  priv msg_schema : AnySchema[Msg]?
}

///|
/// Define host-neutral component logic (`CompLogic`) reusable across Web and OpenTUI hosts.
///
/// - **Extension**: Host-neutral component logic builder mirroring `effect/ui/Component.Definition.logic`.
pub fn[Props, Model, Msg, R] CompLogic::make(
  name : String,
  init~ : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R],
  update~ : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[Model, Msg, R],
  subscriptions? : (Model, Props) -> Array[SubItem[Msg, R]],
  queries? : ArrayView[CompQuery[Props, Model]],
  reads? : ArrayView[CompRead[Props, Model]],
  children? : ArrayView[CompChild[Props, Model, Msg, R]],
  props_schema? : AnySchema[Props],
  model_schema? : AnySchema[Model],
  msg_schema? : AnySchema[Msg],
) -> CompLogic[Props, Model, Msg, R] {
  {
    name,
    init,
    update,
    subscriptions,
    queries: queries.map(fn(xs) { xs.to_owned() }),
    reads: reads.map(fn(xs) { xs.to_owned() }),
    children: children.map(fn(xs) { xs.to_owned() }),
    props_schema,
    model_schema,
    msg_schema,
  }
}

///|
/// Attach a host-specific `view` function to this `CompLogic`, producing a mountable `UiComp`.
///
/// - **Extension**: View-attachment helper on `CompLogic`.
pub fn[Props, Model, Msg, R] CompLogic::with_view(
  self : CompLogic[Props, Model, Msg, R],
  view : (ViewCtx[Props], Model) -> ViewNode[Msg, R],
) -> UiComp[Props, Model, Msg, R] {
  UiComp::make(
    self.name,
    init=self.init,
    update=self.update,
    view~,
    subscriptions?=self.subscriptions,
    queries?=self.queries.map(fn(xs) { xs[:] }),
    reads?=self.reads.map(fn(xs) { xs[:] }),
    children?=self.children.map(fn(xs) { xs[:] }),
    props_schema?=self.props_schema,
    model_schema?=self.model_schema,
    msg_schema?=self.msg_schema,
  )
}

///|
/// Convert this `CompLogic` into a headless `UiComp` with an empty view (ideal for `Story` testing).
///
/// - **Extension**: Headless `Story`-testable component materializer on `CompLogic`.
pub fn[Props, Model, Msg, R] CompLogic::to_comp(
  self : CompLogic[Props, Model, Msg, R],
) -> UiComp[Props, Model, Msg, R] {
  self.with_view(fn(_h, _m) { ViewNode::empty() })
}
