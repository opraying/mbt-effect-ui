/// - **Overlay**: builder-values — Strongly-typed view AST nodes, element builders, and DOM event payloads over @effect/ui/View.

///|
/// A typed view node emitting messages of type `Msg` with child requirements `R`.
#external
pub type ViewNode[Msg, R]

///|
/// A fluent element builder producing a `ViewNode[Msg, R]`.
#external
pub type ViewBuilder[Msg, R]

///|
/// View helper context (`h`) passed to a component's `view` callback.
#external
pub type ViewCtx[Props]

///|
/// Host-neutral event payload delivered to DOM/host event handlers.
#external
pub type DomEventPayload

///|
/// Typed handle to a rendered element slot (`Renderer.Ref<N>`).
#external
pub type ElemRef[N]

///|
/// Create an element reference slot (`Renderer.ref(name)`).
///
/// - **Extension**: Typed `Renderer.Ref` constructor wrapping `@effect/ui/Renderer.ref`.
pub fn[N] elem_ref(name : String) -> ElemRef[N] {
  ffi_renderer_ref_make(name).cast()
}

///|
#module("effect/ui/Renderer")
extern "js" fn ffi_renderer_ref_make(name : String) -> @ffi.Js = "ref"

///|
/// Key an element reference for repeated list items (`ref.at(key)`).
///
/// - **Extension**: Keyed child `ElemRef` helper.
pub fn[N] ElemRef::at(self : ElemRef[N], key : String) -> ElemRef[N] {
  ffi_elem_ref_at(@ffi.js(self), key).cast()
}

///|
extern "js" fn ffi_elem_ref_at(r : @ffi.Js, key : String) -> @ffi.Js =
  #| (r, k) => r.at(k)

///|
/// Attach an `ElemRef[N]` to the rendered element (`b.ref(r)`).
///
/// - **Extension**: Fluent ref binding on `ViewBuilder`.
pub fn[Msg, R, N] ViewBuilder::ref_(
  self : ViewBuilder[Msg, R],
  target : ElemRef[N],
) -> ViewBuilder[Msg, R] {
  ffi_builder_ref(@ffi.js(self), @ffi.js(target)).cast()
}

///|
extern "js" fn ffi_builder_ref(b : @ffi.Js, r : @ffi.Js) -> @ffi.Js =
  #| (b, r) => b.ref(r)

///|
/// Construct an empty text node.
///
/// - **Extension**: Typed Elm-Architecture view text node helper wrapping `@effect/ui/View.text`.
pub fn[Msg, R] ViewNode::empty() -> ViewNode[Msg, R] {
  ffi_view_text("")
}

///|
/// Construct a text view node.
///
/// - **Extension**: Typed Elm-Architecture view text node helper wrapping `@effect/ui/View.text`.
pub fn[Msg, R] ViewNode::text(content : String) -> ViewNode[Msg, R] {
  ffi_view_text(content)
}

///|
#module("effect/ui/View")
extern "js" fn ffi_view_text_raw(content : String) -> @ffi.Js = "text"

///|
fn[Msg, R] ffi_view_text(content : String) -> ViewNode[Msg, R] {
  ffi_view_text_raw(content).cast()
}

///|
/// Wrap an untyped generated `Node` as a typed `ViewNode[Msg, R]`.
///
/// - **Extension**: Zero-cost typed bridge from generated `View.Node`.
pub fn[Msg, R] ViewNode::from_raw(node : Node) -> ViewNode[Msg, R] = "%identity"

///|
/// Unwrap a typed `ViewNode[Msg, R]` into a generated `Node`.
///
/// - **Extension**: Zero-cost bridge to generated `@effect/ui` APIs.
pub fn[Msg, R] ViewNode::to_raw(self : ViewNode[Msg, R]) -> Node = "%identity"

///|
/// Extract concatenated text content from a `ViewNode[Msg, R]`.
///
/// - **Extension**: Typed `ViewNode` text extractor wrapping `@effect/ui/View.textOf`.
pub fn[Msg, R] ViewNode::text_of(self : ViewNode[Msg, R]) -> String {
  ffi_view_text_of(@ffi.js(self))
}

///|
#module("effect/ui/View")
extern "js" fn ffi_view_text_of(node : @ffi.Js) -> String = "textOf"

///|
/// Create a standalone `ViewCtx` with the given props.
///
/// - **Extension**: Typed `ViewCtx` helper over `@effect/ui/View.makeHelper`.
pub fn[Props] ViewCtx::make(props : Props) -> ViewCtx[Props] {
  ffi_view_make_helper(@ffi.js(props)).cast()
}

