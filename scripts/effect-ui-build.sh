#!/usr/bin/env bash
# Unified generate, check, test, build, run, example, hermes, publish-check, and pack CLI for mbt-effect-ui.
#
# Usage:
#   ./scripts/effect-ui-build.sh setup
#   ./scripts/effect-ui-build.sh generate [Pkg ...] [--with-deps] [-j N|--jobs N] [--force] [--check]
#   ./scripts/effect-ui-build.sh check [Pkg ...]
#   ./scripts/effect-ui-build.sh test [moon test args...]
#   ./scripts/effect-ui-build.sh build <path> [args...]
#   ./scripts/effect-ui-build.sh run <path> [-- args...]
#   ./scripts/effect-ui-build.sh pack [--generate] [--check] [-j N]
#   ./scripts/effect-ui-build.sh publish-check
#   ./scripts/effect-ui-build.sh example
#   ./scripts/effect-ui-build.sh hermes
#   ./scripts/effect-ui-build.sh browser-e2e
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

export PATH="${HOME}/.moon/bin:${PATH}"
JS_RUN="${MOON_NODE_OVERRIDE:-node}"
TARGET="${MOON_TARGET:-js}"

usage() {
  cat <<'EOF'
Usage:
  ./scripts/effect-ui-build.sh <command> [args...]

Core commands:
  generate [Pkg ...] [--with-deps] [-j N|--jobs N] [--force] [--check]
                           Run gen-ui (all or named packages).
  check [Pkg ...]          Run ONE `moon check --deny-warn --target js` (whole module or named Pkg ...).
  test [args...]           Run `moon test --target js` (on Node, against @effect/ui* + effect).
  build <path> [args...]   Run `moon build <path> --target js`.
  run <path> [-- args...]  Run `moon run <path> --target js`.
  pack [--generate] [--check] [-j N]
                           Stage consumer SDK tarball under _release/.

Effect & quality commands:
  setup                    Install @effect/ui*, effect, @opentui/core, happy-dom, tsrs, rolldown.
  generated [--check]      Alias for `generate [--check]`.
  extern-abi [args...]     Lint all non-test `extern "js"` signatures against MoonBit JS ABI rules.
  ref-defaults [args...]   Verify generated `UpstreamReference` defaults against live `effect` runtime values.
  inference [case ...]     Run the type-inference matrix (tests/inference/cases), all cases in parallel.
  infer-env [flags] [path] Write missing `fn[R : Has...]` bounds from compiler diagnostics.
                           --prune removes unused bounds, --structs extends environment structs.
  check-infer-env          Self-test of infer-env on tests/infer-env (--update rewrites expected.mbt).
  dts <pkg> <out>          A typed .d.ts for a package with link.js.exports (for TypeScript modules next to it).
  inspect <filter...>      Inspect tsrs-resolved TypeScript types, channels, and exports of Effect/@effect modules.
  example                  Run examples/app and examples/counter-ssr on Node (output compared) and examples/module (.js + .d.ts + tsc).
  hermes                   examples/app -> IIFE (rolldown) -> bare-context run -> Hermes bytecode when hermesc exists.
  browser-e2e              Run real Headless Chromium SSR + client hydration E2E suite via opraying/playwright.
  parity [args...]         Compare upstream TypeScript effect/* exports against MoonBit packages.
  publish-check            Verify tree, extern ABI, generated freshness, 0-warning check, and .moonignore archive.
EOF
}

need_npm() {
  if [[ ! -d node_modules/effect/dist/ui || ! -d node_modules/effect ]]; then
    echo "node_modules/effect/dist/ui is missing: run ./scripts/effect-ui-build.sh setup" >&2
    exit 1
  fi
}

strip_pkg_prefix() {
  local p="$1"
  p="${p#opraying/effect-ui/}"
  p="${p#opraying/ui/}"
  p="${p#effect/}"
  printf '%s\n' "${p}"
}

# hermesc: $HERMESC, then $HERMES_KIT_DIR/bin/hermesc, then PATH. Prints nothing if there is none.
find_hermesc() {
  local candidate="${HERMESC:-}"
  if [[ -z "${candidate}" && -n "${HERMES_KIT_DIR:-}" ]]; then
    candidate="${HERMES_KIT_DIR}/bin/hermesc"
  fi
  if [[ -z "${candidate}" ]] && command -v hermesc >/dev/null 2>&1; then
    candidate="$(command -v hermesc)"
  fi
  if [[ -n "${candidate}" && -x "${candidate}" ]]; then
    printf '%s\n' "${candidate}"
  elif [[ -n "${candidate}" ]]; then
    echo "hermes: ${candidate} is not an executable" >&2
    return 1
  fi
}


run_generate() {
  need_npm
  local check_flag=()
  local pkgs=()
  local do_force=0
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --check)
        check_flag=(--check)
        shift
        ;;
      --with-deps)
        # Accepted for cross-platform CLI parity; gen-effect resolves package graph in one pass.
        shift
        ;;
      --force)
        do_force=1
        shift
        ;;
      -j|--jobs)
        if [[ $# -lt 2 || ! "$2" =~ ^[1-9][0-9]*$ ]]; then
          echo "error: $1 requires a positive integer" >&2
          exit 1
        fi
        # Accepted for cross-platform CLI parity; gen-effect runs in a single fast Node process.
        shift 2
        ;;
      -j*)
        local jval="${1#-j}"
        if [[ ! "${jval}" =~ ^[1-9][0-9]*$ ]]; then
          echo "error: -j requires a positive integer" >&2
          exit 1
        fi
        shift
        ;;
      --jobs=*)
        local jval="${1#--jobs=}"
        if [[ ! "${jval}" =~ ^[1-9][0-9]*$ ]]; then
          echo "error: --jobs requires a positive integer" >&2
          exit 1
        fi
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      --*)
        echo "error: unknown flag for generate: $1" >&2
        exit 1
        ;;
      *)
        pkgs+=("$(strip_pkg_prefix "$1")")
        shift
        ;;
    esac
  done

  if [[ "${do_force}" -eq 1 && ${#check_flag[@]} -eq 0 ]]; then
    node scripts/tsrs-ir.mjs
  fi

  if [[ ${#pkgs[@]} -eq 0 ]]; then
    node scripts/gen-ui.mjs ${check_flag[@]+"${check_flag[@]}"}
  else
    local effect_pkg_args=()
    local p
    for p in "${pkgs[@]}"; do
      effect_pkg_args+=(--pkg "${p}")
    done
    node scripts/gen-ui.mjs "${effect_pkg_args[@]}" ${check_flag[@]+"${check_flag[@]}"}
  fi
  if [[ ${#check_flag[@]} -eq 0 ]]; then
    # moon is layout-sensitive: the formatter's output is the canonical form.
    # Normalise everything the generator wrote (moon.pkg files and
    # generated/**/*.generated.mbt) with moonfmt.
    ./scripts/check-fmt.sh write >/dev/null
  fi
}

