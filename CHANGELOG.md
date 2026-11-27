# Changelog

## 0.2.0

Major ergonomic, Effect-integration, Schema, FFI soundness, and UI Kit headless-parts release of `opraying/ui`.

- **Breaking** API & soundness improvements:
  - Cross-package name collision cleanup (`Command` vs `@Process.Command`, `Path` vs `@Path.Path`, `Ref`/`Subscription` vs `@State.{Ref,Subscription}`): UI element reference handle is now `ElemRef[N]`, HTML subscriptions return `@Ui.SubItem[Msg, R]`, and canvas path handle is `UiHtmlPath`.
  - `@Ui.CmdDef::make` `mode` parameter is now typed `@Ui.CmdMode` (`Concurrent` | `Switch` | `Queue`).
  - `@Ui.QueryKey::make` `stale_time` parameter now uses `@Effect.Duration` (default `@Effect.Duration::minutes(5)`).
  - Integer-valued coordinates, offsets, ports, buffer sizes, and indices now map to MoonBit `Int32` (`UI_INT32_PARAM_TABLE`) instead of `Double`.
  - `@UiHtmlTesting.ssr_verify_typed` returns typed `SsrError` instead of `@Effect.UpstreamError`.
  - `@UiHtml.mount_by_id` and `@UiHtml.hydrate_by_id` return failed Layers with typed `UiHtmlMountError` (`ElementNotFound` / `InvalidHydrationJson`) instead of calling `abort` or throwing on malformed JSON.
- **Added**:
  - **Schema & Component composition**: singleton `ffi_schema_any()`, `AnySchema[T]`, `@Ui.schema_from_json()`, `UiEmitComp` (`EmitInitCtx`/`EmitUpdateCtx`/`EmitStep`), `@Ui.ViewCtx::{child, child_on}`, `ElemRef[N]` (`elem_ref`, `ElemRef::at`, `ViewBuilder::ref_`) + `@UiHtml.{html_focus, html_blur, html_measure}`, `PreventDefault` + `ViewBuilder::on_ex`, zero-array-alloc `UpdateStep::run_one`/`UpdateCtx::run_one` and 0/1/2-child fast path in `ViewBuilder::children`, and zero-stringify `UiDevTools` via `@Schema.json_to_unknown`.
  - **Command, Query (`@Atom.AsyncResult`), & Subscription (`@State` / `@Atom`)**: `CmdDef::make_stream`, shared-singleton `cmd_succeed`, `CmdService` (`make`, `to_layer`, `to_layer_effect`, `issue_match`) + `@UiTesting.StoryCursor::{resolve_service, fail_service}`, `QueryKey::{peek, changes, prefetch, patch}` + self-contained `BoundQuery`, lazy client-only `SubItem::{make, make_keyed}` + `SubItem::{map, from_subscription_ref, from_pubsub, from_atom}`.
  - **MoonBit ADTs & Headless UiKit Parts**: bi-directional `TypedRoutes[R]` router (`MatchedRoute::make`, `param_schemas?` on `UiRoute::make`), `FormValidator` + `FieldView[A]` pattern matching (`FormRule`, `ValidationMode`), `@UiHtml.{html_h2, html_dialog}` + `Html.Element` builders, and headless `UiKit` parts (`kit_checkbox`, `kit_switch`, `kit_tabs`, `kit_dialog`).
  - **Generated `suberror` decoders**: JSDoc-tolerant `Data.TaggedError` extraction now emits `FileReadError`, `SsrError`, `RootCrashed`, `SettleError`, and `ProblemsError` with `::from_raw`.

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
