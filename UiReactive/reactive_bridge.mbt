/// - **Overlay**: raii-async — Fine-grained opraying/reactive Signal/Memo/Owner bridge for Effect UI: zero-overhead direct Subscriptions, Stream/Scope adapters, and bypass-VDOM O(1) ElemRef DOM patching.

///|
pub using @Reactive {
  type ContextKey,
  type Graph,
  type LazyMemo,
  type Memo,
  type Owner,
  type ReadSignal,
  type Signal,
}

///|
#module("@effect/ui/Subscription")
extern "js" fn ffi_subscription_direct_raw(
  name : String,
  deps : @ffi.Js,
  state : @ffi.Js,
  attach : @ffi.Js,
) -> @ffi.Js = "direct"

///|
extern "js" fn ffi_lifecycle_attach(
  mount : ((@ffi.Js) -> Unit) -> () -> Unit,
) -> @ffi.Js =
  #| (mount) => (_context, controls) => {
  #|   let cleanup = null;
  #|   return {
  #|     start: () => {
  #|       cleanup = mount((boxedMsg) => controls.emit(boxedMsg));
  #|     },
  #|     close: () => {
  #|       if (typeof cleanup === "function") {
  #|         const fn = cleanup;
  #|         cleanup = null;
  #|         fn();
  #|       }
  #|     },
  #|   };
  #| }

///|
fn[Msg] make_direct_sub(
  name : String,
  dep_key : String?,
  mount : ((@ffi.Js) -> Unit) -> () -> Unit,
) -> @Ui.SubItem[Msg, @Effect.NoEnv] {
  let deps = match dep_key {
    Some(k) => @ffi.js(k)
    None => @ffi.ffi_undefined()
  }
  ffi_subscription_direct_raw(
    name,
    deps,
    @ffi.ffi_undefined(),
    ffi_lifecycle_attach(mount),
  ).cast()
}

///|
/// Subscribe an Effect UI component to any `@Reactive.ReadSignal[A]` via
/// `@effect/ui/Subscription.direct`, dispatching `to_msg(value)` on reactive
/// changes without allocating an intermediate async queue.
///
/// - **Extension**: Zero-overhead direct reactive `SubItem` bridge with deterministic `Owner` disposal on unmount.
pub fn[A, Msg] sub_from_read(
  name : String,
  source : @Reactive.ReadSignal[A],
  to_msg : (A) -> Msg,
  emit_initial~ : Bool = false,
  dep_key? : String,
  graph? : @Reactive.Graph,
) -> @Ui.SubItem[Msg, @Effect.NoEnv] {
  let g = graph.unwrap_or(@Reactive.Graph::default_graph())
  make_direct_sub(name, dep_key, fn(emit) {
    let (owner, _) = g.root(fn() {
      let first = Ref(true)
      ignore(
        g.effect(fn() {
          let v = source.get()
          if first.val {
            first.val = false
            if !emit_initial {
              return
            }
          }
          emit(@ffi.box_value(to_msg(v)))
        }),
      )
    })
    fn() { owner.dispose() }
  })
}

///|
/// Subscribe an Effect UI component to a `@Reactive.Signal[A]` via
/// `@effect/ui/Subscription.direct`.
///
/// - **Extension**: Convenience `Signal[A]` specialization of `sub_from_read`.
pub fn[A, Msg] sub_from_signal(
  name : String,
  signal : @Reactive.Signal[A],
  to_msg : (A) -> Msg,
  emit_initial~ : Bool = false,
  dep_key? : String,
  graph? : @Reactive.Graph,
) -> @Ui.SubItem[Msg, @Effect.NoEnv] {
  sub_from_read(
    name,
    signal.read_only(),
    to_msg,
    emit_initial~,
    dep_key?,
    graph?,
  )
}

