#!/usr/bin/env bash
# Unpack a packed SDK tarball into a temporary workspace and verify a consumer
# app via moon.work (without examples/, tests/, scripts/, or lockfiles).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

export PATH="${HOME}/.moon/bin:${PATH}"
ROOT="$(pwd)"
if [[ -z "${MOON_HOME:-}" && -d "${ROOT}/../../mbt-platforms/local-registry/moon-home" ]]; then
  export MOON_HOME="$(cd "${ROOT}/../../mbt-platforms/local-registry/moon-home" && pwd)"
fi
unset MOON_REGISTRY_API MOONCAKES_REGISTRY
if [[ ! -d "${ROOT}/node_modules/@effect/ui" || ! -d "${ROOT}/node_modules/effect" ]]; then
  echo "error: npm dependencies are missing: run ./scripts/effect-ui-build.sh setup" >&2
  exit 1
fi

VERSION="$(sed -n 's/^version *= *"\([^"]*\)".*/\1/p' moon.mod | head -1)"
if [[ -z "${VERSION}" ]]; then
  echo "error: could not parse version from moon.mod" >&2
  exit 1
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/ui-sdk-consumer.XXXXXX")"
trap 'rm -rf "${WORK}"' EXIT

mkdir -p _release
TARBALL="${ROOT}/_release/effect-ui-${VERSION}.tar.gz"

if [[ "${UI_SDK_REUSE:-0}" != 1 || ! -f "${TARBALL}" ]]; then
  echo "==> packing SDK (${VERSION})"
  ./scripts/pack-sdk.sh
fi

SDK="effect-ui-${VERSION}"
tar -xzf "${TARBALL}" -C "${WORK}"

for excluded in examples tests scripts node_modules bun.lock flake.nix flake.lock .zed .envrc .mooncakes package.json package-lock.json tsconfig.json; do
  if [[ -e "${WORK}/${SDK}/${excluded}" ]]; then
    echo "error: packed SDK contains excluded path '${excluded}' (see .moonignore / pack-sdk.sh)" >&2
    exit 1
  fi
done

DEMO="${WORK}/hello-app"
mkdir -p "${DEMO}"
ln -s "${ROOT}/node_modules" "${WORK}/node_modules"
ln -s "${ROOT}/node_modules" "${DEMO}/node_modules"
printf '%s\n' '{ "type": "module" }' > "${WORK}/package.json"
printf '%s\n' '{ "type": "module" }' > "${DEMO}/package.json"

cat > "${WORK}/moon.work" <<EOF
members = [
  "${SDK}",
  "hello-app",
]
EOF

EFFECT_SPEC="$(sed -n 's/.*"\(opraying\/effect@[^"]*\)".*/\1/p' "${WORK}/${SDK}/moon.mod" | head -1)"
if [[ -z "${EFFECT_SPEC}" ]]; then
  echo "error: packed SDK moon.mod does not import opraying/effect" >&2
  exit 1
fi
REACTIVE_SPEC="$(sed -n 's/.*"\(opraying\/reactive@[^"]*\)".*/\1/p' "${WORK}/${SDK}/moon.mod" | head -1)"
if [[ -z "${REACTIVE_SPEC}" ]]; then
  echo "error: packed SDK moon.mod does not import opraying/reactive" >&2
  exit 1
fi
cat > "${DEMO}/moon.mod" <<EOF
name = "demo/hello-app"
version = "0.1.0"
import {
  "opraying/effect-ui@${VERSION}",
  "${EFFECT_SPEC}",
  "${REACTIVE_SPEC}",
}
preferred_target = "js"
supported_targets = "js"
EOF

cat > "${DEMO}/moon.pkg" <<'EOF'
import {
  "opraying/effect-ui/Ui",
  "opraying/effect-ui/UiReactive",
  "opraying/effect/Effect",
  "opraying/reactive/Reactive",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${DEMO}/main.mbt" <<'EOF'
///|
fn main {
  let label = @Reactive.Signal::new("ui sdk consumer: ok")
  let _sub : @Ui.SubItem[String, @Effect.NoEnv] = @UiReactive.sub_from_signal(
    "label",
    label,
    fn(v) { v },
  )
  let node : @Ui.ViewNode[Unit, @Effect.NoEnv] = @Ui.ViewNode::text(label.peek())
  println(node.text_of())
}
EOF

echo "==> moon check + release build"
(
  cd "${DEMO}"
  moon check . --target js --deny-warn
  moon build . --target js --release
)
OUT_JS=""
for cand in \
  "${WORK}/_build/js/release/build/hello-app/hello-app.js" \
  "${WORK}/_build/js/release/build/demo/hello-app/hello-app.js" \
  "${DEMO}/_build/js/release/build/hello-app.js"; do
  if [[ -f "${cand}" ]]; then
    OUT_JS="${cand}"
    break
  fi
done
if [[ -z "${OUT_JS}" ]]; then
  OUT_JS="$(find "${WORK}" -path '*/release/build/*' -name 'hello-app.js' | head -1)"
fi
if [[ -z "${OUT_JS}" || ! -f "${OUT_JS}" ]]; then
  echo "error: built JS artifact not found under ${WORK}" >&2
  exit 1
fi
ACTUAL="$("${MOON_NODE_OVERRIDE:-node}" "${OUT_JS}")"
EXPECTED="ui sdk consumer: ok"
if [[ "${ACTUAL}" != "${EXPECTED}" ]]; then
  echo "error: output mismatch: ${ACTUAL}" >&2
  exit 1
fi
echo "${ACTUAL}"
