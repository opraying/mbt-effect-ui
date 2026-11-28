/// - **Overlay**: builder-values — Typed DevTools Inspector diffing, headless logger layer, and loopback server URL helpers.

///|
/// Compute structural differences between two `Json` values (typically component Models).
///
/// - **Extension**: Json-backed model diff wrapper delegating to `inspector_diff`.
pub fn diff_models(before : Json, after : Json) -> Array[Change] {
  inspector_diff(
    Some(@ffi.js(@Schema.json_to_unknown(before)).cast()),
    Some(@ffi.js(@Schema.json_to_unknown(after)).cast()),
  )
}

///|
/// Construct the default loopback DevTools server URL Effect (`http://127.0.0.1:4774`).
///
/// - **Extension**: Typed loopback URL helper delegating to `dev_tools_server_url`.
pub fn[E, R] server_url(port~ : Int32 = 4774) -> @Effect.Effect[String, E, R] {
  dev_tools_server_url(port~)
}

///|
/// One DevTools exclusion rule (`Inspector.Exclusion`): match an entry by message `_tag`, by
/// component name, or by instance `path` (that instance and everything below it). Set fields
/// combine as "all must match".
#derive(Eq, Debug)
pub(all) struct Exclusion {
  tag : String?
  component : String?
  path : String?
}

///|
/// Exclude messages with this `_tag` (the plain-string rule upstream).
pub fn Exclusion::tag(tag : String) -> Exclusion {
  { tag: Some(tag), component: None, path: None, }
}

///|
/// Exclude every entry of components with this name.
pub fn Exclusion::component(component : String) -> Exclusion {
  { tag: None, component: Some(component), path: None, }
}

///|
/// Exclude the instance at `path` and its whole subtree.
pub fn Exclusion::subtree(path : String) -> Exclusion {
  { tag: None, component: None, path: Some(path), }
}

///|
fn exclusions_to_js(rules : ArrayView[Exclusion]) -> @ffi.Js {
  let out = FixedArray::makei(rules.length(), fn(i) {
    let r = rules[i]
    ffi_exclusion(opt_str(r.tag), opt_str(r.component), opt_str(r.path))
  })
  @ffi.js(out)
}

///|
fn opt_str(s : String?) -> @ffi.Js {
  match s {
    Some(v) => @ffi.js(v)
    None => @ffi.ffi_undefined()
  }
}

///|
extern "js" fn ffi_exclusion(
  tag : @ffi.Js,
  component : @ffi.Js,
  path : @ffi.Js,
) -> @ffi.Js =
  #| (tag, component, path) => {
  #|   const o = {};
  #|   if (tag !== undefined) o.tag = tag;
  #|   if (component !== undefined) o.component = component;
  #|   if (path !== undefined) o.path = path;
  #|   return o;
  #| }

///|
extern "js" fn ffi_with_exclude(
  options : @ffi.Js,
  exclude : @ffi.Js,
) -> @ffi.Js =
  #| (options, exclude) => ({ ...(options ?? {}), exclude })

///|
/// Make an `Inspector` that omits entries matching `exclude` (`Inspector.make({ size, exclude })`).
///
/// - **Extension**: Typed `exclude` rules, which the generated `inspector_make` cannot express
///   (upstream takes `ReadonlyArray<string | Exclusion>`).
pub fn inspector_make_excluding(
  exclude : ArrayView[Exclusion],
  size? : Int32,
) -> Inspector {
  let base = ffi_opts_inspector_options(
    match size {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
  )
  ffi_inspector_make(ffi_with_exclude(base, exclusions_to_js(exclude)))
}

///|
/// The DevTools panel Layer with `exclude` rules (`DevTools.layer({ ..., exclude })`).
///
/// - **Extension**: Typed `exclude` rules over the generated `dev_tools_layer` options.
pub fn[E, RIn] dev_tools_layer_excluding(
  exclude : ArrayView[Exclusion],
  position? : String,
  size? : Int32,
  server? : String,
  fields? : ArrayView[String],
) -> @Effect.Layer[@Effect.NoEnv, E, RIn] {
  let base = ffi_opts_dev_tools_options(
    opt_str(position),
    match size {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
    opt_str(server),
    match fields {
      Some(fs) => @ffi.js(FixedArray::from_array(fs))
      None => @ffi.ffi_undefined()
    },
  )
  @Effect.unsafe_layer_from_js(
    ffi_dev_tools_layer(ffi_with_exclude(base, exclusions_to_js(exclude))),
  )
}
