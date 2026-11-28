# Build, Generate & DX Guide (`opraying/ui`)

How to check, test, generate bindings, verify Hermes bundles, and package consumer SDKs for `opraying/ui`.
Invariants live in [`AGENTS.md`](AGENTS.md). Generator rules live in [`scripts/TRANSLATOR.md`](scripts/TRANSLATOR.md).

## 1. Prerequisites

- MoonBit toolchain (`moon` / `moonc` v0.10.22) and Node.js / Bun.
- npm packages: `@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui` (`ec0cf0e`), `effect@4.1.6`, `@opentui/core@0.9.9`, `happy-dom@21.0.4`, `rolldown`, `tsrs`, `typescript`.
- MoonBit deps from `MOON_HOME` registry: `opraying/effect@0.3.13`. Async tests use the standard library's `moonbitlang/core/async` (experimental; acknowledged via `allow-experimental-packages` in each test-importing `moon.pkg`).

```bash
./scripts/ui-build.sh setup
```

## 2. Unified CLI and forced recipes

| Command | Role |
| --- | --- |
| `./scripts/ui-build.sh setup` | Install npm dependencies (`bun install --frozen-lockfile --ignore-scripts`, npm fallback). |
| `./scripts/ui-build.sh generate [Pkg ...] [--with-deps] [-j N] [--force] [--check]` | Regenerate `*.generated.mbt` (`tsrs-ir` + `gen-ui`). |
| `./scripts/ui-build.sh check [Pkg ...]` | One `moon check --deny-warn --target js`. |
| `./scripts/ui-build.sh test [args...]` | Run `moon test --target js` across all packages. |
| `./scripts/ui-build.sh build <path>` / `run <path>` | `moon build` / `moon run` with `--target js`. |
| `./scripts/ui-build.sh pack [--generate] [--check]` | Stage consumer tarball `_release/ui-<version>.tar.gz`. |
| `./scripts/ui-build.sh extern-abi` | Lint `extern "js"` ABI compliance across all `.mbt` files. |
| `./scripts/ui-build.sh ref-defaults` | Verify `UpstreamReference` defaults against live JS modules. |
| `./scripts/ui-build.sh inference` | Run the capability inference test matrix. |
| `./scripts/ui-build.sh infer-env` / `check-infer-env` | Run / self-test capability bound inference (`infer-env.mjs`). |
| `./scripts/ui-build.sh example` | Build & run `examples/app`, `examples/counter-ssr`, and `examples/module` (`tsc`). |
| `./scripts/ui-build.sh hermes` | Rolldown neutral IIFE of `examples/app`, 4-global VM check, and `hermesc` bytecode v100 verification. |
| `./scripts/ui-build.sh browser-e2e` | Run SSR + Rolldown client hydration E2E in Real Headless Chromium via `opraying/playwright` (`scripts/test-browser-e2e.sh`). |
| `./scripts/ui-build.sh parity [--check]` | Check export-name coverage against `@effect/ui*`. |
| `./scripts/ui-build.sh publish-check` | Tree, ABI, generated freshness, 0-warning check, and `.moonignore` archive check. |
| `./scripts/ui-build.sh fmt` / `fmt-check` | Format / check MoonBit formatting on hand-written code. |

| # | Situation | Command |
| --- | --- | --- |
| **R1** | One package after a generator edit | `./scripts/ui-build.sh generate <Pkg> --with-deps` then `check` |
| **R2** | All generated files | `./scripts/ui-build.sh generate` then `check` |
| **R3** | 0-warning check | `./scripts/ui-build.sh check` |
| **R4** | Runtime tests | `./scripts/ui-build.sh test` or `test --release` |
| **R5** | Tree, ABI, idioms, fmt, ref-defaults, inference, parity | `./scripts/check-tree.sh` and `./scripts/ui-build.sh` gates |
| **R6** | Full gate, once | `./scripts/ci.sh` |
| **R7** | Consumer tarball & workspace smoke | `./scripts/ui-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` |
| **R14** | Bypass the IR cache | `./scripts/ui-build.sh generate --force` |
| **R15** | Regenerate a single package | `./scripts/ui-build.sh generate <Pkg>` |

## 3. Excluded Modules

- Vite plugins (`HtmlServerVite`, `MarkdownVite`, `DevToolsVite`) and ambient virtual modules (`MarkdownContent`, `HtmlServerViteDocument`) stay excluded in `scripts/ui-manifest.mjs`.
- `effect` and `@effect/*` remain bound by `opraying/effect@0.3.13`; `scripts/effect-manifest.mjs` provides only compile-time type mapping.