///|
/// Subscribe an Effect UI component to an `Eq`-pruned projection of a
/// `@Reactive.Signal[A]`, waking `update` only when `project(value)` changes.
///
/// - **Extension**: Zero-node `Signal::select` projection bridge over `@effect/ui/Subscription.direct`.
pub fn[A, B : Eq, Msg] sub_select(
  name : String,
  signal : @Reactive.Signal[A],
  project : (A) -> B,
  to_msg : (B) -> Msg,
  emit_initial~ : Bool = false,
  dep_key? : String,
  graph? : @Reactive.Graph,
) -> @Ui.SubItem[Msg, @Effect.NoEnv] {
  let g = graph.unwrap_or(@Reactive.Graph::default_graph())
  make_direct_sub(name, dep_key, fn(emit) {
    let (owner, _) = g.root(fn() {
      let first = Ref(true)
      ignore(
        g.effect(fn() {
          let projected = signal.select(project)
          if first.val {
            first.val = false
            if !emit_initial {
              return
            }
          }
          emit(@ffi.box_value(to_msg(projected)))
        }),
      )
    })
    fn() { owner.dispose() }
  })
}

///|
/// Bridge a `@Reactive.ReadSignal[A]` into an Effect `@Stream.Stream`, disposing
/// the underlying reactive observer automatically when the stream ends or interrupts.
///
/// - **Extension**: Scoped `Stream::callback_scoped` adapter over `opraying/reactive`.
pub fn[A] stream_from_read(
  source : @Reactive.ReadSignal[A],
  emit_initial~ : Bool = false,
  graph? : @Reactive.Graph,
) -> @Stream.Stream[A, @Effect.NoError, @Effect.NoEnv] {
  let g = graph.unwrap_or(@Reactive.Graph::default_graph())
  @Stream.Stream::callback_scoped(fn(queue) {
    @Effect.acquire_release(
      @Effect.sync(fn() {
        let (owner, _) = g.root(fn() {
          let first = Ref(true)
          ignore(
            g.effect(fn() {
              let v = source.get()
              if first.val {
                first.val = false
                if !emit_initial {
                  return
                }
              }
              ignore(queue.offer_unsafe(v))
            }),
          )
        })
        owner
      }),
      fn(owner) { @Effect.sync(fn() { owner.dispose() }) },
    ).map(fn(_) { () })
  })
}

///|
/// Bridge a `@Reactive.Signal[A]` into an Effect `@Stream.Stream`.
///
/// - **Extension**: Convenience `Signal[A]` specialization of `stream_from_read`.
pub fn[A] stream_from_signal(
  signal : @Reactive.Signal[A],
  emit_initial~ : Bool = false,
  graph? : @Reactive.Graph,
) -> @Stream.Stream[A, @Effect.NoError, @Effect.NoEnv] {
  stream_from_read(signal.read_only(), emit_initial~, graph?)
}

///|
/// Acquire a reactive `@Reactive.Owner` root tied to the enclosing `@Effect.Scope`.
/// Runs `setup(owner)` inside the root owner and disposes all child signals, memos,
/// effects, and cleanups automatically when the Effect `Scope` closes.
///
/// - **Extension**: RAII bridge pairing `@Effect.acquire_release` (`HasScope`) with `@Reactive.Graph::root`.
pub fn[R : @Effect.HasScope] scoped_owner(
  setup : (@Reactive.Owner) -> Unit,
  graph? : @Reactive.Graph,
) -> @Effect.Effect[@Reactive.Owner, @Effect.NoError, R] {
  let g = graph.unwrap_or(@Reactive.Graph::default_graph())
  @Effect.acquire_release(
    @Effect.sync(fn() {
      let mut captured : @Reactive.Owner? = None
      let (owner, _) = g.root(fn() {
        captured = g.current_owner()
        match captured {
          Some(o) => setup(o)
          None => ()
        }
      })
      owner
    }),
    fn(owner) { @Effect.sync(fn() { owner.dispose() }) },
  )
}

///|
/// Directly set `element.textContent = text` in O(1) without touching VDOM.
///
/// - **Extension**: Fast-path DOM text mutator for high-frequency `render_effect` bindings.
pub fn set_text_content(el : @UiHtml.DomElement, text : String) -> Unit {
  ffi_set_text_content(@ffi.js(el), text)
}

///|
extern "js" fn ffi_set_text_content(el : @ffi.Js, text : String) -> Unit =
  #| (el, text) => { el.textContent = text; }

