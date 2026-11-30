///|
/// `@effect/ui/Router.Back` and `.Forward` are class values, which a `#module`
/// import cannot bind, so `internal/ffi` rebuilds their definitions from function
/// exports. Tests are linked as CommonJS, where `require` reaches the upstream
/// classes: any difference between the two is reported here.
extern "js" fn ffi_router_def_drift(
  ours : @ffi.Js,
  export_name : String,
) -> String =
  #| (ours, exportName) => {
  #|   const upstream = require("@effect/ui/Router")[exportName]
  #|   if (upstream === undefined) return "upstream export missing: " + exportName
  #|   const literals = (schema) => JSON.stringify(schema && schema.literals)
  #|   const tag = (schema) => schema && schema.ast && schema.ast._tag
  #|   const definition = (d) => JSON.stringify({
  #|     key: d.key,
  #|     stream: d.stream,
  #|     mode: d.mode,
  #|     group: d.group,
  #|     args: Object.keys(d.args.fields),
  #|     success: literals(d.success),
  #|     successTag: tag(d.success),
  #|     errorTag: tag(d.error)
  #|   })
  #|   const issued = (d) => {
  #|     const c = d.make({})
  #|     return JSON.stringify({
  #|       keys: Object.keys(c).sort(),
  #|       tag: c._tag,
  #|       name: c.name,
  #|       args: c.args,
  #|       mode: c.mode,
  #|       groupKey: c.groupKey,
  #|       invalidates: c.invalidates,
  #|       optimistic: c.optimistic,
  #|       writes: c.writes,
  #|       serviceKey: c.service && c.service.key
  #|     })
  #|   }
  #|   const a = definition(ours) + " " + issued(ours)
  #|   const b = definition(upstream) + " " + issued(upstream)
  #|   return a === b ? "" : "ours: " + a + "\nupstream: " + b
  #| }

///|
test "router Back/Forward definitions equal upstream Router.Back / Router.Forward" {
  assert_eq(ffi_router_def_drift(@ffi.ffi_router_back_def(), "Back"), "")
  assert_eq(ffi_router_def_drift(@ffi.ffi_router_forward_def(), "Forward"), "")
  // One definition per key: issuing twice goes through the same class.
  assert_eq(
    ffi_router_def_drift(@ffi.ffi_router_back_def(), "Back"),
    ffi_router_def_drift(@ffi.ffi_router_back_def(), "Back"),
  )
}
