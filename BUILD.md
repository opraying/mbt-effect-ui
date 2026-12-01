# Build, Generate & DX Guide (`opraying/effect-ui`)

How to check, test, generate bindings, verify Hermes bundles, and package consumer SDKs for `opraying/effect-ui@0.8.0`.
Invariants live in [`AGENTS.md`](AGENTS.md). Generator rules live in [`scripts/TRANSLATOR.md`](scripts/TRANSLATOR.md).

## 1. Prerequisites

- MoonBit toolchain (`moon` / `moonc` v0.10.22) and Node.js / Bun.
- npm packages: unified `Effect-TS/effect@4641c9c7` snapshot (`effect`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native`, `@effect/platform-browser`, `@effect/platform-node`), `@opentui/core@0.9.9`, `happy-dom@21.0.4`, `rolldown`, `tsrs`, `typescript`.
- MoonBit deps from `MOON_HOME` registry: `opraying/effect@0.8.0`, `opraying/reactive@0.1.0`. Async tests use the standard library's `moonbitlang/core/async` (experimental; acknowledged via `allow-experimental-packages` in each test-importing `moon.pkg`).

```bash
./scripts/effect-ui-build.sh setup
```

## 2. Unified CLI and forced recipes

| Command | Role |
| --- | --- |
| `./scripts/effect-ui-build.sh setup` | Install npm dependencies (`bun install --frozen-lockfile --ignore-scripts`, npm fallback). |
| `./scripts/effect-ui-build.sh generate [Pkg ...] [--with-deps] [-j N] [--force] [--check]` | Regenerate `*.generated.mbt` (`tsrs-ir` + `gen-ui`). |
| `./scripts/effect-ui-build.sh check [Pkg ...]` | One `moon check --deny-warn --target js`. |
| `./scripts/effect-ui-build.sh test [args...]` | Run `moon test --target js` across all packages (loads `scripts/opentui-stub.mjs` for Node React Native asset stubs). |
| `./scripts/effect-ui-build.sh build <path>` / `run <path>` | `moon build` / `moon run` with `--target js`. |
| `./scripts/effect-ui-build.sh pack [--generate] [--check]` | Stage consumer tarball `_release/effect-ui-<version>.tar.gz`. |
| `./scripts/effect-ui-build.sh extern-abi` | Lint `extern "js"` ABI compliance across all `.mbt` files. |
| `./scripts/effect-ui-build.sh ref-defaults` | Verify `UpstreamReference` defaults against live JS modules. |
| `./scripts/effect-ui-build.sh inference` | Run the capability inference test matrix. |
| `./scripts/effect-ui-build.sh infer-env` / `check-infer-env` | Run / self-test capability bound inference (`infer-env.mjs`). |
| `./scripts/effect-ui-build.sh example` | Build & run `examples/app`, `examples/counter-ssr`, `examples/tasks`, and `examples/module` (`tsc`). |
| `./scripts/effect-ui-build.sh hermes` | Rolldown neutral IIFE of `examples/app`, 4-global VM check, and `hermesc` bytecode v100 verification (when `hermesc` is on `PATH`). |
| `./scripts/effect-ui-build.sh browser-e2e` | Run SSR + Rolldown client hydration E2E in Real Headless Chromium via `opraying/playwright` (`scripts/test-browser-e2e.sh`). |
| `./scripts/effect-ui-build.sh parity [--check]` | Check export-name coverage against `effect/ui*` and `@effect/ui-*`. |
| `./scripts/effect-ui-build.sh publish-check` | Tree, ABI, generated freshness, 0-warning check, and `.moonignore` archive check. |
| `./scripts/effect-ui-build.sh fmt` / `fmt-check` | Format / check MoonBit formatting on hand-written code. |

| # | Situation | Command |
| --- | --- | --- |
| **R1** | One package after a generator edit | `./scripts/effect-ui-build.sh generate <Pkg> --with-deps` then `check` |
| **R2** | All generated files | `./scripts/effect-ui-build.sh generate` then `check` |
| **R3** | 0-warning check | `./scripts/effect-ui-build.sh check` |
| **R4** | Runtime tests | `./scripts/effect-ui-build.sh test` or `test --release` |
| **R5** | Tree, ABI, idioms, fmt, ref-defaults, inference, parity | `./scripts/check-tree.sh` and `./scripts/effect-ui-build.sh` gates |
| **R6** | Full gate, once | `./scripts/ci.sh` |
| **R7** | Consumer tarball & workspace smoke | `./scripts/effect-ui-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` |
| **R14** | Bypass the IR cache | `./scripts/effect-ui-build.sh generate --force` |
| **R15** | Regenerate a single package | `./scripts/effect-ui-build.sh generate <Pkg>` |

## 3. Excluded Modules

- Build plugins (`HtmlServerVite`, `MarkdownVite`, `DevToolsVite`, `NativeMetro`, `NativeVitest`) and ambient virtual modules (`MarkdownContent`, `HtmlServerViteDocument`, `@effect/ui-native/assets`) stay excluded in `scripts/ui-manifest.mjs`.
- `effect` and `@effect/*` remain bound by `opraying/effect@0.8.0`; `scripts/effect-manifest.mjs` provides only compile-time type mapping.