///|
#module("effect/ui/View")
extern "js" fn ffi_view_make_helper(props : @ffi.Js) -> @ffi.Js = "makeHelper"

///|
/// Read the current component props from `ViewCtx`.
///
/// - **Extension**: Typed accessor for `h.props`.
pub fn[Props] ViewCtx::props(self : ViewCtx[Props]) -> Props {
  ffi_helper_props(@ffi.js(self)).cast()
}

///|
extern "js" fn ffi_helper_props(h : @ffi.Js) -> @ffi.Js =
  #| (h) => h.props

///|
/// Build a text node inside `ViewCtx`.
///
/// - **Extension**: Typed Elm-Architecture view text node helper wrapping `@effect/ui/View.text`.
pub fn[Props, Msg, R] ViewCtx::text(
  self : ViewCtx[Props],
  value : String,
) -> ViewNode[Msg, R] {
  ignore(self)
  ViewNode::text(value)
}

///|
/// Start building an element of the given tag name (e.g. `"div"`, `"button"`).
///
/// - **Extension**: Typed `ViewBuilder` constructor over `@effect/ui/View.ElementBuilder`.
pub fn[Props, Msg, R] ViewCtx::el(
  self : ViewCtx[Props],
  tag : String,
) -> ViewBuilder[Msg, R] {
  ffi_helper_el(@ffi.js(self), tag).cast()
}

///|
extern "js" fn ffi_helper_el(h : @ffi.Js, tag : String) -> @ffi.Js =
  #| (h, tag) => h.el(tag)

///|
/// Return a deterministic DOM id scoped to the current component instance.
///
/// - **Extension**: Typed accessor for `h.id(name, key?)`.
pub fn[Props] ViewCtx::id(
  self : ViewCtx[Props],
  name : String,
  key? : String,
) -> String {
  ffi_helper_id(
    @ffi.js(self),
    name,
    match key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
  )
}

///|
extern "js" fn ffi_helper_id(
  h : @ffi.Js,
  name : String,
  key : @ffi.Js,
) -> String =
  #| (h, name, key) => key === undefined ? h.id(name) : h.id(name, key)

///|
#module("effect/reactivity/AsyncResult")
extern "js" fn ffi_async_result_initial(waiting : Bool) -> @ffi.Js = "initial"

///|
extern "js" fn ffi_read_ctx_query(
  ctx : @ffi.Js,
  name : String,
  fallback : @ffi.Js,
) -> @ffi.Js =
  #| (ctx, name, fallback) => {
  #|   const qs = ctx ? ctx.queries : undefined;
  #|   return qs !== undefined && qs !== null && name in qs ? qs[name] : fallback;
  #| }

///|
/// Shared immutable `AsyncResult.initial(false)` fallback for `query_result` reads, so hot `view`
/// paths reading undeclared queries allocate neither a closure nor a fresh result per call.
let cached_initial_async_result : Ref[@ffi.Js?] = { val: None, }

///|
fn initial_async_result() -> @ffi.Js {
  match cached_initial_async_result.val {
    Some(r) => r
    None => {
      let r = ffi_async_result_initial(false)
      cached_initial_async_result.val = Some(r)
      r
    }
  }
}

///|
/// Read a declarative component query's current `@Atom.AsyncResult[A, E]` inside `view` (`h.queries[name]`).
///
/// - **Extension**: Typed accessor for `@effect/ui` `h.queries[name]` returning `@Atom.AsyncResult[A, E]`.
pub fn[Props, A, E] ViewCtx::query_result(
  self : ViewCtx[Props],
  name : String,
) -> @Atom.AsyncResult[A, E] {
  ffi_read_ctx_query(@ffi.js(self), name, initial_async_result()).cast()
}

///|
/// Check whether the given `CmdDef` is currently in flight for this instance.
///
/// - **Extension**: Typed accessor for `h.isRunning(command, groupKey?)`.
pub fn[Props, Args, A, R] ViewCtx::is_running(
  self : ViewCtx[Props],
  cmd : CmdDef[Args, A, R],
  group_key? : String,
) -> Bool {
  ffi_helper_is_running(
    @ffi.js(self),
    @ffi.js(cmd),
    match group_key {
      Some(k) => @ffi.js(k)
      None => @ffi.ffi_undefined()
    },
  )
}

