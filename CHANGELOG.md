# Changelog

## 0.1.0

First release of `opraying/ui`: typed MoonBit bindings for [`Effect-TS/ui`](https://github.com/Effect-TS/ui) (`ec0cf0e`) across all four upstream npm packages (`@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui`), built on `opraying/effect@0.3.13` with zero `opraying/js` dependency.

- **Eight MoonBit packages generated across 107 upstream modules**:
  - `Ui` (`@effect/ui/*`), `UiTesting` (`@effect/ui/testing/*`), `UiHtml` (`@effect/ui/html/*`), `UiHtmlTesting` (`@effect/ui/html/testing/*`)
  - `UiKit` (`@effect/ui-kit/*`), `UiOpenTui` (`@effect/ui-opentui/*`), `UiOpenTuiTesting` (`@effect/ui-opentui/testing/*`), `UiDevTools` (`@effect/ui-devtools/*`)
- **Hand-written ergonomic & RAII overlays**:
  - `Ui`: `UiComp::make`, `ViewCtx`/`ViewBuilder`/`ViewNode` (`.children(...)`, `.text_child(...)`, `.on(...)`, `.on_with(...)`), `CmdDef::make`/`issue`, `QueryKey::make`/`to_layer`/`get`/`invalidate`/`query_cache_layer`, `SubItem::from_stream`, `UiRoute`/`UiRoutes`, `router_memory_layer`, `router_current`, `head_title`.
  - `UiTesting`: `test_host_layer`, `mount_test_root`, pure-MoonBit `test_host_settle` (zero dynamic `import()`), `TestRoot`, `story_open`, `StoryCursor`.
  - `UiHtml` & `UiHtmlTesting`: `#external` DOM/WebFile handles (`DomDocument`, `DomElement`, `WebBlob`, `WebFile`), `html_component`, `html_*` builders, `render_to_html`, `SsrResult`, `mount_in_element`/`mount_by_id`/`hydrate_by_id`, `HappyDomWindow` via `Effect.acquireRelease`, and `ssr_verify_typed`.
  - `UiKit`, `UiOpenTui`, `UiOpenTuiTesting`, `UiDevTools`: typed helpers (`typeahead_*`, `virtual_list_window`, `kit_button_view`), `opentui_make_component` & `ot_*` builders, `opentui_test_mount_typed`/`opentui_test_layer`, `diff_models`, `server_url`.
- **Verified**: `check-service-keys` (32/32 keys), `check-ref-defaults`, `check-parity` (8/8 packages >=50%), `check-mbt-idioms` (0 ratchet violations), package tests in debug & `--release`, capability inference matrix, standalone `examples/{app,counter-ssr,module}`, Hermes 4-global VM + bytecode v100 check, and SDK consumer smoke test.
