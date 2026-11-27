# Changelog

## 0.3.0

Real-browser E2E readiness, declarative component SSR queries, `Unit` (`()`) message/event soundness, and expanded headless UI Kit coverage for `opraying/ui`.

- **Breaking**:
  - `QueryKey::{peek, changes, prefetch}` and `BoundQuery::{peek, changes}` now use a polymorphic error type parameter `Err` instead of hardcoding `@Effect.NoError`, eliminating `.map_error(...)` boilerplate inside `@Effect.gen` workflows with typed error channels (e.g., `Error`).
  - Added optional `queries? : ArrayView[CompQuery[Props, Model]]` parameter to `UiComp::make`, `UiEmitComp::make`, `html_component`, `html_emit_component`, and `opentui_make_component`.
  - Replaced untyped `UiKit` factory bindings (`collapsible`, `accordion`, `accordion_item`, `radio_group`, `tooltip`, `popover`, `select`, `progress`, `slider` and their `*OptionsHandle`s) with strongly-typed headless overlays (`kit_collapsible`, `kit_accordion`, `kit_accordion_item`, `kit_radio_group`, `kit_tooltip`, `kit_popover`, `kit_select`, `kit_progress`, `kit_slider`).
- **Fixed**:
  - **`Unit` (`()`) message erasure across Elm handlers**: MoonBit compiles `Unit` (`()`) to JavaScript `undefined`, which `@effect/ui` reserves as its "no-op / ignore event" sentinel in View event dispatch and parent `onEmit`. `internal/ffi` now boxes `undefined` to a frozen sentinel (`{ "~mbtUnit": 1 }`) on handler return (`ViewBuilder::{on, on_ex, on_with}`, `ViewCtx::child_on`, `UiKit` event callbacks) and unboxes it back to `()` in `UiComp::make`, `UiEmitComp::make`, `html_component`, `html_emit_component`, and `opentui_make_component`, while keeping `None` / `Dispatch` absence as raw `undefined`.
- **Added**:
  - **Declarative component queries & SSR query hydration**: `CompQuery[Props, Model]`, `CompQuery::to_record_raw`, `QueryKey::comp_query`, `BoundQuery::{comp_query, to_layer}`, `UiComp::provide_query`, `UiEmitComp::provide_query`, optional `queries? : ArrayView[CompQuery[Props, Model]]` on all five component constructors, and `{ViewCtx, UpdateCtx, EmitUpdateCtx}::query_result` returning `@Atom.AsyncResult[A, E]`. Verified single-fetch SSR `"~query"` dehydration with zero client refetch on hydration.
  - **8 additional `UiKit` headless parts overlays (13 total)** + `@UiHtml.{html_h3, html_output}`: `kit_collapsible` (`CollapsibleParts`), `kit_accordion` / `kit_accordion_item` (`AccordionParts`, `AccordionItemParts`), `kit_radio_group` (`RadioGroupParts`), `kit_tooltip` (`TooltipParts`), `kit_popover` (`PopoverParts`), `kit_select` (`SelectParts`), `kit_progress` (`ProgressParts`), and `kit_slider` (`SliderParts`).
  - **Real Headless Chrome Playwright E2E harness (`./scripts/ui-build.sh browser-e2e` / `scripts/test-browser-e2e.sh`)**: builds an SSR server renderer + Rolldown-bundled browser client from the packed SDK tarball and drives real Chromium via `opraying/playwright` to verify `"~query"` hydration, `kit_checkbox` ARIA toggles, `Msg=Unit`/`Ev=Unit` `child_on`, `ElemRef` + `html_focus` (`document.activeElement`), and native CSS top-layer `<dialog popover="manual">` (`:popover-open` + `Escape`).
  - **100.0% API parity across all 8 packages**: added `@UiHtml.{html_class_names, html_server_serialize_state, html_pick, SsrResult::state, Picked::opened, Picked::files, WebFile::name}`, `@UiHtmlTesting.test_files_dismiss`, and `UiKit` parts accessors (`SwitchParts::{read_only, required}`, `CollapsibleParts::transition_status`, `AccordionItemParts::{index, transition_status}`, `SliderParts::active_thumb_index`), and updated `scripts/check-parity.mjs` to include hand-written overlay `.mbt` modules.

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
