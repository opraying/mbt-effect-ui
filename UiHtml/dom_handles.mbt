/// - **Overlay**: c-procedural — Typed opaque DOM, Web File/Blob, and 2D Canvas handles shared by HTML modules without introducing an opraying/js dependency.

///|
/// Opaque handle to a DOM `Node`.
#external
pub type DomNode

///|
/// Opaque handle to a DOM `Element` / `HTMLElement`.
#external
pub type DomElement

///|
/// Opaque handle to a DOM `Document`.
#external
pub type DomDocument

///|
/// Opaque handle to a browser `Window`.
#external
pub type DomWindow

///|
/// Opaque handle to a DOM `Event`.
#external
pub type DomEvent

///|
/// Opaque handle to a Web `Blob`.
#external
pub type WebBlob

///|
/// Opaque handle to a Web `File`.
#external
pub type WebFile

///|
/// Opaque handle to a `CanvasRenderingContext2D`.
#external
pub type Canvas2D

///|
/// Cast a DOM element handle up to its `DomNode` supertype.
///
/// - **Extension**: Zero-cost upcast over `#external` DOM handles.
pub fn DomElement::as_node(self : DomElement) -> DomNode = "%identity"

///|
/// Cast a `WebFile` handle up to its `WebBlob` supertype.
///
/// - **Extension**: Zero-cost upcast from `File` to `Blob`.
pub fn WebFile::as_blob(self : WebFile) -> WebBlob = "%identity"

