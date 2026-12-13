# effect-ui (`mbt-effect-ui`)

Effect-TS UI (`effect/ui/*`, `effect/ui/kit/*`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native`) for MoonBit (`opraying/effect-ui`, `js` target) built on `opraying/effect`. Components, views, queries, and services are the upstream JS objects themselves; no second runtime and no `opraying/js` dependency.

## Layout

| Path | Role |
| --- | --- |
| `internal/ffi/ffi.mbt` | Shared module-private `extern "js"` helpers and `ffi_box_msg`/`ffi_unbox_msg` Unit sentinel boxing |
| `UiReactive/` | Pure hand-written opt-in fine-grained reactive bridge over `opraying/reactive` |
| `Ui/`, `UiHtml/`, `UiKit/`, `UiDevTools/`, `UiOpenTui/`, `UiNative/`, `UiNativeKit/`, `Ui*Testing/` | Generated packages (`<Pkg>/*.generated.mbt` symlinks) + hand-written overlays |
| `generated/` | `opraying/mbt-generated` submodule (branch `effect-ui`); `<Pkg>/*.generated.mbt` are tracked relative symlinks |
| `examples/`, `tests/` | `examples/{app,counter-ssr,tasks,module}`; `tests/{infer-env,inference}` |
| `scripts/` | `effect-ui-build.sh`, `ci.sh`, `check-tree.sh`, `gen-ui.mjs`, `ui-manifest.mjs`, `tsrs-ir.mjs`, `abi.mjs`, `check-extern-abi.mjs`, `check-service-keys.mjs`, `check-mbt-idioms.mjs`, `test-browser-e2e.sh`, `pack-sdk.sh`, `TRANSLATOR.md` |
| `BUILD.md`, `README.md`, `docs/UPSTREAM_BOUNDARIES.md` | Build cookbook, human introduction, and upstream triage log |

## Invariants

- **Generated bindings**: Stubs live in the `generated/` submodule (`opraying/mbt-generated`, branch `effect-ui`) and are linked as tracked `<Pkg>/*.generated.mbt` symlinks (`*/pkg.generated.mbti` is tracked). Never edit generated files by hand; after regenerating, commit inside `generated/` and bump the submodule pointer.
- **Boxing & requirement soundness**: Every MoonBit value handed to JS as a message, event, or Command result goes through `@ffi.box_value` (upstream treats `undefined`/`()` as "no message"). Never drop or invent component/Effect requirement types; mirror `@Effect` (`provide`, `provide_some(layer, proof)`) and add an inference test case per new discharge path.
- **Scope & dependency boundaries**: Core packages match upstream `effect/ui*`/`@effect/ui-*` strictly (opt-in fine-grained reactivity stays in `UiReactive/`). Zero `opraying/js` dependency (DOM handles live in `UiHtml/dom_handles.mbt`), zero non-test `moonbitlang/core/async` in library packages, and zero stray `.ts`/`.js`/`.mts`/`.cjs` outside `examples/module/consumer.ts`. Build plugins/ambient modules stay in `SKIP_UI_SPECS`.
- **Service keys, `#module`, idioms & upstream triage**: `scripts/check-service-keys.mjs` verifies all runtime `.key` matches; `#module` is only for callable exports; `scripts/check-mbt-idioms.mjs` keeps the ratchet at 0; record upstream findings in `docs/UPSTREAM_BOUNDARIES.md`.
- **ESM import & bundler hygiene (bundled + direct Node/Bun)**: Bind callable functions from required `effect/*` and `effect/ui/*` subpaths with static `#module("<subpath>")` named imports for clean bundler tree-shaking (Rolldown/Vite/esbuild) and direct unbundled Node/Bun execution; reserve dynamic `import()` strictly for optional peer deps (`happy-dom`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native`) and non-callable constant/`new Class()` exports. In `internal/ffi`, never run eager top-level `extern "js"` / `#module` calls or `Map([])` allocations—use lazy `Ref[T?] = { val: None }` caches so unused subpaths (e.g. `effect/SchemaRepresentation`, router commands) stay tree-shakeable.
- **Single-process checking & loop bans**: Always run `./scripts/effect-ui-build.sh check` (one `moon check --deny-warn --target js`). Never loop `for p in ...; moon check "$p"` or `generate "$p"`, never `rm -rf _build` first, and never run `ci.sh` per file save.
- **No machine-local paths or credentials**: Resolve tools via `PATH`, `MOON_HOME`, `HERMESC`/`HERMES_KIT_DIR`, and `API_BASELINE_DIR`.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Regenerate one package after generator edit | `./scripts/effect-ui-build.sh generate <Pkg> --with-deps` then `check` | per-pkg `generate` loops; `ci.sh` |
| R2 | Regenerate all generated bindings | `./scripts/effect-ui-build.sh generate` then `check` | deleting `_build/tsrs-ir.json` |
| R3 | Whole-module 0-warning check | `./scripts/effect-ui-build.sh check` | `for p in ...; moon check` |
| R4 | Runtime tests (debug and release) | `./scripts/effect-ui-build.sh test` / `test --release` | — |
| R5 | Tree, ABI, idioms, fmt, ref-defaults, inference, parity | `./scripts/check-tree.sh` and `./scripts/effect-ui-build.sh` gates | skipping `--check` |
| R6 | Full CI gate (**once** at end) | `./scripts/ci.sh` | running `ci.sh` per save |
| R7 | SDK tarball & standalone workspace consumer | `./scripts/effect-ui-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` | packing without `--check` |
| R8 | Inference + `infer-env` | `./scripts/effect-ui-build.sh check-infer-env` and `inference` | — |
| R9 | Examples & `.d.ts` TypeScript consumer | `./scripts/effect-ui-build.sh example` | — |
| R10 | Neutral bundle & Hermes bytecode | `./scripts/effect-ui-build.sh hermes` | — |
| R11 | Real Chromium SSR/hydration browser E2E | `./scripts/effect-ui-build.sh browser-e2e` | — |
| R14 | Force regeneration bypassing `_build/tsrs-ir.json` | `./scripts/effect-ui-build.sh generate --force` | `rm -rf _build` |
| R15 | Refresh one upstream package | `./scripts/effect-ui-build.sh generate <Pkg>` | full `gen-ui` run |

## Guardrails

- **Write-if-changed**: `gen-ui.mjs` formats `.mbt` output via `moonfmt`, writes into `generated/<Pkg>/` only on change, and preserves `<Pkg>/*.generated.mbt` symlinks so warm `moon check` stays incremental.
- **moonfmt is canonical**: `effect-ui-build.sh generate` ends with `scripts/check-fmt.sh write`, so `generated/**/*.generated.mbt` and every `moon.pkg` it rewrites are moonfmt output; `check-fmt.sh` (CI step 1c2) checks them too.
- **IR cache**: `tsrs-ir.mjs` caches `_build/tsrs-ir.json`; pass `--force` (`R14`) rather than deleting `_build/`.
- **Regression check**: After modifying build or generator scripts, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --only effect-ui`.

## Workspace, Temp Artifacts & Release

- **Shared external workspace (`mbt-workspace`)**: Develop, check, and test this repo as a member of the shared external workspace (`source "$HOME/.cache/mbt/workspaces/core/env.sh"`, initialized via `mbt-workspace ws init`) so all 32 `opraying/*` modules and consumers share one external `_build/` + `ccache`. Do not create or commit in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene` enforces zero in-repo build artifacts); committed `moon.mod` keeps registry version pins only (never `path =` or machine-local paths).
- **Project-local temp & verification artifacts (`scratchpad/`)**: Place all agent-generated temporary files, verification logs, screenshots, recordings, and one-off scripts inside this repo's gitignored & `.moonignore`d `scratchpad/` directory — **never** write to `/tmp`, `$TMPDIR`, or `$HOME`. Never import from or commit `scratchpad/`.
- **Zero-bump daily dev & milestone releases**: Do **not** manually bump `version` in `moon.mod`, edit `pub fn version()`, tag `v*`, or run `moon publish` after edits. Use Conventional Commits (`feat:`, `fix:`, `feat!:` / `BREAKING CHANGE:` for public API removals or signature changes, `docs:`/`test:`/`chore:` for non-release commits) and keep `pkg.generated.mbti` synced (`moon info`). Versioning (`0.x`: breaking → minor, feat/fix → patch), `CHANGELOG.md`, downstream `moon work sync` pins, isolated `MOON_WORK=off` registry gate + `ci package-audit`, consumer acceptance (`holt`, `verx-studio`, `design-studio`), and publishing are automated at milestones via `mbt-workspace` (`milestone plan` → `milestone run` → `milestone remote`; see `mbt-workspace/RELEASE_FLOW.md`).