///|
extern "js" fn ffi_helper_is_running(
  h : @ffi.Js,
  cmd : @ffi.Js,
  group_key : @ffi.Js,
) -> Bool =
  #| (h, cmd, gk) => gk === undefined ? h.isRunning(cmd) : h.isRunning(cmd, gk)

///|
/// Finish building an element with no children.
///
/// - **Extension**: Typed `ViewNode` builder finalizer wrapping `@effect/ui/View.toNode`.
pub fn[Msg, R] ViewBuilder::to_node(
  self : ViewBuilder[Msg, R],
) -> ViewNode[Msg, R] {
  ffi_view_to_node(@ffi.js(self)).cast()
}

///|
#module("effect/ui/View")
extern "js" fn ffi_view_to_node(builder : @ffi.Js) -> @ffi.Js = "toNode"

///|
/// Set a string attribute on the element.
///
/// - **Extension**: Fluent attribute setter on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::attr(
  self : ViewBuilder[Msg, R],
  name : String,
  value : String,
) -> ViewBuilder[Msg, R] {
  ffi_builder_attr(@ffi.js(self), name, @ffi.js(value)).cast()
}

///|
/// Conditionally set or remove a boolean attribute on the element.
///
/// - **Extension**: Fluent boolean attribute setter on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::bool_attr(
  self : ViewBuilder[Msg, R],
  name : String,
  present : Bool,
) -> ViewBuilder[Msg, R] {
  // Upstream `attr` takes `string | undefined`: "" sets a boolean attribute, undefined removes it.
  // (Passing a JS boolean rendered `disabled="false"`, which browsers treat as disabled.)
  ffi_builder_attr(
    @ffi.js(self),
    name,
    if present {
      @ffi.js("")
    } else {
      @ffi.ffi_undefined()
    },
  ).cast()
}

///|
extern "js" fn ffi_builder_attr(
  b : @ffi.Js,
  name : String,
  value : @ffi.Js,
) -> @ffi.Js =
  #| (b, name, value) => b.attr(name, value)

///|
/// Set a string property on the rendered element.
///
/// - **Extension**: Fluent property setter on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::prop_str(
  self : ViewBuilder[Msg, R],
  name : String,
  value : String,
) -> ViewBuilder[Msg, R] {
  ffi_builder_prop(@ffi.js(self), name, @ffi.js(value)).cast()
}

///|
/// Set a boolean property on the rendered element.
///
/// - **Extension**: Fluent boolean property setter on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::prop_bool(
  self : ViewBuilder[Msg, R],
  name : String,
  value : Bool,
) -> ViewBuilder[Msg, R] {
  ffi_builder_prop(@ffi.js(self), name, @ffi.js(value)).cast()
}

///|
/// Set a numeric property on the rendered element.
///
/// - **Extension**: Fluent numeric property setter on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::prop_num(
  self : ViewBuilder[Msg, R],
  name : String,
  value : Double,
) -> ViewBuilder[Msg, R] {
  ffi_builder_prop(@ffi.js(self), name, @ffi.js(value)).cast()
}

///|
extern "js" fn ffi_builder_prop(
  b : @ffi.Js,
  name : String,
  value : @ffi.Js,
) -> @ffi.Js =
  #| (b, name, value) => b.prop(name, value)

///|
/// Set multiple string properties on the rendered element in a single call (`ElementBuilder.props`).
///
/// - **Extension**: Fluent batch property setter wrapping `@effect/ui/View.ElementBuilder.props`.
pub fn[Msg, R] ViewBuilder::props_str(
  self : ViewBuilder[Msg, R],
  props : ArrayView[(String, String)],
) -> ViewBuilder[Msg, R] {
  let keys = FixedArray::makei(props.length(), fn(i) { props[i].0 })
  let vals = FixedArray::makei(props.length(), fn(i) { props[i].1 })
  ffi_builder_props_str(@ffi.js(self), keys, vals).cast()
}

///|
extern "js" fn ffi_builder_props_str(
  b : @ffi.Js,
  keys : FixedArray[String],
  vals : FixedArray[String],
) -> @ffi.Js =
  #| (b, keys, vals) => {
  #|   const o = Object.create(null);
  #|   for (let i = 0; i < keys.length; i++) o[keys[i]] = vals[i];
  #|   return b.props(o);
  #| }

