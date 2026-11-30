# effect-ui (`mbt-effect-ui`)

Effect-TS UI (`@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui` at upstream `dec1ca9`) for MoonBit: `opraying/effect-ui`, built on `opraying/effect@0.7.2`. MoonBit compiles **to JS**. Components, views, queries, routers, and Effect services are the upstream JavaScript objects themselves with phantom `Effect` parameters. There is no second runtime and no `opraying/js` dependency.

Sibling conventions follow `mbt-effect` / `mbt-agent`.

## Layout

| Path | Role |
| --- | --- |
| `internal/ffi/ffi.mbt` | Shared `extern "js"` helpers (module-private), cached `ffi_schema_any()`, `ffi_parse_json_safe()`, frozen `Unit` sentinel boxing (`ffi_box_msg`/`ffi_unbox_msg`). Marshaling calls npm `effect`. |
| `Ui/` | Generated bindings for `@effect/ui/*` (15 modules) + overlays (`view.mbt` incl. `ElemRef[N]`/`PreventDefault`/`ViewCtx::query_result`, `command_query_sub.mbt` incl. `CmdMode`/`CmdService`/`QueryKey`/`BoundQuery`/`CompQuery`/`SubItem`, `component.mbt` incl. `schema_from_json()`/`UiEmitComp`/`child_on`/`provide_query`, `route_validation_head.mbt` incl. `TypedRoutes`/`FormValidator`/`FieldView`) |
| `UiTesting/` | Generated bindings for `@effect/ui/testing/*` (7 modules) + overlay (`story_play.mbt`: pure-MoonBit `test_host_settle`, `TestRoot`, `StoryCursor::{resolve_cmd, resolve_service, fail_service}`) |
| `UiHtml/` | Generated bindings for `@effect/ui/html/*` (16 modules) + overlays (`dom_handles.mbt`, `html.mbt` incl. `html_focus`/`html_blur`/`html_measure`/`html_h3`/`html_output`, `host_ssr_cmd_sub.mbt` incl. typed `UiHtmlMountError`) |
| `UiHtmlTesting/` | Generated bindings for `@effect/ui/html/testing/*` (9 modules) + overlay (`ssr_play.mbt`: `HappyDomWindow` via `Effect.acquireRelease`, `ssr_verify_typed` returning `SsrError`) |
| `UiKit/` | Generated bindings for `@effect/ui-kit/*` (49 modules) + overlay (`kit_helpers.mbt`: headless `kit_checkbox`, `kit_switch`, `kit_tabs`, `kit_dialog`, `kit_collapsible`, `kit_accordion`, `kit_accordion_item`, `kit_radio_group`, `kit_tooltip`, `kit_popover`, `kit_select`, `kit_progress`, `kit_slider`, `TypeaheadState`) |
| `UiOpenTui/` | Generated bindings for `@effect/ui-opentui/*` (5 modules) + overlay (`opentui.mbt`) |
| `UiOpenTuiTesting/` | Generated bindings for `@effect/ui-opentui/testing/*` (2 modules) + overlay (`opentui_test_helpers.mbt`) |
| `UiDevTools/` | Generated bindings for `@effect/ui-devtools/*` (4 modules) + overlay (`devtools.mbt`: zero-stringify `@Schema.json_to_unknown`) |
| `UiReactive/` | Opt-in fine-grained reactive bridge over `opraying/reactive@0.1.0` (`pub using @Reactive`, `@Ui.SubItem` / `@Stream.Stream` adapters, `scoped_owner`, and zero-VDOM `@effect/ui/Mount` DOM binders `bind_elem`/`bind_text`/`bind_attr`/`bind_style`/`bind_class`) |
| `examples/` | `app/` (pure synchronous `TypedRoutes` + `FieldView` Hermes + Node sample), `counter-ssr/` (`UiHtml` SSR + `TestHost`), `tasks/` (realistic task tracker: `app/` library with routes, queries, command services, Kit widgets, tests; `main/` SSR + scripted TestHost transcript), and `module/` (`.d.ts` TypeScript consumer) |
| `tests/` | `infer-env/` and `inference/` capability-inference matrix |
| `scripts/` | `effect-ui-build.sh`, `ci.sh`, `check-tree.sh`, `pack-sdk.sh`, `test-sdk-consumer.sh`, `test-browser-e2e.sh`, `new-app.sh`, `api-snapshot.sh`, `abi.mjs`, `check-extern-abi.mjs`, `check-mbt-idioms.mjs`, `check-fmt.sh`, `tsrs-ir.mjs`, `gen-ui.mjs`, `ui-manifest.mjs`, `effect-manifest.mjs`, `opentui-stub.mjs`, `gen-dts.mjs`, `infer-env.mjs`, `check-*.mjs`, `TRANSLATOR.md` |

## Invariants

- **Boxing invariant.** Every MoonBit value handed to JS as a message, event, or Command result goes through `@ffi.box_value` (the component `update`/`on_emit` unbox it), because upstream reads `undefined` (MoonBit `()`) as "no message". `UiTesting/soundness_test.mbt` pins it.
- **Requirement soundness.** No public fn may drop or invent a component/Effect requirement type. Mirror `@Effect` (`provide` exact, `provide_some(layer, proof)`), and add an inference case under `tests/inference/cases` for each new discharge path.
- **Upstream triage.** Record each upstream-related finding in `docs/UPSTREAM_BOUNDARIES.md` as upstream design, upstream inconsistency, or wrapper, together with the test that pins it.
- **Strictly upstream's scope (core packages).** Core packages `Ui/`..`UiDevTools/` cover exactly what `@effect/ui*` provides (correct FFI + idiomatic MoonBit typed wrappers; no extra core integrations or reimplementations). Opt-in fine-grained reactivity lives strictly in the dedicated `UiReactive/` bridge package on top of `opraying/reactive@0.1.0`.
- **No generated TypeScript or JavaScript in git.** `check-tree.sh` and `ci.sh` fail on any stray `.ts`/`.js`/`.mts`/`.cjs` outside `examples/module/consumer.ts`.
- **Zero `opraying/js` dependency.** DOM types (`DomDocument`, `DomElement`, `WebBlob`, `WebFile`) are `#external` handles in `UiHtml/dom_handles.mbt`.
- **No non-test `moonbitlang/core/async` in library packages.** Library code wraps upstream Effects directly without `async fn` (`check-tree.sh` gate).
- **Excluded Vite plugins & ambient virtual modules.** `HtmlServerVite`, `MarkdownVite`, `DevToolsVite`, `MarkdownContent`, `HtmlServerViteDocument`, and `index.d.ts` barrels stay in `SKIP_UI_SPECS`.
- **Generated bindings are not tracked in git.** `**/*.generated.mbt` is in `.gitignore`, regenerated by `./scripts/effect-ui-build.sh generate`, and shipped via `.moonignore` (`publish-check`). `*/pkg.generated.mbti` IS tracked in git.
- **Service keys match runtime `.key`.** `scripts/check-service-keys.mjs` imports all live modules and fails on any mismatch (`32` keys checked).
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