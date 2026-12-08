#!/usr/bin/env bash
# Main gate. Run once at the end of a change, not in a save loop.
#
# The Hermes bytecode step needs hermesc: HERMESC=<path>, or HERMES_KIT_DIR=<kit with bin/hermesc>,
# or hermesc on PATH. Without one that step is skipped (and says so).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# opraying/* dependencies resolve from the self-hosted local registry when it
# is checked out beside this repo (same layout as the other mbt-* repos).
registry_env="$(cd ../.. && pwd)/mbt-platforms/local-registry/env.sh"
if [[ -z "${MOON_HOME:-}" && -f "${registry_env}" ]]; then
  # shellcheck source=/dev/null
  source "${registry_env}"
fi

echo "==> 0. npm side (@effect/ui*, effect, typescript, rolldown)"
[[ -d node_modules/effect/dist/ui && -x node_modules/.bin/rolldown ]] || ./scripts/effect-ui-build.sh setup

echo "==> 1. generate (write-if-changed; recreates untracked bindings on a cold checkout)"
./scripts/effect-ui-build.sh generate

echo "==> 1b. extern \"js\" ABI lint (scripts/check-extern-abi.mjs)"
./scripts/effect-ui-build.sh extern-abi

echo "==> 1c. MoonBit idiom & overlay ratchet (scripts/check-mbt-idioms.mjs)"
node scripts/check-mbt-idioms.mjs

echo "==> 1c2. moonfmt (tracked MoonBit sources)"
./scripts/check-fmt.sh

echo "==> 1d. UpstreamReference default drift check (scripts/check-ref-defaults.mjs)"
./scripts/effect-ui-build.sh ref-defaults

echo "==> 1d2. service key audit (generated service_id/reference_id == runtime .key)"
node scripts/check-service-keys.mjs

echo "==> 1e. tree integrity (scripts/check-tree.sh)"
./scripts/check-tree.sh

echo "==> 2. whole-module 0-warning check (one moon process)"
./scripts/effect-ui-build.sh check

echo "==> 3. package tests (on Node against @effect/ui* + effect)"
./scripts/effect-ui-build.sh test

echo "==> 4. the same tests in release mode (the JS ABI the bindings rely on)"
./scripts/effect-ui-build.sh test --release

echo "==> 5. type-inference matrix"
./scripts/effect-ui-build.sh inference

echo "==> 6. infer-env self-test"
./scripts/effect-ui-build.sh check-infer-env

echo "==> 7. examples: pure MoonBit apps on Node; MoonBit module used from TypeScript"
./scripts/effect-ui-build.sh example

echo "==> 8. no TypeScript or JavaScript is generated into the repository"
# (files on disk that git does not ignore; examples/module/consumer.ts is the hand-written TypeScript side)
stray="$(git ls-files --cached --others --exclude-standard -- '*.ts' '*.js' '*.mts' '*.cjs' | while read -r f; do [[ -e "$f" ]] && echo "$f"; done | grep -v '^examples/module/consumer\.ts$' || true)"
if [[ -n "${stray}" ]]; then
  echo "unexpected TypeScript / JavaScript sources:" >&2
  echo "${stray}" >&2
  exit 1
fi

echo "==> 9. one IIFE bundle, run in a bare context, compiled to Hermes bytecode"
./scripts/effect-ui-build.sh hermes

echo "==> 9b. browser E2E (Headless Chromium via opraying/playwright)"
UI_REQUIRE_BROWSER=1 ./scripts/effect-ui-build.sh browser-e2e

echo "==> 10. .moonignore packaging check"
./scripts/effect-ui-build.sh publish-check

echo "==> 11. TypeScript <-> MoonBit API parity & module classification gate"
./scripts/effect-ui-build.sh parity --check

baseline="${API_BASELINE_DIR:-}"
VERSION="$(sed -n 's/^version *= *"\([^"]*\)".*/\1/p' moon.mod | head -1)"
if [[ -z "$baseline" ]]; then
  cand="$(cd ../.. && pwd)/mbt-platforms/api-baselines/effect-ui/${VERSION}"
  if [[ -d "$cand" ]]; then
    baseline="$cand"
  else
    common_dir="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
    primary_root="${common_dir%/.git}"
    if [[ -n "$primary_root" && -d "$primary_root/../../mbt-platforms/api-baselines/effect-ui/${VERSION}" ]]; then
      baseline="$(cd "$primary_root/../.." && pwd)/mbt-platforms/api-baselines/effect-ui/${VERSION}"
    else
      baseline="$cand"
    fi
  fi
fi
# An unreleased version has no baseline yet: diff against the newest earlier release instead.
# A removal there is allowed only when the top CHANGELOG entry declares it (**Breaking**), so a
# hand-written overlay cannot silently take over (and drop) a generated function.
if [[ ! -d "$baseline" && -d "$(dirname "$baseline")" ]]; then
  prev="$( (ls "$(dirname "$baseline")"; echo "$VERSION") | sort -V | awk -v v="$VERSION" '$0 == v { print last; exit } { last = $0 }')"
  if [[ -n "$prev" ]]; then
    echo "==> 12. public API diff vs previous release $prev (no baseline for $VERSION yet)"
    top_entry="$(awk '/^## /{n++} n==1' CHANGELOG.md)"
    if ! ./scripts/api-snapshot.sh diff "$(dirname "$baseline")/$prev"; then
      if grep -q '\*\*Breaking' <<<"$top_entry"; then
        echo "api diff: removals declared in CHANGELOG ($VERSION)"
      else
        echo "FAIL: public API removed vs $prev without a **Breaking** CHANGELOG entry for $VERSION" >&2
        exit 1
      fi
    fi
    baseline=""
  fi
fi
if [[ -n "$baseline" && -d "$baseline" ]]; then
  echo "==> 12. public API diff vs $baseline"
  ./scripts/api-snapshot.sh diff "$baseline"
elif [[ -z "$baseline" ]]; then
  :
else
  echo "==> 12. public API diff skipped (no baseline at $baseline; set API_BASELINE_DIR)"
fi

cc_script="$(cd ../.. && pwd)/mbt-platforms/scripts/check-callability.mjs"
if [[ -f "$cc_script" ]]; then
  echo "==> 13. .mbti API callability ratchet ($cc_script)"
  node "$cc_script" --repo mbt-effect-ui
elif [[ "${SKIP_CALLABILITY:-0}" != "1" ]]; then
  echo "FAIL: check-callability.mjs not found at $cc_script (set SKIP_CALLABILITY=1 to bypass)" >&2
  exit 1
fi

echo "ci: ok"