///|
/// Set multiple string attributes on the rendered element in a single call (`ElementBuilder.attrs`).
///
/// - **Extension**: Fluent batch attribute setter wrapping `@effect/ui/View.ElementBuilder.attrs`.
pub fn[Msg, R] ViewBuilder::attrs(
  self : ViewBuilder[Msg, R],
  attrs : ArrayView[(String, String)],
) -> ViewBuilder[Msg, R] {
  let keys = FixedArray::makei(attrs.length(), fn(i) { attrs[i].0 })
  let vals = FixedArray::makei(attrs.length(), fn(i) { attrs[i].1 })
  ffi_builder_attrs(@ffi.js(self), keys, vals).cast()
}

///|
extern "js" fn ffi_builder_attrs(
  b : @ffi.Js,
  keys : FixedArray[String],
  vals : FixedArray[String],
) -> @ffi.Js =
  #| (b, keys, vals) => {
  #|   const o = Object.create(null);
  #|   for (let i = 0; i < keys.length; i++) o[keys[i]] = vals[i];
  #|   return b.attrs(o);
  #| }

///|
/// Set the `id` attribute on the element.
///
/// - **Extension**: Fluent `id` attribute helper on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::id(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  self.attr("id", value)
}

///|
/// Set the `class` attribute on the element.
///
/// - **Extension**: Fluent `class` attribute helper on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::class_name(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  self.attr("class", value)
}

///|
/// Set the `style` attribute on the element.
///
/// - **Extension**: Fluent `style` attribute helper on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::style(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  self.attr("style", value)
}

///|
/// Set the reconciliation `key` on the element.
///
/// - **Extension**: Fluent reconciliation key setter on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::key(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  ffi_builder_key(@ffi.js(self), value).cast()
}

///|
extern "js" fn ffi_builder_key(b : @ffi.Js, value : String) -> @ffi.Js =
  #| (b, value) => b.key(value)

///|
/// Attach an event handler returning a fixed message value.
///
/// - **Extension**: Fluent event binding on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::on(
  self : ViewBuilder[Msg, R],
  event : String,
  msg : Msg,
) -> ViewBuilder[Msg, R] {
  ffi_builder_on_value(@ffi.js(self), event, @ffi.ffi_box_msg(@ffi.js(msg))).cast()
}

///|
extern "js" fn ffi_builder_on_value(
  b : @ffi.Js,
  event : String,
  msg : @ffi.Js,
) -> @ffi.Js =
  #| (b, event, msg) => b.on(event, msg)

///|
/// Use a requirement-free node (for example a `NoEnv` child component) inside a view that requires `R`.
///
/// - **Extension**: Zero-cost requirement widening (counterpart of `Effect::relax`).
pub fn[Msg, R] ViewNode::relax(
  self : ViewNode[Msg, @Effect.NoEnv],
) -> ViewNode[Msg, R] = "%identity"

///|
/// Dispatch `msg` on `click`.
///
/// - **Extension**: Typed shorthand for `ViewBuilder::on("click", msg)`.
pub fn[Msg, R] ViewBuilder::on_click(
  self : ViewBuilder[Msg, R],
  msg : Msg,
) -> ViewBuilder[Msg, R] {
  self.on("click", msg)
}

///|
/// Dispatch `f(value)` on every `input` event with the element's current string value.
///
/// - **Extension**: Typed text-input binding over `ViewBuilder::on_ex("input", ...)`.
pub fn[Msg, R] ViewBuilder::on_input(
  self : ViewBuilder[Msg, R],
  f : (String) -> Msg,
) -> ViewBuilder[Msg, R] {
  self.on_ex("input", fn(p) { Some(f(p.value())) })
}

///|
/// Dispatch `f(checked)` on `change` for checkboxes, radios, and switches.
///
/// - **Extension**: Typed checked-state binding over `ViewBuilder::on_ex("change", ...)`.
pub fn[Msg, R] ViewBuilder::on_checked(
  self : ViewBuilder[Msg, R],
  f : (Bool) -> Msg,
) -> ViewBuilder[Msg, R] {
  self.on_ex("change", fn(p) { Some(f(p.checked())) })
}

///|
/// Dispatch `f(key)` on `keydown`; return `None` to ignore a key. Handled keys call `preventDefault()`
/// only when `prevent_default` is `true`.
///
/// - **Extension**: Typed key binding over `ViewBuilder::on_ex("keydown", ...)`.
pub fn[Msg, R] ViewBuilder::on_key_down(
  self : ViewBuilder[Msg, R],
  f : (String) -> Msg?,
  prevent_default~ : Bool = false,
) -> ViewBuilder[Msg, R] {
  self.on_ex(
    "keydown",
    fn(p) { f(p.key()) },
    prevent_default=if prevent_default { WhenHandled } else { Never },
  )
}

