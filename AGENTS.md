# effect-ui (`mbt-effect-ui`)

Effect-TS UI (`effect/ui/*`, `effect/ui/kit/*`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native` at upstream `Effect-TS/effect@4641c9c7`) for MoonBit: `opraying/effect-ui@0.8.0`, built on `opraying/effect@0.8.0`. MoonBit compiles **to JS**. Components, views, shared atoms, queries, routers, and Effect services are the upstream JavaScript objects themselves with phantom `Effect` parameters. There is no second runtime and no `opraying/js` dependency.

Sibling conventions follow `mbt-effect` / `mbt-agent`.

## Layout

| Path | Role |
| --- | --- |
| `internal/ffi/ffi.mbt` | Shared `extern "js"` helpers (module-private), cached `ffi_schema_any()`, `ffi_parse_json_safe()`, `ffi_component_def_attach_ext()`, frozen `Unit` sentinel boxing (`ffi_box_msg`/`ffi_unbox_msg`). Marshaling calls npm `effect`. |
| `Ui/` | Generated bindings for `effect/ui/*` (19 modules including `UiAtom`) + overlays (`view.mbt` incl. `ElemRef[N]`/`PreventDefault`/`KeepAliveScope`/`DomEventPayload` selection+clipboard+files, `command_query_sub.mbt` incl. `CmdMode`/`CmdService`/`IssuedCmd::skip_on_restore`/`QueryKey`/`BoundQuery`/`StreamQueryKey`/`CompQuery`/`QueryPersistence`/`SubItem`, `component.mbt` incl. `schema_from_json()`/`CompLogic`/`UiEmitComp`/`child_on`/`provide_query`/`reads?`/`keep_alive?`, `atom_feature_virtualizer.mbt` incl. `UiAtom`/`Feature`/`Virtualizer`/`Root`/`SlowPhase`, `route_validation_head.mbt` incl. `TypedRoutes::{href,push,replace}`/`RouterStack`/`router_settled_sub`/`router_blocked_on_sub`/`FormValidator`/`FieldView`) |
| `UiTesting/` | Generated bindings for `effect/ui/testing/*` (8 modules) + overlay (`story_play.mbt`: pure-MoonBit `test_host_settle`, `TestRoot`, `Locator`, `StoryCursor::{start,explore,check,props,given,resolve_cmd,resolve_service,fail_service,expect_has_cmd}`, `SceneCursor`, `UiCase`, `PlayCursor::{from_case,custom}`) |
| `UiHtml/` | Generated bindings for `effect/ui/html/*` (16 modules) + overlays (`dom_handles.mbt`, `html.mbt` prefix-free `component`/`emit_component`/`div`/`button`/`img`/`fieldset`/`legend`/`define_element`/`select_range`/`HtmlFiles::download`/`payload_files`/`focus`/`blur`/`measure`, `host_ssr_cmd_sub.mbt` incl. `SsrResult::{failures,has_failures}` and typed `UiHtmlMountError`) |
| `UiHtmlTesting/` | Generated bindings for `effect/ui/html/testing/*` (11 modules) + overlay (`ssr_play.mbt`: `HappyDomWindow` via `Effect.acquireRelease`, `ssr_verify_typed` returning `SsrError`, `HtmlLocator::role(expanded?)`, `BrowserCase::mount`, `HtmlSceneCursor`) |
| `UiKit/` | Generated bindings for `effect/ui/kit/*` (55 modules) + overlays (`kit_helpers.mbt` + `kit_helpers_ext.mbt`: 43 headless widget overlays covering `button`, `checkbox`, `switch`, `tabs`, `dialog`, `collapsible`, `accordion`, `radio_group`, `tooltip`, `popover`, `select`, `progress`, `slider`, `alert_dialog`, `menu`, `menubar`, `context_menu`, `combobox`, `autocomplete`, `calendar`, `range_calendar`, `date_field`, `date_picker`, `drawer`, `navigation_menu`, `number_field`, `otp_field`, `sortable_list`, `scroll_area`, `toolbar`, `toggle`, `toggle_group`, `toast_provider`, `time_field`, `avatar`, `meter`, `separator`, `field`, `fieldset`, `form`, `virtual_list`, `virtual_grid`) |
| `UiOpenTui/` | Generated bindings for `@effect/ui-opentui/*` (5 modules) + overlay (`opentui.mbt`: `component`, `box`, `text`, `scrollbox`, `input`, clipboard helpers, `quit_cmd`) |
| `UiOpenTuiTesting/` | Generated bindings for `@effect/ui-opentui/testing/*` (3 modules) + overlay (`opentui_test_helpers.mbt`: `mount`, `layer`, `OpenTuiPlayCursor`) |
| `UiDevTools/` | Generated bindings for `@effect/ui-devtools/*` (4 modules) + overlay (`devtools.mbt`: `diff_models`, `layer_excluding`, `inspector_make_excluding`, `headless_layer`, `headless_layer_websocket`) |
| `UiNative/` | Generated bindings for `@effect/ui-native/*` (5 modules) + overlay (`native.mbt`: `component`, `emit_component`, `view`, `text`, `scroll`, `input`, `clear_input`, `set_input_selection`, `lookup_node`) |
| `UiNativeKit/` | Generated bindings for `@effect/ui-native/kit/*` (35 modules) + overlay (`native_kit.mbt`: `pressable`, `pan`, `AnimValue`/`AnimTransition`, `virtual_list`, `stack`, `modal`, `safe_area`, `drawer`, `image`, `refresh_control`, `activity_indicator`, `switch_`, `Handler`, `Css*`, `Dynamic`, `Extra`, `Transition`, device APIs) |
| `UiNativeTesting/` | Generated bindings for `@effect/ui-native/testing/*` (1 module) + overlay (`native_testing.mbt`: `TestDevice` helpers) |
| `UiReactive/` | Opt-in fine-grained reactive bridge over `opraying/reactive@0.1.0` (`pub using @Reactive`, `@Ui.SubItem` / `@Stream.Stream` adapters, `scoped_owner`, and zero-VDOM `effect/ui/Mount` DOM binders `bind_elem`/`bind_text`/`bind_attr`/`bind_style`/`bind_class`) |
| `examples/` | `app/` (pure synchronous `TypedRoutes` + `FieldView` Hermes + Node sample), `counter-ssr/` (`UiHtml` SSR + `TestHost`), `tasks/` (realistic task tracker: `app/` library with routes, queries, command services, Kit widgets, tests; `main/` SSR + scripted TestHost transcript), and `module/` (`.d.ts` TypeScript consumer) |
| `tests/` | `infer-env/` and `inference/` capability-inference matrix |
| `scripts/` | `effect-ui-build.sh`, `ci.sh`, `check-tree.sh`, `pack-sdk.sh`, `test-sdk-consumer.sh`, `test-browser-e2e.sh`, `new-app.sh`, `api-snapshot.sh`, `abi.mjs`, `check-extern-abi.mjs`, `check-mbt-idioms.mjs`, `check-fmt.sh`, `tsrs-ir.mjs`, `gen-ui.mjs`, `ui-manifest.mjs`, `effect-manifest.mjs`, `opentui-stub.mjs`, `gen-dts.mjs`, `infer-env.mjs`, `check-*.mjs`, `TRANSLATOR.md` |

## Invariants

- **Boxing invariant.** Every MoonBit value handed to JS as a message, event, or Command result goes through `@ffi.box_value` (the component `update`/`on_emit` unbox it), because upstream reads `undefined` (MoonBit `()`) as "no message". `UiTesting/soundness_test.mbt` pins it.
- **Requirement soundness.** No public fn may drop or invent a component/Effect requirement type. Mirror `@Effect` (`provide` exact, `provide_some(layer, proof)`), and add an inference case under `tests/inference/cases` for each new discharge path.
- **Upstream triage.** Record each upstream-related finding in `docs/UPSTREAM_BOUNDARIES.md` as upstream design, upstream inconsistency, or wrapper, together with the test that pins it.
- **Strictly upstream's scope (core packages).** Core packages `Ui/`..`UiNativeTesting/` cover exactly what `effect/ui*` and `@effect/ui-*` provide (correct FFI + idiomatic MoonBit typed wrappers; no extra core integrations or reimplementations). Opt-in fine-grained reactivity lives strictly in the dedicated `UiReactive/` bridge package on top of `opraying/reactive@0.1.0`.
- **No generated TypeScript or JavaScript in git.** `check-tree.sh` and `ci.sh` fail on any stray `.ts`/`.js`/`.mts`/`.cjs` outside `examples/module/consumer.ts`.
- **Zero `opraying/js` dependency.** DOM types (`DomDocument`, `DomElement`, `WebBlob`, `WebFile`) are `#external` handles in `UiHtml/dom_handles.mbt`.
- **No non-test `moonbitlang/core/async` in library packages.** Library code wraps upstream Effects directly without `async fn` (`check-tree.sh` gate).
- **Excluded build plugins & ambient virtual modules.** `HtmlServerVite`, `MarkdownVite`, `DevToolsVite`, `NativeMetro`, `NativeVitest`, `MarkdownContent`, `HtmlServerViteDocument`, `@effect/ui-native/assets`, and `index.d.ts` barrels stay in `SKIP_UI_SPECS`.
- **Generated bindings are not tracked in git.** `**/*.generated.mbt` is in `.gitignore`, regenerated by `./scripts/effect-ui-build.sh generate`, and shipped via `.moonignore` (`publish-check`). `*/pkg.generated.mbti` IS tracked in git.
- **Service keys match runtime `.key`.** `scripts/check-service-keys.mjs` imports all live modules and fails on any mismatch (`39` keys checked).
- **`#module` is only for callable exports.** Non-function constants and schema values are never bound with 0-arg `#module(...)`; functions taking arguments pass them directly to `#module(...) extern "js" fn ...(opts) = "name"`.
- **Idiom ratchet stays at 0.** `scripts/check-mbt-idioms.mjs` enforces `ArrayView[T]` inputs, `#derive(Eq)`, no `@ffi.Js` in public `.mbti`, and overlay doc headers (`scripts/idiom-ratchet.json`).
- **Single-process checking.** `./scripts/effect-ui-build.sh check` runs one `moon check --deny-warn --target js`.
- **No machine-local paths.** Tools resolve via `PATH`, `MOON_HOME`, `HERMESC` / `HERMES_KIT_DIR`, and `API_BASELINE_DIR`.

## Forced recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Regenerate one package after generator edit | `./scripts/effect-ui-build.sh generate <Pkg> --with-deps` then `check` | per-pkg `generate` loops; `ci.sh` |
| R2 | Regenerate all generated bindings | `./scripts/effect-ui-build.sh generate` then `check` | deleting `_build/tsrs-ir.json` |
| R3 | Whole-module 0-warning check | `./scripts/effect-ui-build.sh check` | `for p in …; moon check` |
| R4 | Runtime tests (debug and release) | `./scripts/effect-ui-build.sh test` / `test --release` | — |
| R5 | Tree, ABI, idioms, fmt, ref-defaults, inference, parity | `./scripts/check-tree.sh` and `./scripts/effect-ui-build.sh` gates | skipping `--check` |
| R6 | Full CI gate (**once** at end) | `./scripts/ci.sh` | running `ci.sh` per save |
| R7 | SDK tarball & standalone workspace consumer | `./scripts/effect-ui-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` | packing without `--check` |
| R8 | Inference + `infer-env` | `./scripts/effect-ui-build.sh check-infer-env` and `inference` | — |
| R9 | Examples & `.d.ts` TypeScript consumer | `./scripts/effect-ui-build.sh example` | — |
| R10 | Neutral bundle & Hermes bytecode | `./scripts/effect-ui-build.sh hermes` | — |
| R11 | Real Chromium SSR/hydration browser E2E | `./scripts/effect-ui-build.sh browser-e2e` | — |
| R14 | Force regeneration bypassing `_build/tsrs-ir.json` | `./scripts/effect-ui-build.sh generate --force` | `rm -rf _build` |
| R15 | Refresh a single upstream package | `./scripts/effect-ui-build.sh generate <Pkg>` | a full `gen-ui` run |

## Emitter and performance guardrails

- **Write-if-changed**: `gen-ui.mjs` formats `.mbt` output via `moonfmt` and skips unchanged writes so warm `moon check` stays incremental.
- **IR cache**: `tsrs-ir.mjs` caches `_build/tsrs-ir.json`. Pass `--force` (R14) rather than deleting `_build/`.
- **Regression check**: After modifying build or generator scripts, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --only effect-ui`.
