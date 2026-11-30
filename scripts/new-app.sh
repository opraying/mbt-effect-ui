#!/usr/bin/env bash
# Scaffold a minimal idiomatic MoonBit + Effect app under examples/<name>/.
# Usage: ./scripts/new-app.sh <name>
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ $# -ne 1 ]]; then
  echo "Usage: ./scripts/new-app.sh <name>" >&2
  exit 1
fi

NAME="$1"
if [[ ! "${NAME}" =~ ^[a-zA-Z0-9_-]+$ ]]; then
  echo "error: app name must match ^[a-zA-Z0-9_-]+$ (got '${NAME}')" >&2
  exit 1
fi

DIR="examples/${NAME}"
if [[ -e "${DIR}" ]]; then
  echo "error: ${DIR} already exists" >&2
  exit 1
fi

mkdir -p "${DIR}"

cat > "${DIR}/moon.pkg" <<'EOF'
import {
  "opraying/effect-ui/Ui",
  "opraying/effect-ui/UiHtml",
  "opraying/effect/Effect",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${DIR}/main.mbt" <<'EOF'
///|
fn main {
  let ctx = @Ui.ViewCtx::make(())
  let node : @Ui.ViewNode[Unit, @Effect.NoEnv] = @UiHtml.html_div(ctx).text_child("hello ui")
  println("Created @effect/ui MoonBit app: " + node.text_of())
}
EOF

echo "Created ${DIR}/ (run with: ./scripts/effect-ui-build.sh run ${DIR})"