///|
/// Dispatch `msg` on form `submit`, always calling `preventDefault()` so the page never navigates.
///
/// - **Extension**: Typed form-submit binding over `ViewBuilder::on_ex("submit", ..., prevent_default=Always)`.
pub fn[Msg, R] ViewBuilder::on_submit(
  self : ViewBuilder[Msg, R],
  msg : Msg,
) -> ViewBuilder[Msg, R] {
  self.on_ex("submit", fn(_) { Some(msg) }, prevent_default=Always)
}

///|
/// Controls whether a view event calls `preventDefault()`.
#derive(Eq, Debug)
pub(all) enum PreventDefault {
  Never
  WhenHandled
  Always
}

///|
pub impl Show for PreventDefault with fn output(self, logger) {
  let label = match self {
    Never => "Never"
    WhenHandled => "WhenHandled"
    Always => "Always"
  }
  logger.write_string(label)
}

///|
/// Attach an event handler receiving the `DomEventPayload` and optionally returning a message,
/// with explicit `PreventDefault` policy (`Never`, `WhenHandled`, `Always`).
///
/// - **Extension**: Exhaustive event handler with typed `PreventDefault` enum on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::on_ex(
  self : ViewBuilder[Msg, R],
  event : String,
  handler : (DomEventPayload) -> Msg?,
  prevent_default~ : PreventDefault = Never,
) -> ViewBuilder[Msg, R] {
  let wrapped = fn(raw : @ffi.Js) -> @ffi.Js {
    match handler(raw.cast()) {
      Some(m) => @ffi.ffi_box_msg(@ffi.js(m))
      None => @ffi.ffi_undefined()
    }
  }
  let pd_mode = match prevent_default {
    Never => 0
    WhenHandled => 1
    Always => 2
  }
  ffi_builder_on_fn_mode(@ffi.js(self), event, wrapped, pd_mode).cast()
}

///|
/// Attach an event handler receiving the `DomEventPayload` and optionally returning a message.
///
/// - **Extension**: Fluent dynamic event binding on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::on_with(
  self : ViewBuilder[Msg, R],
  event : String,
  handler : (DomEventPayload) -> Msg?,
  prevent_default~ : Bool = false,
) -> ViewBuilder[Msg, R] {
  self.on_ex(
    event,
    handler,
    prevent_default=if prevent_default { WhenHandled } else { Never },
  )
}

///|
extern "js" fn ffi_builder_on_fn_mode(
  b : @ffi.Js,
  event : String,
  handler : (@ffi.Js) -> @ffi.Js,
  pd_mode : Int32,
) -> @ffi.Js =
  #| (b, event, handler, pd) => pd === 0 ? b.on(event, handler) : b.on(event, handler, { preventDefault: pd === 2 ? "always" : true })

///|
/// Finish building the element with child `ViewNode`s.
/// Zero-array-allocation fast path for 0, 1, or 2 children.
///
/// - **Extension**: Variadic `children(...)` finalizer accepting `ArrayView[ViewNode]`.
pub fn[Msg, R] ViewBuilder::children(
  self : ViewBuilder[Msg, R],
  nodes : ArrayView[ViewNode[Msg, R]],
) -> ViewNode[Msg, R] {
  let len = nodes.length()
  let built = match len {
    0 => ffi_builder_children0(@ffi.js(self))
    1 => ffi_builder_children1(@ffi.js(self), @ffi.js(nodes[0]))
    2 =>
      ffi_builder_children2(@ffi.js(self), @ffi.js(nodes[0]), @ffi.js(nodes[1]))
    _ => {
      let arr : FixedArray[@ffi.Js] = FixedArray::makei(len, fn(i) {
        @ffi.js(nodes[i])
      })
      ffi_builder_children(@ffi.js(self), arr)
    }
  }
  ffi_view_to_node(built).cast()
}

///|
/// Zero-copy `FixedArray` child finalizer for pre-allocated child arrays.
///
/// - **Extension**: Zero-copy child array finalizer over `ViewBuilder.children`.
pub fn[Msg, R] ViewBuilder::children_fixed(
  self : ViewBuilder[Msg, R],
  nodes : FixedArray[ViewNode[Msg, R]],
) -> ViewNode[Msg, R] {
  ffi_view_to_node(ffi_builder_children(@ffi.js(self), @ffi.js(nodes).cast())).cast()
}

