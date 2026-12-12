# Changelog

## [0.9.2] - 2026-12-12

_Changes since `39f06f00d313453974f87243d380d8bdc461ddf5`_

### Bug Fixes

- fix(package): ship only packages and standard docs (#2) (`110f67a`)

## [0.9.1] - 2026-12-12

_Changes since `2eae35e0123e6536a343b88f8cb9c2263f0e7d59`_

### Features

- feat: upgrade to effect 4.2.0 and add bound children (v0.9.0) (`0105075`)

### Performance & Refactors

- perf(ffi): lazily initialize Schema.Any and router command caches (`8f55ab9`)

### Other Changes

- chore(deps): lockstep pins (objc2 0.7.1, taffy 0.3.5, effect 0.9.1) (`203b3f4`)
- ci: source the local registry env.sh when present (`4c8f5f9`)
- build: moonfmt output is canonical for generated code (`78718c7`)
- chore(deps): reactive 0.1.3 (v0.9.1) (`704fbbc`)
- chore: bump opraying/reactive to latest local version (`472cbc3`)
- docs: use the real typed-route example in the README (`b466ed0`)
- docs: update BUILD.md versions to 0.9.0 (`146ba54`)
- docs: unify AGENTS.md to standard mbt-* template (`5244254`)
- docs: add Hand-written sources map to README (`3aed711`)
- chore: manage generated bindings via mbt-generated submodule and tracked symlinks (`6ca8729`)
- docs: rewrite the README around scripts, design, and an example (`4ed1812`)

## 0.9.0 — 2026-12-03

- **Breaking**:
  - Upgraded upstream Effect UI packages uniformly to `4.2.0` (`effect@4.2.0`, `@effect/ui-devtools@4.2.0`, `@effect/ui-opentui@4.2.0`, `@effect/ui-native@4.2.0`, `@effect/platform-browser@4.2.0`, `@effect/platform-node@4.2.0`) and upgraded `opraying/effect` dependency to `0.9.0`.
  - Removed `#11188` `KeepAliveScope`, `ViewCtx::keep_alive`, `ViewCtx::keep_alive_while`, and the `keep_alive?` option on `UiComp::make` / `UiEmitComp::make`, replaced by `#11276` Bound Children (`CompChild`, `BoundChildSlot`, `BoundChildManySlot`, `UiComp::{bind_child, bind_child_opt, bind_child_many}`, `UiEmitComp::{bind_child, bind_child_opt, bind_child_many}`, and `children?` on component builders).
  - Upstream `4.2.0` generated signature updates: `Ui.router_stack_screens` flattened options (removing `ScreensOptions::make`), `UiKit.toaster_relay` replaced `ToasterH` with `HelperBase` and added `key? : String`, and `UiTesting.story_from_log` became generic over `[C]`.
- **Added**:
  - **`#11276` Bound Children (`Ui/bound_children.mbt`)**: `CompChild[Props, Model, Msg, R]` (`to_fn_raw`, `relax`), `BoundChildSlot[Props, Model, Msg, R]` (`name`, `decl`, `relax`, `place`), `BoundChildManySlot[Props, Model, Msg, R]` (`name`, `decl`, `relax`, `place`), and `UiComp`/`UiEmitComp::{bind_child, bind_child_opt, bind_child_many}` wired into `UiComp::make`, `UiEmitComp::make`, `CompLogic::make`, `UiHtml::{component, emit_component}`, `UiNative::{component, emit_component}`, and `UiOpenTui::component` (alongside `reads?`), preserving `R` requirement propagation even for unplaced children.
  - **`4.2.0` UI additions**:
    - `Ui.router_unsettled_sub` (`effect/ui/Router.unsettled`, `#11261`) to defer navigation settlement while loading destination data.
    - `restore? : Bool` option (`#11209`) on `Ui.router_memory_layer`, `Ui.TypedRoutes::memory_layer`, and `UiHtml.{BrowserRouterOptionsHandle::make, browser_router, browser_router_hash, typed_browser_router, typed_browser_router_hash}`.
    - `persist? : Bool` option (`#11259`) on `Ui.StreamQueryKey::make` and `Ui.BoundStreamQuery::make`.
    - `Ui.query_make_signal` / `SettableSignal::{get, set}` (`#11299`).
    - `Ui.Host::{visible, fits, with_bound_hooks}` (`#11276`) and `Ui.Root::instance` / `ControlledInstance::{path, number}` (`#11302`).
    - `UiKit.toast_provider` `swipe_distance?` / `swipe_velocity?` (`#11258`).
    - `UiHtml.markdown_parser_parse_markdown_lenient`, `LenientParsed::{document, problems}`, and `MarkdownProblem` (`#11284`).
- **Fixed**:
  - `Ui.EmitUpdateCtx::emit` now boxes `Unit` events through `@ffi.box_value` consistently with `EmitStep::emit`.

## 0.8.0 — 2026-12-01

- **Breaking**:
  - Upgraded upstream Effect UI snapshot uniformly to `Effect-TS/effect@4641c9c7` (`effect@4641c9c7`, `@effect/ui-devtools@4641c9c7`, `@effect/ui-opentui@4641c9c7`, `@effect/ui-native@4641c9c7`, `@effect/platform-browser@4641c9c7`, `@effect/platform-node@4641c9c7`) and upgraded `opraying/effect` dependency to `0.8.0`.
  - Replaced uncallable raw opaque `*OptionsHandle` generated functions in `UiKit`, `UiTesting`, `UiHtml`, `UiOpenTui`, and `Ui` with ergonomic strongly-typed MoonBit builders and `*Parts` wrappers.
- **Added**:
  - **Un-skipped `effect/ui/UiAtom`** (`Ui`): typed `SharedAtom`, `WritableSharedAtom`, `AtomFamilyKey`, `WritableAtomFamilyKey` (`set`, `refresh`), `CompRead` declarative `reads` entries, and `ViewCtx`/`UpdateCtx`/`EmitUpdateCtx::read_shared`.
  - **New `@effect/ui-native` packages**: `UiNative` (`component`, `emit_component`, `view`, `text`, `scroll`, `input`, `clear_input`, `set_input_selection`), `UiNativeKit` (all 35 kit modules + typed `pressable`, `pan`, `Animation`, `virtual_list`, `stack`, `modal`, `safe_area`, `drawer`, `image`, `refresh_control`, and device APIs), and `UiNativeTesting` (`TestDevice`, `NativePlatform`, `android_layer`, `ios_layer`, `layer_for`).
  - **`Ui` overlays**: `Feature` (`make`, `is_service`, `to_layer`, `to_layer_comp`, `render`), `QueryPersistence::layer_kvs`, `StreamQueryKey`/`BoundStreamQuery` + `persist`/`reactivity_keys` on `QueryKey`/`BoundQuery`, `Virtualizer` (`ScrollTarget`, `ScrollAlign`, `ScrollBehavior`, `ScrollTo`, `VirtualProps`, `VirtualPlan`, `VirtualEvents`), `#11188` `ViewCtx::keep_alive`/`keep_alive_while` + `KeepAliveScope`, `Root::{set_props, send, model, path, session, adopted}`, and `Renderer::slow_phases` (`SlowPhase`).
  - **`UiHtml` & `UiHtmlTesting` overlays**: `define_element` (`CustomElement`), `select_range` (`HtmlCommand.select`), `HtmlFiles::download`, `DomEventPayload::{selection_start, selection_end, clipboard_text, file_count}`, `payload_files`, `img`/`fieldset`/`legend` builders, `HtmlLocator::role(expanded?)`, `BrowserCase::mount`, and `HtmlSceneCursor`.
  - **`UiKit` overlay expansion**: ergonomic typed builders & `*Parts` for 30 additional upstream kit modules (`alert_dialog`, `menu`, `menubar`, `context_menu`, `combobox`, `autocomplete`, `calendar`, `range_calendar`, `date_field`, `date_picker`, `drawer`, `DismissalReason`, `navigation_menu`, `number_field`, `otp_field`, `sortable_list`, `scroll_area`, `toolbar`, `toggle`, `toggle_group`, `toast_provider`, `time_field`, `avatar`, `meter`, `separator`, `field`, `fieldset`, `form`, `virtual_list`, `virtual_grid`).
  - **`UiTesting`, `UiOpenTui`, `UiOpenTuiTesting`, `UiDevTools` overlays**: `StoryCursor::{start, explore, check, props, given, expect_has_cmd}`, `SceneCursor`, `UiCase`, `PlayCursor::{from_case, custom}`, `OpenTuiCommand` clipboard helpers (`write_clipboard_text`, `read_clipboard_text`, `clear_clipboard`, `quit_cmd`), `OpenTuiPlayCursor`, and `DevToolsHeadless` (`headless_layer`, `headless_layer_websocket` with `max_entry_bytes`).

## 0.7.3 — 2026-11-30

- **Added**:
  - `UiReactive` package bridging pure-MoonBit fine-grained reactivity from `opraying/reactive@0.1.0` (`Reactive` graph/signals/memos/effects/owners re-exported via `pub using @Reactive`) with `opraying/effect-ui`:
    - Signal/read-signal to `@Ui.SubItem` and `@Stream.Stream` adapters (`sub_from_read`, `sub_from_signal`, `sub_select`, `effect_sub`, `stream_from_read`, `stream_from_signal`) with `Unit` message boxing and automatic cleanup on unsubscribe/unmount.
    - `@Effect.Scope`-bound reactive owners (`scoped_owner`).
    - Zero-VDOM DOM element bindings via `@effect/ui/Mount.make` (`beforeCommit: true`) + `ViewBuilder.onMount`: `bind_elem`, `bind_text`, `bind_attr`, `bind_style`, `bind_class`, plus fast-path `DomElement` mutators (`set_text_content`, `remove_attribute`, `set_style_property`, `toggle_class`). SSR skips client-only mounts cleanly.
  - Added `opraying/reactive@0.1.0` dependency in `moon.mod` and inference case `tests/inference/cases/111_ui_reactive_scoped_owner.mbt`.

## 0.7.2 — 2026-11-30

- **Breaking**:
  - Renamed module from `opraying/ui` (`mbt-ui`) to `opraying/effect-ui` (`mbt-effect-ui`) to reserve `opraying/ui` for the pure-MoonBit UI package; renamed unified CLI `scripts/ui-build.sh` to `scripts/effect-ui-build.sh` and SDK tarball prefix to `effect-ui-<version>.tar.gz`.
- **Added**:
  - `UiHtml.DomWindow::{pathname, search, hash}` and `UiHtml.DomElement::{get_attribute, set_attribute}` (`UiHtml/dom_handles.mbt`).
  - `UiHtml.hydrate_or_mount_by_id` (`UiHtml/host_ssr_cmd_sub.mbt`) for ergonomic SSR hydrate-or-mount browser entrypoints without boilerplate.
- **Changed**:
  - Upgraded `opraying/effect` dependency to `0.7.2`.

## 0.7.1 — 2026-11-30

- **Fixed**:
  - `Ui.router_back_cmd` / `Ui.router_forward_cmd` threw `ReferenceError: require is not defined` in the plain ESM file `moon build` / `moon run` emit (Node and Bun, no bundler): `ffi_router_back_make` / `ffi_router_forward_make` (`internal/ffi/ffi.mbt`) called a bare `require("@effect/ui/Router")`, which exists only in the CommonJS test output and in bundles. `Back` / `Forward` are class values and a `#module` import can only bind a function it calls, so the two definitions are now built once from function exports (`Command.Service()(key, { args: {}, success: Schema.Literals(["navigated", "blocked"]) })`), exactly as upstream declares them; they resolve the handlers of the upstream `Back.layer` / `Forward.layer` by key.
- **Added**:
  - `UiTesting/router_cmd_parity_test.mbt`: compares those two definitions and the Commands they issue with the upstream `Router.Back` / `Router.Forward` classes, so an upstream change fails the test instead of drifting.
  - `examples/app` issues `router_back_cmd`, so `ui-build.sh example` (unbundled ESM on Node) and `ui-build.sh hermes` (IIFE bundle) both cover it.
  - `scripts/check-extern-abi.mjs` rejects a bare `require(...)` in non-test inline JS (`bare_require_in_inline_js`).
- **Changed**:
  - Browser E2E runner dependency updated to `opraying/playwright@0.4.1`.

## 0.7.0 — 2026-11-29

- **Breaking**:
  - Made `Ui.SubItem::filter_map` (`Ui/command_query_sub.mbt`) package-private so external consumers use `TypedRoutes::subscription_opt` rather than reaching into internal route-filter combinators.
  - Promoted `UiHtml.html_scheduler_make` to static companion method `UiHtml.Scheduler::make` (with name-affinity guard in `scripts/gen-ui.mjs` so multi-helper test modules like `UiTesting.{scene_make, story_make}` remain symmetric).
  - Pruned unused `UiTesting.Component` opaque handle generated only by an unexported signature reference.
- **Fixed**:
  - Removed the `typeof require === "function"` + cached fallback in `ffi_router_back_make` and `ffi_router_forward_make` (`internal/ffi/ffi.mbt`); both now uniformly emit `require("@effect/ui/Router").Back.make({})` and `.Forward.make({})` (statically bundled cleanly by Rolldown).
  - Normalized `Error`-channel JS throws at `@Effect.Layer` boundaries (`UpstreamError`) on `Ui.{CmdService::to_layer, CmdService::to_layer_sync, QueryKey::to_layer, QueryKey::to_layer_effect, query_cache_layer}` and `UiHtml.{mount_by_id, hydrate_by_id}` via `.decode_error_to_upstream()`.
- **Changed**:
  - Updated `opraying/effect` dependency to `0.7.0` and Browser E2E runner dependency to `opraying/playwright@0.4.0`.

## 0.6.0 — 2026-11-29

- **Breaking**:
  - Promoted module-level companion constructors (`*_make` returning the module's primary type `Xxx`) to static type methods `Xxx::make(...)` (`Ui.Router::make`, `UiDevTools.Inspector::make`, `UiHtmlTesting.{HtmlPlay, TestAnimationFrames, TestFiles, TestGlobalEvents, TestImages, TestMediaQueries}::make`, `UiOpenTuiTesting.TestOpenTuiEvents::make`, `UiTesting.Play::make`).
  - Removed 28 internal/redundant opaque option-bag handles and their untyped `::from_json` builders replaced by typed `H::make(...)` constructors or normalized parameter extraction:
    - `Ui`: `CommandOptions`, `QueryPersistenceOptionsHandle`, `RouterHeld`, `RouterRoute`, `ViewFields`, `ViewVocabulary`, `VirtualizerA`, `VirtualizerScrollTo`
    - `UiHtml`: `CustomElementConfig`, `DefineElementOptions`, `FocusOptions`, `HtmlServerHttpOptionsHandle`, `ScrollOptions`
    - `UiHtmlTesting`: `ImageSource`, `Picked`
    - `UiKit`: `DialogOptions`, `KeyEvent`, `MenuOptions`, `PlaceInput`, `PopoverOptions`, `PositioningPopup`, `PreviewCardOptions`, `SeparatorOptions`, `TargetOptions`, `ToggleOptions` (and `UiKitState::from_json`)
    - `UiTesting`: `Firable`, `TestHostOptions`, `Tree`
  - `TypedRoutes::subscription` no longer calls `abort()` when `decode(matched)` returns `None` without `on_unmatched`; unmatched routes are now safely suppressed without crashing while still settling `Router` navigation. Added `TypedRoutes::subscription_opt` (`Ui/route_validation_head.mbt`) for explicit `(R?) -> Msg` matching.
- **Added**:
  - **Typed `H::make(...)` builders on input-only opaque option handles (`scripts/gen-ui.mjs`)** and unified required/optional option-bag extraction (`scripts/tsrs-ir.mjs` IR v13).
  - **Upstream `@effect/ui/Router` command alignment**: `ffi_router_back_make` and `ffi_router_forward_make` (`internal/ffi/ffi.mbt`) now delegate directly to `Router.Back.make({})` and `Router.Forward.make({})`.
  - **`Error`-channel soundness (`UpstreamError` normalization)**: Wrapped `test_host_settle` (`UiTesting/story_play.mbt`) with `@Effect.Effect::decode_error_to_upstream` alongside `opraying/effect@0.6.0` core boundary normalization, with throwing-`view` regression coverage in `UiTesting/soundness_test.mbt`.
  - **DOM subscription dispatch test**: Added runtime `on_document_event` / `on_custom_event_typed` test in `UiHtmlTesting/ui_html_testing_test.mbt`.
- **Changed**:
  - Aligned `opraying/effect` dependency to `0.6.0` and Browser E2E runner to `opraying/playwright@0.3.2`.
  - Strict CI callability gate in `scripts/ci.sh`: fail if `check-callability.mjs` is missing unless `SKIP_CALLABILITY=1`.

## 0.5.1 — 2026-11-29

- **Breaking**:
  - Removed generated raw `button` / `input` helpers and raw option/element types (`button`, `input`, `ButtonH`, `InputH`, `ButtonElement`, `InputElement`, `InputOptions`) along with the 12 zero-cost `%identity` type-erasure bridges from `UiKit/kit_helpers.mbt` (`Helper::from_ctx`, `HelperBase::from_ctx`, `ButtonH::from_ctx`, `InputH::from_ctx`, `DialogH::from_ctx`, `Child::{to_view_node, from_view_node}`, `ButtonElement::{to_view_node, as_builder}`, `InputElement::{to_view_node, as_builder}`, `DialogTriggerElement::to_view_node`). Use typed `UiKit` wrappers (`@UiKit.kit_button`, `@UiKit.kit_input`, `kit_checkbox`, `kit_switch`, etc.).
  - Renamed `UiHtml.Handler::{from_msg, from_fn}` to `Handler::{unsafe_from_msg, unsafe_from_fn}` (`UiHtml/browser_router_overlay.mbt`).
  - `TypedRoutes::subscription` now takes optional `on_unmatched? : (String) -> Msg` (upgraded in `0.6.0` to safely suppress decoded misses instead of aborting).
  - Fixed `tsrs-ir.mjs` parameter optionality (`isParamOptional` instead of nested `/\|\s*undefined\b/` text matching) and tightened `gen-ui.mjs` optional fallback, eliminating 32 false-optional `options? : *OptionsHandle` parameters across `@effect/ui-kit` headless widgets that require `view` closures. Callability measurement updates honestly to reflect those unreachable closure-only raw signatures alongside new typed helpers.
- **Added**:
  - `@UiKit.kit_button` and `@UiKit.kit_input` with interactive `TestHost` coverage (`UiKit/ui_kit_test.mbt`), plus `TestHost` tests for `router_forward_cmd` and `TypedRoutes::subscription(..., on_unmatched=...)` (`UiTesting/ui_testing_test.mbt`).
- **Fixed**:
  - `router_back_cmd` and `router_forward_cmd` (`Ui/route_validation_head.mbt`) now use cached `@effect/ui/Command.Service` singletons keyed by `@effect/ui/Router/{Back,Forward}` with the upstream `Schema.Literals(["navigated", "blocked"])` outcome schema instead of uncached local `Schema.String` definitions.
  - Fixed arrow `=>` depth tracking in `scripts/tsrs-ir.mjs` `splitUnionTop`.
- **Changed**:
  - Aligned `opraying/effect` dependency to `0.5.0` and Browser E2E runner to `opraying/playwright@0.3.1`.

## 0.5.0 — 2026-11-29

- **Breaking**:
  - `TypedRoutes::push`, `router_push_route`, and `router_blocked_sub` are now capability-polymorphic over their environment (`Env : HasPush` / `Env : HasRouter`) instead of hardcoding `@Effect.Provided[...]`, allowing components to compose multiple navigation commands and `@Ui.RouterProvided` / `@UiHtml.BrowserRouterProvided` in one `UiComp`.
- **Fixed**:
  - `TypedRoutes::push` and `router_push_route` now forward both `(_routes, route)` arguments to `@effect/ui/Router.push` (previously passing only 1 argument left `route` undefined at runtime).
  - Generator (`scripts/gen-ui.mjs`): relaxed `reqBagComplete` to `mappedReqCount === reqFieldCount` and admitted verified structural JSON `::from_json` constructors for plain-record option handles (`38` structural handles; callback/closure-based `@effect/ui-kit` widgets remained structurally uncallable in 0.5.0 until `0.5.1` fixed `options?` optionality reporting).
- **Added**:
  - `Ui/`: `TypedRoutes::{static_layer, replace, current_or, subscription}` and `router_{static_layer, replace_route, back_cmd, forward_cmd, route_sub}`.
  - `UiHtml/`: `UiHtml/browser_router_overlay.mbt` providing `BrowserRouterOptionsHandle::make`, `browser_router`, `browser_router_hash`, `typed_browser_router`, `typed_browser_router_hash`, and typed global subscriptions `on_document_event`, `on_window_event`, `on_custom_event_typed`, `on_media_query_change`, `on_visibility_change`, `on_connectivity_change`.
  - `UiOpenTui/`: `ScrollPosition::{make, from_int}` and `Handler::{from_msg, from_fn}`.
  - `scripts/test-browser-e2e.sh`: added real Headless Chromium `typed_browser_router` History API (`<a href>` interception, programmatic `TypedRoutes::push`, `go_back`/`popstate`) test over localhost HTTP.

## 0.4.2 — 2026-11-29

- **Upgrade `opraying/effect` to `0.4.4`** and regenerate bindings against `effect@4.1.7`.
- **Mandatory Chromium CI**: Upgraded `scripts/test-browser-e2e.sh` to `opraying/playwright@0.3.0` (`wait_for_function`, `Locator::expect_*`) and wired `UI_REQUIRE_BROWSER=1 ./scripts/ui-build.sh browser-e2e` into `scripts/ci.sh`.

## 0.4.1 — 2026-11-29

- Aligned `opraying/effect` dependency to `0.4.3` and npm `effect` / `@effect/*` to `4.1.7`.

## 0.4.0 — 2026-11-28

- **Breaking**:
  - `QueryKey[Args, A, E, R]` / `BoundQuery[Args, A, E, RFetch]` lose their environment parameter: `QueryKey[Args, A, E]`, `BoundQuery[Args, A, E]`. Upstream `Query.Service.toLayer(fn)` calls the fetcher with no services, so the old `R` was never satisfied at fetch time. Fetchers are now `(Args) -> Effect[A, E, NoEnv]`; fetchers needing services use the new `QueryKey::to_layer_effect(build)` (`toLayer(Effect.gen(...))`).
  - `QueryKey::get` / `BoundQuery::get` fail with the query's typed `E` instead of `Error` (use `.widen()` inside `Gen[Error, _]`). `QueryKey::invalidate` / `BoundQuery::invalidate` take a polymorphic `Err` and any `R : HasCache`.
  - `typeahead_initial` / `typeahead_advance` (tuple `(String, Double, Double)` state) are replaced by `TypeaheadState { typed, typed_from : Int32, matched : Int32 }` with `initial`, `advance` (returns `(TypeaheadState, Int32?)`), `reset`, and `is_typing`.
  - `UiComp::provide` / `UiEmitComp::provide` are exact (`Layer[R, Error, RIn]` turns `R` into `RIn`); use the new `provide_some(layer, proof)` for partial provision. Previously the result's requirement type was unconstrained, so a wrong layer type-checked and died at run time.
  - `mount_in_element`, `mount_test_root`, `ssr_verify_typed`, and `opentui_test_mount_typed` accept only fully provided (`NoEnv`) components; they used to drop the component's requirements.
  - `QueryKey::{get, changes, prefetch}` are no longer public: they needed the query's fetcher service in context, which the types could not track. Use `BoundQuery` or the new `QueryKey::bind(fetcher)` (bind after reading any services the fetcher needs). `QueryKey::{peek, patch, invalidate, target, entry, slot}` stay public.
  - Default `model_schema`, `props_schema` and query `value_schema` (previously `Schema.Any`) encode only values that survive JSON: primitives, tuples, arrays and structs of those. `Schema.Any` corrupted MoonBit enums, `Map`, `Int64`, ... on hydration (`Route::List(All)` came back as `{"_0":0}`). Other values are left out of the SSR state: the client re-runs `init` / refetches, and upstream logs how to opt in with `AnySchema::from(schema_from_json())`. Decoding and in-memory uses are unchanged.
  - Removed APIs outside upstream's scope (the wrapper mirrors `@effect/ui*` and only adds MoonBit typing): `SubItem::from_atom` (upstream has no Atom integration; it only uses the `AsyncResult` type), `SubItem::{from_pubsub, from_subscription_ref}` (use `SubItem::from_stream` with `Stream::from_pubsub` / `Stream::changes`), `virtual_list_window` (a MoonBit reimplementation; use the generated `VirtualList` / `Virtualizer` bindings), and `kit_button_view` (a plain `<button>`, not Kit's `Button`; use `html_button` or the generated `Button` binding).
  - `join_class_names` calls upstream `Html.classNames` instead of reimplementing it.
- **Fixed**:
  - `ViewBuilder::bool_attr(name, false)` removes the attribute; it rendered `name="false"` (a disabled button stayed disabled in browsers).
  - UiKit helpers ignore child events they do not handle; Kit `Dialog`'s `Settled` (and any future event) crashed the parent with `i[e._tag] is not a function`.
  - `Unit` messages and events are boxed on every path into JS (Command results, `cmd_succeed`, HTML commands, Subscriptions, `StoryCursor::send`/`resolve_cmd`, `TestRoot::send`, `emit`). Upstream Story dropped them as "no message" while the runtime delivered them; see `docs/UPSTREAM_BOUNDARIES.md`.
  - `BoundQuery::{get, prefetch, changes}` now supply their own fetcher (`Effect.provideService` / `Stream.provideService`), so they need only the `Cache`. Previously they died with `Service not found` unless the caller also provided `into_cache_layer()`/`to_layer()`.
  - Query args are boxed with the `Unit` sentinel in `get`/`peek`/`changes`/`prefetch`/`patch`/`invalidate` exactly like `comp_query`, so a `Unit`-keyed entry read imperatively and declaratively hits the same cache key.
  - `SubItem::map` now maps `Subscription.direct` subscriptions (host listeners such as OpenTUI's). Previously it only replaced `stream`, which direct subscriptions never run, so the mapping was silently skipped and unmapped values reached `update` typed as the mapped `Msg`.
  - `schema_from_json` decodes in a single pass via `Schema::transform_decode_try`: `from_json` runs once per value (was twice: `filter` + `transform`) and failures surface as `SchemaError` with no unreachable `abort`.
- **Added**:
  - `QueryKey::to_layer_effect`, `BoundQuery::{key, prefetch}`.
  - Typed event helpers `ViewBuilder::{on_click, on_input, on_checked, on_key_down, on_submit}` (`on_submit` always prevents navigation) and test drivers `TestRoot::{fire_value, fire_checked, fire_key}`.
  - `FormValidator::validate(state) -> FormReport` with `FormReport::{is_valid, field_view}`: one validation pass answers every field. `FormValidator::{field_view, is_valid}` now delegate to it; each call still re-validates the whole form, so prefer one `FormReport` per `view` when rendering several fields.
  - Command invalidation and optimistic updates: `CmdService::make(invalidates? : (Args) -> Array[QueryTarget], optimistic? : (Args) -> Array[Patch])`, with targets from `QueryKey::{target, entry}` / `BoundQuery::{target, entry, patch}` (a whole query or one keyed entry).
  - `QuerySlot[Props, Model, A, E]` (`QueryKey::slot` / `BoundQuery::slot`): a declarative query handle whose `read(h)` / `read_update(ctx)` return the query's own `AsyncResult[A, E]`, replacing string-keyed `query_result` lookups.
  - `StoryCursor::{loaded, load_failed, keep_pending}` settle a component's queries in a Story through their `QuerySlot`, so the loaded value is type-checked (a Story never runs fetchers).
  - `docs/UPSTREAM_BOUNDARIES.md` classifies every upstream-related behaviour as upstream design, upstream inconsistency, or wrapper issue, with the test pinning each; `UiTesting/soundness_test.mbt` covers Unit values on every boundary and optimistic patch apply/rollback; inference cases 106–110 pin requirement discharge and slot typing.
  - `TestHostEnv` + `run_in_test_host(prog)`: run a TestHost session as one `Effect.gen` without hand-writing a scope/host environment.
  - `ViewNode::relax` / `SubItem::relax` (zero-cost `NoEnv -> R` widening, e.g. a `NoEnv` child row inside a page that needs services).
  - Landmark builders `html_{section, main, header, footer, nav, article, aside}`.
  - `examples/tasks`: a realistic task tracker (typed routes, list/detail component queries with SSR dehydration, command services with invalidation, typed API errors, form validation, Kit tabs/checkbox/dialog, emitting row child component, PubSub server-push subscription), with 5 tests (routes, SSR, full TestHost user flow, Story) and an end-to-end transcript checked by `./scripts/ui-build.sh example`.
  - `FormState` implements `ToJson` / `FromJson`, so Models holding form state can derive JSON codecs.
  - `QueryKey::bind(fetcher)`; `examples/tasks/{ssr, client}` and a real-Chromium E2E of the tasks app (hydration without refetch, validation, create, toggle, filter, confirm dialog, detail, no runtime errors).
  - `UiDevTools.Exclusion` (`tag` / `component` / `subtree`) with `inspector_make_excluding` and `dev_tools_layer_excluding`.
- **Upstream**: `@effect/ui*` snapshot `ec0cf0e` → `dec1ca9` (69 commits), `effect` 4.1.6 → 4.1.7. Regenerated bindings are additive (persistence layer `query_persistence_layer_kvs`, `renderer_slow_phases`, `include_props` SSR option, `SelectOptions`, role `expanded`, `html_files_download`, `dismissal_track_dismissal`, Virtualizer core, custom elements via `browser_host_define_element`), except DevTools `exclude`: upstream widened it to `ReadonlyArray<string | Exclusion>`, which the generator cannot express, so generated `inspector_make` / `dev_tools_layer` lose `exclude` (**Breaking**) and the typed overlays above replace it. The Story `undefined`-message inconsistency is still present upstream at `dec1ca9`.
- **Internal**:
  - Async tests use the standard library's `moonbitlang/core/async` instead of the separate `moonbitlang/async@0.22.10` module (dropped from `moon.mod`). Test-importing packages acknowledge it with `allow-experimental-packages`.
  - Depends on `opraying/effect@0.4.0` (also on `moonbitlang/core/async`), so `moonbitlang/async` is no longer in the dependency graph.
  - The five component constructors (`UiComp::make`, `UiEmitComp::make`, `html_component`, `html_emit_component`, `opentui_make_component`) share `internal/ffi` `ffi_component_make_opts` / `ffi_component_def_opts` / `ffi_schema_or_any` instead of five copies of the same wrapping code.
  - `query_result` reads reuse one cached `AsyncResult.initial(false)` fallback instead of allocating a closure per call; `ViewCtx::child_on` passes its `onEmit` callback without an extra JS wrapper; removed dead code in `test_host_settle`.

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
  - **Command, Query (`@Atom.AsyncResult`), & Subscription (`@State`)**: `CmdDef::make_stream`, shared-singleton `cmd_succeed`, `CmdService` (`make`, `to_layer`, `to_layer_effect`, `issue_match`) + `@UiTesting.StoryCursor::{resolve_service, fail_service}`, `QueryKey::{peek, changes, prefetch, patch}` + self-contained `BoundQuery`, lazy client-only `SubItem::{make, make_keyed}` + `SubItem::{map, from_subscription_ref, from_pubsub, from_atom}`.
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
  - `UiKit`, `UiOpenTui`, `UiOpenTuiTesting`, `UiDevTools`: typed helpers (`typeahead_*`, `kit_button_view`), `opentui_make_component` & `ot_*` builders, `opentui_test_mount_typed`/`opentui_test_layer`, `diff_models`, `server_url`.
- **Verified**: `check-service-keys` (32/32 keys), `check-ref-defaults`, `check-parity` (8/8 packages >=50%), `check-mbt-idioms` (0 ratchet violations), package tests in debug & `--release`, capability inference matrix, standalone `examples/{app,counter-ssr,module}`, Hermes 4-global VM + bytecode v100 check, and SDK consumer smoke test.

