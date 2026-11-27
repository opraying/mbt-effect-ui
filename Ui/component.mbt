/// - **Overlay**: higher-order — Strongly-typed Elm-Architecture components (`Component.define(...).make(...)`) with immutable steps and commands.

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
/// Attach a single `IssuedCmd` to this transition step.
///
/// - **Extension**: Single-command ergonomic overload of `UpdateStep::run`.
pub fn[Model, Msg, R] UpdateStep::run_one(
  self : UpdateStep[Model, Msg, R],
  cmd : IssuedCmd[Msg, R],
) -> UpdateStep[Model, Msg, R] {
  let arr : FixedArray[@ffi.Js] = [@ffi.js(cmd)]
  ffi_step_run(@ffi.js(self), arr).cast()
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
extern "js" fn ffi_step_run(
  ctx : @ffi.Js,
  commands : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (ctx, cmds) => ctx.run(...cmds)

///|
#module("effect/SchemaRepresentation")
extern "js" fn ffi_comp_schema_from_repr(
  doc : @ffi.Js,
  rev : @ffi.Js,
) -> @ffi.Js = "fromRepresentation"

///|
extern "js" fn ffi_comp_any_doc() -> @ffi.Js =
  #| () => ({ representation: { _tag: "Any", checks: [] }, references: {} })

///|
extern "js" fn ffi_comp_revivers() -> @ffi.Js =
  #| () => ({ revivers: [] })

///|
fn ffi_comp_schema_any() -> @ffi.Js {
  ffi_comp_schema_from_repr(ffi_comp_any_doc(), ffi_comp_revivers())
}

///|
#module("@effect/ui/Component")
extern "js" fn ffi_component_provide(
  comp : @ffi.Js,
  layer : @ffi.Js,
) -> @ffi.Js = "provide"

///|
extern "js" fn ffi_component_def_opts(
  name : String,
  any_schema : @ffi.Js,
  elements : @ffi.Js,
) -> @ffi.Js =
  #| (name, anySchema, elements) => {
  #|   const defOpts = { name, props: anySchema, model: anySchema, message: anySchema };
  #|   if (elements !== undefined) defOpts.elements = elements;
  #|   return defOpts;
  #| }

///|
#module("@effect/ui/Component")
extern "js" fn ffi_component_define(opts : @ffi.Js) -> @ffi.Js = "define"

///|
extern "js" fn ffi_component_make(
  comp_def : @ffi.Js,
  init_fn : (@ffi.Js) -> @ffi.Js,
  update_fn : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  view_fn : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  subs_fn : @ffi.Js,
) -> @ffi.Js =
  #| (compDef, initFn, updateFn, viewFn, subsFn) => {
  #|   const makeOpts = { init: initFn, update: updateFn, view: viewFn };
  #|   if (subsFn !== undefined) makeOpts.subscriptions = subsFn;
  #|   return compDef.make(makeOpts);
  #| }

///|
/// Build a strongly-typed Elm-Architecture UI component (`Component.define(...).make(...)`).
///
/// - **Extension**: Typed Elm-Architecture component builder over `@effect/ui/Component.define`.
pub fn[Props, Model, Msg, R] UiComp::make(
  name : String,
  init~ : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R],
  update~ : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[Model, Msg, R],
  view~ : (ViewCtx[Props], Model) -> ViewNode[Msg, R],
  subscriptions? : (Model, Props) -> Array[SubItem[Msg, R]],
) -> UiComp[Props, Model, Msg, R] {
  let wrapped_init = fn(ctx : @ffi.Js) -> @ffi.Js { @ffi.js(init(ctx.cast())) }
  let wrapped_update = fn(ctx : @ffi.Js, msg : @ffi.Js) -> @ffi.Js {
    @ffi.js(update(ctx.cast(), msg.cast()))
  }
  let wrapped_view = fn(h : @ffi.Js, model : @ffi.Js) -> @ffi.Js {
    @ffi.js(view(h.cast(), model.cast()))
  }
  let wrapped_subs = match subscriptions {
    Some(sfn) =>
      ffi_wrap_subs_fn(fn(
        model : @ffi.Js,
        props : @ffi.Js,
      ) -> FixedArray[@ffi.Js] {
        let arr = sfn(model.cast(), props.cast())
        FixedArray::makei(arr.length(), fn(i) { @ffi.js(arr[i]) })
      })
    None => @ffi.ffi_undefined()
  }
  let comp_def = ffi_component_define(
    ffi_component_def_opts(name, ffi_comp_schema_any(), @ffi.ffi_undefined()),
  )
  ffi_component_make(
    comp_def, wrapped_init, wrapped_update, wrapped_view, wrapped_subs,
  ).cast()
}

///|
extern "js" fn ffi_wrap_subs_fn(
  f : (@ffi.Js, @ffi.Js) -> FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (f) => ({ model, props }) => f(model, props)

///|
/// Satisfy a component's required services with a Layer (`Component.provide`).
///
/// - **Extension**: Typed capability discharge wrapper over `@effect/ui/Component.provide`.
pub fn[Props, Model, Msg, ROut, RRemain, RIn] UiComp::provide(
  self : UiComp[Props, Model, Msg, ROut],
  layer : @Effect.Layer[ROut, Error, RIn],
) -> UiComp[Props, Model, Msg, RRemain] {
  ffi_component_provide(@ffi.js(self), @ffi.js(layer)).cast()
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
