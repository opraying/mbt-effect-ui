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
#module("@effect/ui/View")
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
#module("@effect/ui/View")
extern "js" fn ffi_view_text_of(node : @ffi.Js) -> String = "textOf"

///|
/// Create a standalone `ViewCtx` with the given props.
///
/// - **Extension**: Typed `ViewCtx` helper over `@effect/ui/View.makeHelper`.
pub fn[Props] ViewCtx::make(props : Props) -> ViewCtx[Props] {
  ffi_view_make_helper(@ffi.js(props)).cast()
}

///|
#module("@effect/ui/View")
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
#module("@effect/ui/View")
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
  ffi_builder_attr(@ffi.js(self), name, @ffi.js(present)).cast()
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
  ffi_builder_on_value(@ffi.js(self), event, @ffi.js(msg)).cast()
}

///|
extern "js" fn ffi_builder_on_value(
  b : @ffi.Js,
  event : String,
  msg : @ffi.Js,
) -> @ffi.Js =
  #| (b, event, msg) => b.on(event, msg)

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
  let wrapped = fn(raw : @ffi.Js) -> @ffi.Js {
    match handler(raw.cast()) {
      Some(m) => @ffi.js(m)
      None => @ffi.ffi_undefined()
    }
  }
  ffi_builder_on_fn(@ffi.js(self), event, wrapped, prevent_default).cast()
}

///|
extern "js" fn ffi_builder_on_fn(
  b : @ffi.Js,
  event : String,
  handler : (@ffi.Js) -> @ffi.Js,
  prevent_default : Bool,
) -> @ffi.Js =
  #| (b, event, handler, pd) => pd ? b.on(event, handler, { preventDefault: true }) : b.on(event, handler)

///|
/// Finish building the element with child `ViewNode`s.
///
/// - **Extension**: Variadic `children(...)` finalizer accepting `ArrayView[ViewNode]`.
pub fn[Msg, R] ViewBuilder::children(
  self : ViewBuilder[Msg, R],
  nodes : ArrayView[ViewNode[Msg, R]],
) -> ViewNode[Msg, R] {
  let arr : FixedArray[@ffi.Js] = FixedArray::makei(nodes.length(), fn(i) {
    @ffi.js(nodes[i])
  })
  ffi_view_to_node(ffi_builder_children(@ffi.js(self), arr)).cast()
}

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
extern "js" fn ffi_payload_str(p : @ffi.Js, field : String) -> String =
  #| (p, k) => p && typeof p[k] === "string" ? p[k] : ""

///|
extern "js" fn ffi_payload_bool(p : @ffi.Js, field : String) -> Bool =
  #| (p, k) => Boolean(p && p[k])