///|
/// Directly remove an HTML attribute via `element.removeAttribute(name)`.
///
/// - **Extension**: Fast-path DOM attribute remover for reactive attribute bindings.
pub fn remove_attribute(el : @UiHtml.DomElement, name : String) -> Unit {
  ffi_remove_attribute(@ffi.js(el), name)
}

///|
extern "js" fn ffi_remove_attribute(el : @ffi.Js, name : String) -> Unit =
  #| (el, name) => { el.removeAttribute(name); }

///|
/// Directly set a CSS style property via `element.style.setProperty(prop, value)`
/// (or remove it when `value` is empty).
///
/// - **Extension**: Fast-path inline CSS mutator for 60–120fps transforms, opacity, and layout vars.
pub fn set_style_property(
  el : @UiHtml.DomElement,
  prop : String,
  value : String,
) -> Unit {
  ffi_set_style_property(@ffi.js(el), prop, value)
}

///|
extern "js" fn ffi_set_style_property(
  el : @ffi.Js,
  prop : String,
  value : String,
) -> Unit =
  #| (el, prop, value) => {
  #|   if (!el.style) return;
  #|   if (value === "") el.style.removeProperty(prop);
  #|   else el.style.setProperty(prop, value);
  #| }

///|
/// Directly toggle a CSS class on `element.classList`.
///
/// - **Extension**: Fast-path `classList.toggle(name, enabled)` mutator for reactive selection/hover states.
pub fn toggle_class(
  el : @UiHtml.DomElement,
  class_name : String,
  enabled : Bool,
) -> Unit {
  ffi_toggle_class(@ffi.js(el), class_name, enabled)
}

///|
extern "js" fn ffi_toggle_class(
  el : @ffi.Js,
  class_name : String,
  enabled : Bool,
) -> Unit =
  #| (el, className, enabled) => {
  #|   if (el.classList) el.classList.toggle(className, enabled);
  #| }

///|
/// Run a synchronous reactive `render_effect` for the client lifetime of an
/// Effect UI component without dispatching any `Msg` or re-rendering VDOM.
/// Cleanly skipped during SSR and disposed automatically on unmount.
///
/// - **Extension**: Zero-message client-only reactive side-effect subscription.
pub fn[Msg] effect_sub(
  name : String,
  run : () -> Unit,
  dep_key? : String,
  graph? : @Reactive.Graph,
) -> @Ui.SubItem[Msg, @Effect.NoEnv] {
  let g = graph.unwrap_or(@Reactive.Graph::default_graph())
  make_direct_sub(name, dep_key, fn(_emit) {
    let (owner, _) = g.root(fn() { ignore(g.render_effect(run)) })
    fn() { owner.dispose() }
  })
}

