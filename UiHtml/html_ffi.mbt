/// - **Overlay**: builder-values — JS FFI declarations for UiHtml overlay helpers.

///|
#module("@effect/ui/html/Html")
extern "js" fn ffi_html_class_names_0() -> String = "classNames"

///|
#module("@effect/ui/html/Html")
extern "js" fn ffi_html_class_names_1(t0 : @ffi.Js) -> String = "classNames"

///|
#module("@effect/ui/html/Html")
extern "js" fn ffi_html_class_names_2(t0 : @ffi.Js, t1 : @ffi.Js) -> String = "classNames"

///|
extern "js" fn ffi_picked_opened(p : Picked) -> Bool =
  #| (p) => Boolean(p && p.opened)

///|
extern "js" fn ffi_picked_files(p : Picked) -> @ffi.Js =
  #| (p) => (p && Array.isArray(p.files) ? p.files : [])

///|
extern "js" fn ffi_file_name(f : WebFile) -> String =
  #| (f) => String(f && f.name !== undefined ? f.name : "")