///|
extern "js" fn ffi_builder_children0(b : @ffi.Js) -> @ffi.Js =
  #| (b) => typeof b.children === "function" ? b.children() : b

///|
extern "js" fn ffi_builder_children1(b : @ffi.Js, n0 : @ffi.Js) -> @ffi.Js =
  #| (b, n0) => b.children(n0)

///|
extern "js" fn ffi_builder_children2(
  b : @ffi.Js,
  n0 : @ffi.Js,
  n1 : @ffi.Js,
) -> @ffi.Js =
  #| (b, n0, n1) => b.children(n0, n1)

///|
extern "js" fn ffi_builder_children(
  b : @ffi.Js,
  nodes : FixedArray[@ffi.Js],
) -> @ffi.Js =
  #| (b, nodes) => b.children(...nodes)

///|
/// Finish building the element with a single text child.
///
/// - **Extension**: Text-child convenience finalizer on `ElementBuilder`.
pub fn[Msg, R] ViewBuilder::text_child(
  self : ViewBuilder[Msg, R],
  text : String,
) -> ViewNode[Msg, R] {
  ffi_view_to_node(ffi_builder_text_child(@ffi.js(self), text)).cast()
}

///|
extern "js" fn ffi_builder_text_child(b : @ffi.Js, text : String) -> @ffi.Js =
  #| (b, text) => b.children(text)

///|
/// Read the `value` string from an input/change event payload (`""` if absent).
///
/// - **Extension**: Safe accessor for `payload.value`.
pub fn DomEventPayload::value(self : DomEventPayload) -> String {
  ffi_payload_str(@ffi.js(self), "value")
}

///|
/// Read the `key` string from a keyboard event payload (`""` if absent).
///
/// - **Extension**: Safe accessor for `payload.key`.
pub fn DomEventPayload::key(self : DomEventPayload) -> String {
  ffi_payload_str(@ffi.js(self), "key")
}

///|
/// Read the `checked` flag from an input/change event payload.
///
/// - **Extension**: Safe accessor for `payload.checked`.
pub fn DomEventPayload::checked(self : DomEventPayload) -> Bool {
  ffi_payload_bool(@ffi.js(self), "checked")
}

///|
/// Read the UTF-16 `selectionStart` offset from an input/textarea/selectionchange event payload.
///
/// - **Upstream**: `effect/ui/html/Html.SelectionPayload.selectionStart`
pub fn DomEventPayload::selection_start(self : DomEventPayload) -> Int32? {
  let raw = ffi_payload_raw(@ffi.js(self), "selectionStart")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(ffi_payload_int(raw))
  }
}

///|
/// Read the UTF-16 `selectionEnd` offset from an input/textarea/selectionchange event payload.
///
/// - **Upstream**: `effect/ui/html/Html.SelectionPayload.selectionEnd`
pub fn DomEventPayload::selection_end(self : DomEventPayload) -> Int32? {
  let raw = ffi_payload_raw(@ffi.js(self), "selectionEnd")
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(ffi_payload_int(raw))
  }
}

///|
/// Read the plain clipboard `text` from a `paste` event payload (`""` if absent).
///
/// - **Upstream**: `effect/ui/html/Html.PastePayload.text`
pub fn DomEventPayload::clipboard_text(self : DomEventPayload) -> String {
  ffi_payload_str(@ffi.js(self), "text")
}

///|
/// Return the number of `File` entries attached to a file input `change`, clipboard `paste`, or `drop` event payload.
///
/// - **Upstream**: `effect/ui/html/Html.PastePayload.files`
pub fn DomEventPayload::file_count(self : DomEventPayload) -> Int32 {
  @ffi.ffi_to_int32(ffi_payload_file_count_raw(@ffi.js(self)))
}

///|
extern "js" fn ffi_payload_raw(p : @ffi.Js, field : String) -> @ffi.Js =
  #| (p, k) => (p ? p[k] : undefined)

///|
fn ffi_payload_int(v : @ffi.Js) -> Int32 {
  @ffi.ffi_to_int32(v)
}

///|
extern "js" fn ffi_payload_file_count_raw(p : @ffi.Js) -> @ffi.Js =
  #| (p) => (p && Array.isArray(p.files) ? p.files.length : 0)

///|
extern "js" fn ffi_payload_str(p : @ffi.Js, field : String) -> String =
  #| (p, k) => p && typeof p[k] === "string" ? p[k] : ""

///|
extern "js" fn ffi_payload_bool(p : @ffi.Js, field : String) -> Bool =
  #| (p, k) => Boolean(p && p[k])