///|
#module("@effect/ui/Mount")
extern "js" fn ffi_mount_make_raw(
  name : String,
  options : @ffi.Js,
  run : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "make"

///|
extern "js" fn ffi_mount_opts(before_commit : Bool) -> @ffi.Js =
  #| (beforeCommit) => ({ beforeCommit })

///|
extern "js" fn ffi_issue_and_attach_mount(
  builder : @ffi.Js,
  factory : @ffi.Js,
) -> @ffi.Js =
  #| (builder, factory) => builder.onMount(factory({}))

///|
/// Attach a reactive `@effect/ui/Mount` lifecycle directly to a `@Ui.ViewBuilder`
/// element so `setup(el, graph)` installs one or more synchronous `render_effect`s
/// patching the live `DomElement` in O(1) without triggering Effect UI's `update`
/// loop or VDOM reconciliation. Skipped cleanly during SSR, survives parent
/// re-renders while `name` is stable, and disposes its `@Reactive.Owner` on unmount.
///
/// - **Extension**: Bypass-VDOM `ViewBuilder.onMount` reactive DOM patch binder over `@effect/ui/Mount.make`.
pub fn[Msg, R] bind_elem(
  builder : @Ui.ViewBuilder[Msg, R],
  name : String,
  setup : (@UiHtml.DomElement, @Reactive.Graph) -> Unit,
  before_commit~ : Bool = true,
  graph? : @Reactive.Graph,
) -> @Ui.ViewBuilder[Msg, R] {
  let g = graph.unwrap_or(@Reactive.Graph::default_graph())
  let factory = ffi_mount_make_raw(name, ffi_mount_opts(before_commit), fn(
    raw_node,
  ) {
    let el : @UiHtml.DomElement = raw_node.cast()
    let eff : @Effect.Effect[Unit, @Effect.NoError, @Effect.ScopeOnly] = @Effect.acquire_release(
      @Effect.sync(fn() {
        let (owner, _) = g.root(fn() { setup(el, g) })
        owner
      }),
      fn(owner) { @Effect.sync(fn() { owner.dispose() }) },
    ).flat_map(fn(_) { @Effect.never() })
    @ffi.js(eff)
  })
  ffi_issue_and_attach_mount(@ffi.js(builder), factory).cast()
}

///|
/// Bind an element's `textContent` directly to `text` in O(1) via `onMount`,
/// bypassing Effect UI's `update` loop and VDOM reconciliation.
///
/// - **Extension**: High-FPS bypass-VDOM text binding over `bind_elem` + `ReadSignal[String]`.
pub fn[Msg, R] bind_text(
  builder : @Ui.ViewBuilder[Msg, R],
  name : String,
  text : @Reactive.ReadSignal[String],
  before_commit~ : Bool = true,
  graph? : @Reactive.Graph,
) -> @Ui.ViewBuilder[Msg, R] {
  bind_elem(
    builder,
    name,
    fn(el, g) {
      ignore(g.render_effect(fn() { set_text_content(el, text.get()) }))
    },
    before_commit~,
    graph?,
  )
}

///|
/// Bind an HTML attribute directly to `value` (`Some(v)` sets the attribute;
/// `None` removes it) in O(1) via `onMount`, bypassing VDOM reconciliation.
///
/// - **Extension**: High-FPS bypass-VDOM attribute binding over `bind_elem` + `ReadSignal[String?]`.
pub fn[Msg, R] bind_attr(
  builder : @Ui.ViewBuilder[Msg, R],
  name : String,
  attr_name : String,
  value : @Reactive.ReadSignal[String?],
  before_commit~ : Bool = true,
  graph? : @Reactive.Graph,
) -> @Ui.ViewBuilder[Msg, R] {
  bind_elem(
    builder,
    name,
    fn(el, g) {
      ignore(
        g.render_effect(fn() {
          match value.get() {
            Some(v) => el.set_attribute(attr_name, v)
            None => remove_attribute(el, attr_name)
          }
        }),
      )
    },
    before_commit~,
    graph?,
  )
}

///|
/// Bind a single CSS style property directly to `value` (e.g. `"transform"`,
/// `"opacity"`, or `"--x"`) in O(1) via `onMount`, bypassing VDOM reconciliation.
///
/// - **Extension**: High-FPS bypass-VDOM inline style binding over `bind_elem` + `ReadSignal[String]`.
pub fn[Msg, R] bind_style(
  builder : @Ui.ViewBuilder[Msg, R],
  name : String,
  prop_name : String,
  value : @Reactive.ReadSignal[String],
  before_commit~ : Bool = true,
  graph? : @Reactive.Graph,
) -> @Ui.ViewBuilder[Msg, R] {
  bind_elem(
    builder,
    name,
    fn(el, g) {
      ignore(
        g.render_effect(fn() { set_style_property(el, prop_name, value.get()) }),
      )
    },
    before_commit~,
    graph?,
  )
}

///|
/// Bind a CSS class on an element directly to a boolean reactive signal in O(1)
/// via `onMount`, bypassing VDOM reconciliation.
///
/// - **Extension**: High-FPS bypass-VDOM class toggle binding over `bind_elem` + `ReadSignal[Bool]`.
pub fn[Msg, R] bind_class(
  builder : @Ui.ViewBuilder[Msg, R],
  name : String,
  class_name : String,
  active : @Reactive.ReadSignal[Bool],
  before_commit~ : Bool = true,
  graph? : @Reactive.Graph,
) -> @Ui.ViewBuilder[Msg, R] {
  bind_elem(
    builder,
    name,
    fn(el, g) {
      ignore(
        g.render_effect(fn() { toggle_class(el, class_name, active.get()) }),
      )
    },
    before_commit~,
    graph?,
  )
}