cmd="${1:-}"
[[ $# -gt 0 ]] && shift
case "${cmd}" in
  setup)
    if command -v bun >/dev/null 2>&1; then
      bun install --frozen-lockfile --ignore-scripts
    elif command -v npm >/dev/null 2>&1; then
      npm install --ignore-scripts --legacy-peer-deps --no-audit --no-fund
    else
      echo "error: neither bun nor npm is on PATH" >&2
      exit 1
    fi
    ;;
  generate|generated)
    run_generate "$@"
    ;;
  check)
    PKGS=()
    for a in "$@"; do
      case "$a" in
        -h|--help) usage; exit 0 ;;
        *) PKGS+=("$(strip_pkg_prefix "$a")") ;;
      esac
    done
    if [[ ${#PKGS[@]} -eq 0 ]]; then
      # One moon process. A sibling moon.work may also contain opraying/effect;
      # pass only this module's packages so that check does not rebuild effect tests.
      while IFS= read -r pkg; do
        PKGS+=("${pkg}")
      done < <(find . -name moon.pkg -not -path './_build/*' -not -path './node_modules/*' -not -path './.mooncakes/*' -not -path './tests/inference/*' -not -path './tests/infer-env/*' | sed 's|/moon.pkg$||; s|^\./||' | sort)
    fi
    moon check --deny-warn --target "${TARGET}" "${PKGS[@]}"
    ;;
  extern-abi)
    node scripts/check-extern-abi.mjs "$@"
    ;;
  ref-defaults)
    need_npm
    node scripts/check-ref-defaults.mjs "$@"
    ;;
  test)
    need_npm
    NODE_OPTIONS="--import=${REPO_ROOT}/scripts/opentui-stub.mjs ${NODE_OPTIONS:-}" moon test --target "${TARGET}" "$@"
    ;;
  build)
    if [[ $# -eq 0 ]]; then
      echo "error: build requires <path>" >&2
      exit 1
    fi
    if [[ "$1" == "-h" || "$1" == "--help" ]]; then
      usage
      exit 0
    fi
    moon build "$@" --target "${TARGET}"
    ;;
  run)
    if [[ $# -eq 0 ]]; then
      echo "error: run requires <path>" >&2
      exit 1
    fi
    if [[ "$1" == "-h" || "$1" == "--help" ]]; then
      usage
      exit 0
    fi
    moon run "$@" --target "${TARGET}"
    ;;
  inference)
    node scripts/check-inference.mjs "$@"
    ;;
  infer-env)
    node scripts/infer-env.mjs "$@"
    ;;
  check-infer-env)
    node scripts/check-infer-env.mjs "$@"
    ;;
  dts)
    moon info --target "${TARGET}" >/dev/null
    node scripts/gen-dts.mjs "$@"
    ;;
  inspect)
    need_npm
    node scripts/tsrs-ir.mjs "$@"
    ;;
  parity)
    need_npm
    node scripts/check-parity.mjs "$@"
    ;;
  example)
    need_npm
    moon build examples/app examples/counter-ssr examples/module examples/tasks/main --target "${TARGET}" --release
    out="_build/js/release/build/examples"
    "${JS_RUN}" "${out}/app/app.js" | diff -u examples/app/expected.txt -
    echo "example: examples/app prints examples/app/expected.txt"
    "${JS_RUN}" "${out}/counter-ssr/counter-ssr.js" | diff -u examples/counter-ssr/expected.txt -
    echo "example: examples/counter-ssr prints examples/counter-ssr/expected.txt"
    "${JS_RUN}" "${out}/tasks/main/main.js" | diff -u examples/tasks/main/expected.txt -
    echo "example: examples/tasks/main prints examples/tasks/main/expected.txt"
    moon info --target "${TARGET}" >/dev/null
    mkdir -p examples/module/dist
    cp "${out}/module/module.js" examples/module/dist/ui-greeting.js
    node scripts/gen-dts.mjs examples/module examples/module/dist/ui-greeting.d.ts
    node examples/module/consumer.ts
    npx --no-install tsc -p .
    echo "example: consumer.ts type-checks against ui-greeting.d.ts"
    ;;
  hermes)
    need_npm
    moon build examples/app --target "${TARGET}" --release
    for app_name in app; do
      mkdir -p "examples/${app_name}/dist"
      bundle="examples/${app_name}/dist/${app_name}.bundle.js"
      node_modules/.bin/rolldown "_build/js/release/build/examples/${app_name}/${app_name}.js" \
        --format iife --platform neutral --minify --file "${bundle}" >/dev/null
      echo "hermes: ${bundle} ($(wc -c <"${bundle}" | tr -d ' ') bytes, one IIFE)"
      node scripts/check-bundle.mjs "${bundle}" "examples/${app_name}/expected.txt"
    done
    hermesc="$(find_hermesc)"
    if [[ -z "${hermesc}" ]]; then
      echo "hermes: SKIPPED the bytecode step: no hermesc (set HERMESC, or HERMES_KIT_DIR to a kit with bin/hermesc, or put hermesc on PATH)"
      exit 0
    fi
    for app_name in app; do
      bundle="examples/${app_name}/dist/${app_name}.bundle.js"
      hbc="examples/${app_name}/dist/${app_name}.hbc"
      "${hermesc}" -O -emit-binary -out "${hbc}" "${bundle}"
      # A Hermes bytecode file starts with the magic c61fbc03c103191f, then the version (little endian).
      header="$(od -An -tx1 -N12 "${hbc}" | tr -d ' \n')"
      if [[ "${header:0:16}" != "c61fbc03c103191f" ]]; then
        echo "hermes: ${hbc} is not Hermes bytecode (header ${header})" >&2
        exit 1
      fi
      version=$((16#${header:22:2}${header:20:2}${header:18:2}${header:16:2}))
      if [[ "${version}" != "100" ]]; then
        echo "hermes: ${hbc} is bytecode version ${version}, expected 100" >&2
        exit 1
      fi
      echo "hermes: ${hbc} ($(wc -c <"${hbc}" | tr -d ' ') bytes) is Hermes bytecode version ${version}"
    done
    ;;
  publish-check)
    ./scripts/check-tree.sh
    "$0" extern-abi
    "$0" generate --check
    "$0" check
    list="$(moon package --list --target-dir _build/publish-check 2>&1)"
    if grep -E '^(examples|tests|node_modules|scripts|\.zed|\.direnv|\.mooncakes|_build|_cache|_release|scratchpad)/|(^|/)pkg\.generated\.mbti$|(^|/)\.DS_Store$|^(bun\.lock|package\.json|package-lock\.json|tsconfig\.json|flake\.nix|flake\.lock|\.envrc)$' <<<"${list}" >&2; then
      echo "error: archive would ship excluded files (see .moonignore)" >&2
      exit 1
    fi
    n_gen="$(awk '/\.generated\.mbt$/{n++} END{print n+0}' <<<"${list}")"
    expected_gen="$(find . -maxdepth 2 -name '*.generated.mbt' ! -path './examples/*' ! -path './tests/*' ! -path './_build/*' | wc -l | tr -d ' ')"
    if [[ "${expected_gen}" -gt 0 && "${n_gen}" -ne "${expected_gen}" ]]; then
      echo "error: archive ships ${n_gen} of ${expected_gen} generated library files" >&2
      exit 1
    fi
    echo "publish-check: ok (${n_gen} generated files, $(awk '/^[A-Za-z_.\/-]+$/{n++} END{print n+0}' <<<"${list}") files in the archive)"
    ;;
  pack)
    ./scripts/pack-sdk.sh "$@"
    ;;
  fmt)
    ./scripts/check-fmt.sh write
    ;;
  fmt-check)
    ./scripts/check-fmt.sh check
    ;;
  browser-e2e)
    ./scripts/test-browser-e2e.sh "$@"
    ;;
  -h | --help | help | "")
    usage
    ;;
  *)
    echo "unknown command: ${cmd}" >&2
    usage >&2
    exit 2
    ;;
esac