///|
/// Read the global browser `document`, if one exists (`None` on headless Node).
///
/// - **Extension**: Safe accessor over `globalThis.document`.
pub fn DomDocument::global() -> DomDocument? {
  let raw = ffi_global_document()
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_global_document() -> @ffi.Js =
  #| () => typeof globalThis.document === "undefined" ? undefined : globalThis.document

///|
/// Read the global browser `window`, if one exists (`None` on headless Node).
///
/// - **Extension**: Safe accessor over `globalThis.window`.
pub fn DomWindow::global() -> DomWindow? {
  let raw = ffi_global_window()
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_global_window() -> @ffi.Js =
  #| () => typeof globalThis.window === "undefined" ? undefined : globalThis.window

///|
/// Find an element by HTML `id` inside a document.
///
/// - **Extension**: Thin nullable wrapper around `Document.getElementById`.
pub fn DomDocument::get_element_by_id(
  self : DomDocument,
  id : String,
) -> DomElement? {
  let raw = ffi_document_get_element_by_id(@ffi.js(self), id)
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_document_get_element_by_id(
  doc : @ffi.Js,
  id : String,
) -> @ffi.Js =
  #| (doc, id) => doc.getElementById(id)

///|
/// Read `element.innerHTML`.
///
/// - **Extension**: DOM inspection helper for browser and happy-dom tests.
pub fn DomElement::inner_html(self : DomElement) -> String {
  ffi_element_inner_html(@ffi.js(self))
}

///|
extern "js" fn ffi_element_inner_html(el : @ffi.Js) -> String =
  #| (el) => String(el.innerHTML ?? "")

///|
/// Read `window.location.pathname` (defaulting to `"/"` if absent).
///
/// - **Extension**: Safe browser URL pathname accessor on `DomWindow`.
pub fn DomWindow::pathname(self : DomWindow) -> String {
  ffi_window_location_prop(@ffi.js(self), "pathname", "/")
}

///|
/// Read `window.location.search` (query string including leading `?`, or `""`).
///
/// - **Extension**: Safe browser URL query string accessor on `DomWindow`.
pub fn DomWindow::search(self : DomWindow) -> String {
  ffi_window_location_prop(@ffi.js(self), "search", "")
}

///|
/// Read `window.location.hash` (fragment including leading `#`, or `""`).
///
/// - **Extension**: Safe browser URL hash accessor on `DomWindow`.
pub fn DomWindow::hash(self : DomWindow) -> String {
  ffi_window_location_prop(@ffi.js(self), "hash", "")
}

///|
extern "js" fn ffi_window_location_prop(
  win : @ffi.Js,
  prop : String,
  fallback : String,
) -> String =
  #| (win, prop, fallback) => {
  #|   const v = win?.location?.[prop];
  #|   return typeof v === "string" && v.length > 0 ? v : fallback;
  #| }

///|
/// Read `element.textContent`.
///
/// - **Extension**: DOM inspection helper for browser and happy-dom tests.
pub fn DomElement::text_content(self : DomElement) -> String {
  ffi_element_text_content(@ffi.js(self))
}

///|
extern "js" fn ffi_element_text_content(el : @ffi.Js) -> String =
  #| (el) => String(el.textContent ?? "")

///|
/// Read an HTML attribute via `element.getAttribute(name)`.
///
/// - **Extension**: Safe DOM attribute reader on `DomElement`.
pub fn DomElement::get_attribute(self : DomElement, name : String) -> String? {
  let raw = ffi_element_get_attribute(@ffi.js(self), name)
  if @ffi.ffi_is_nullish(raw) {
    None
  } else {
    Some(raw.cast())
  }
}

///|
extern "js" fn ffi_element_get_attribute(
  el : @ffi.Js,
  name : String,
) -> @ffi.Js =
  #| (el, name) => el.getAttribute(name)

///|
/// Set an HTML attribute via `element.setAttribute(name, value)`.
///
/// - **Extension**: Safe DOM attribute writer on `DomElement`.
pub fn DomElement::set_attribute(
  self : DomElement,
  name : String,
  value : String,
) -> Unit {
  ffi_element_set_attribute(@ffi.js(self), name, value)
}

///|
extern "js" fn ffi_element_set_attribute(
  el : @ffi.Js,
  name : String,
  value : String,
) -> Unit =
  #| (el, name, value) => { el.setAttribute(name, value); }

///|
/// Construct a Web `Blob` from UTF-8 text and an optional MIME type.
///
/// - **Extension**: Constructor wrapper around `new Blob([text], { type })`.
pub fn WebBlob::from_text(
  content : String,
  mime_type~ : String = "text/plain",
) -> WebBlob {
  ffi_blob_from_text(content, mime_type)
}

///|
extern "js" fn ffi_blob_from_text(
  content : String,
  mime_type : String,
) -> WebBlob =
  #| (content, mimeType) => new Blob([content], { type: mimeType })

///|
/// Construct a Web `Blob` from raw bytes and an optional MIME type.
///
/// - **Extension**: Constructor wrapper around `new Blob([bytes], { type })`.
pub fn WebBlob::from_bytes(
  bytes : Bytes,
  mime_type~ : String = "application/octet-stream",
) -> WebBlob {
  ffi_blob_from_bytes(bytes, mime_type)
}

///|
extern "js" fn ffi_blob_from_bytes(
  bytes : Bytes,
  mime_type : String,
) -> WebBlob =
  #| (bytes, mimeType) => new Blob([bytes], { type: mimeType })

///|
/// Construct a Web `File` from UTF-8 text, a file name, and an optional MIME type.
///
/// - **Extension**: Constructor wrapper around `new File([text], name, { type })`.
pub fn WebFile::from_text(
  name : String,
  content : String,
  mime_type~ : String = "text/plain",
) -> WebFile {
  ffi_file_from_text(name, content, mime_type)
}

///|
/// Read the file name of a `WebFile`.
///
/// - **Extension**: Safe accessor for `File.name`.
pub fn WebFile::name(self : WebFile) -> String {
  ffi_file_name(self)
}

///|
extern "js" fn ffi_file_from_text(
  name : String,
  content : String,
  mime_type : String,
) -> WebFile =
  #| (name, content, mimeType) => new File([content], name, { type: mimeType })
