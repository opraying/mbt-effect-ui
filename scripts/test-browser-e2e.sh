#!/usr/bin/env bash
# End-to-end Headless Chromium Playwright test for opraying/effect-ui SSR + client hydration,
# UiKit ARIA toggles, Msg=Unit + Ev=Unit events, ElemRef focus, and Top-Layer <dialog>.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./scripts/test-browser-e2e.sh

Packs the current SDK tarball, builds an SSR generator + Rolldown browser IIFE client
using opraying/effect-ui, and drives Real Headless Chromium via opraying/playwright.

Options:
  -h, --help    Show this help message and exit.

Environment:
  PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH  Override Chromium/Chrome binary path.
  UI_SDK_REUSE=1                       Reuse _release/effect-ui-<version>.tar.gz if present.
  UI_REQUIRE_BROWSER=1                 Fail instead of skipping if playwright-core or Chromium is missing.
EOF
}

case "${1:-}" in
  -h|--help)
    usage
    exit 0
    ;;
esac

cd "$(dirname "${BASH_SOURCE[0]}")/.."
ROOT="$(pwd)"

if [[ -z "${MOON_HOME:-}" ]]; then
  if [[ -d "${ROOT}/../../mbt-platforms/local-registry/moon-home" ]]; then
    export MOON_HOME="$(cd "${ROOT}/../../mbt-platforms/local-registry/moon-home" && pwd)"
  fi
fi
unset MOON_REGISTRY_API MOONCAKES_REGISTRY

if [[ ! -d "${ROOT}/node_modules/@effect/ui" || ! -d "${ROOT}/node_modules/effect" || ! -x "${ROOT}/node_modules/.bin/rolldown" ]]; then
  echo "error: npm dependencies missing; run ./scripts/effect-ui-build.sh setup" >&2
  exit 1
fi

PW_CORE_DIR=""
if [[ -d "${ROOT}/node_modules/playwright-core" ]]; then
  PW_CORE_DIR="${ROOT}/node_modules/playwright-core"
elif [[ -d "${ROOT}/../mbt-playwright/node_modules/playwright-core" ]]; then
  PW_CORE_DIR="$(cd "${ROOT}/../mbt-playwright/node_modules/playwright-core" && pwd)"
fi

if [[ -z "${PW_CORE_DIR}" ]]; then
  if [[ "${UI_REQUIRE_BROWSER:-0}" == "1" ]]; then
    echo "error: playwright-core not found" >&2
    exit 1
  fi
  echo "browser e2e: SKIPPED (playwright-core not found)"
  exit 0
fi

find_chromium() {
  if [[ -n "${PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH:-}" && -x "${PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH}" ]]; then
    printf '%s\n' "${PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH}"
    return 0
  fi
  local p
  for p in \
    "${HOME}/Library/Caches/ms-playwright"/chromium*/chrome-mac*/Google\ Chrome\ for\ Testing.app/Contents/MacOS/Google\ Chrome\ for\ Testing \
    "${HOME}/Library/Caches/ms-playwright"/chromium*/chrome-mac*/Chromium.app/Contents/MacOS/Chromium \
    "${HOME}/.cache/ms-playwright"/chromium*/chrome-linux/chrome \
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
    "/Applications/Chromium.app/Contents/MacOS/Chromium"; do
    [[ -x "${p}" ]] || continue
    case "${p}" in
      *".app/Contents/MacOS/"*)
        local fw_dir
        fw_dir="$(dirname "${p}")/../Frameworks"
        [[ -d "${fw_dir}" ]] || continue
        ;;
    esac
    printf '%s\n' "${p}"
    return 0
  done
  return 1
}

CHROME_BIN="$(find_chromium || true)"
if [[ -z "${CHROME_BIN}" ]]; then
  if [[ "${UI_REQUIRE_BROWSER:-0}" == "1" ]]; then
    echo "error: Chromium executable not found" >&2
    exit 1
  fi
  echo "browser e2e: SKIPPED (no Chromium/Chrome binary installed)"
  exit 0
fi

VERSION="$(sed -n 's/^version *= *"\([^"]*\)".*/\1/p' moon.mod | head -1)"
if [[ -z "${VERSION}" ]]; then
  echo "error: could not parse version from moon.mod" >&2
  exit 1
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/ui-browser-e2e.XXXXXX")"
ROUTER_SRV_PID=""
cleanup() {
  if [[ -n "${ROUTER_SRV_PID}" ]]; then
    kill "${ROUTER_SRV_PID}" 2>/dev/null || true
  fi
  rm -rf "${WORK}"
}
trap cleanup EXIT

mkdir -p _release
TARBALL="${ROOT}/_release/effect-ui-${VERSION}.tar.gz"
if [[ "${UI_SDK_REUSE:-0}" != 1 || ! -f "${TARBALL}" ]]; then
  echo "==> packing SDK (${VERSION})"
  ./scripts/pack-sdk.sh >/dev/null
fi

SDK="effect-ui-${VERSION}"
tar -xzf "${TARBALL}" -C "${WORK}"

EFFECT_SPEC="$(sed -n 's/.*"\(opraying\/effect@[^"]*\)".*/\1/p' "${WORK}/${SDK}/moon.mod" | head -1)"
if [[ -z "${EFFECT_SPEC}" ]]; then
  echo "error: packed SDK moon.mod does not import opraying/effect" >&2
  exit 1
fi

mkdir -p "${WORK}/node_modules"
for entry in "${ROOT}/node_modules"/* "${ROOT}/node_modules"/.[!.]*; do
  [[ -e "${entry}" ]] || continue
  base="$(basename "${entry}")"
  if [[ "${base}" != "playwright-core" ]]; then
    ln -sf "${entry}" "${WORK}/node_modules/${base}"
  fi
done
ln -sf "${PW_CORE_DIR}" "${WORK}/node_modules/playwright-core"
printf '%s\n' '{ "type": "module" }' > "${WORK}/package.json"

APP_WS="${WORK}/app-ws"
mkdir -p "${APP_WS}/e2e-app/shared" "${APP_WS}/e2e-app/ssr" "${APP_WS}/e2e-app/client" "${APP_WS}/e2e-app/router_client"
ln -sf "${WORK}/node_modules" "${APP_WS}/node_modules"
ln -sf "${WORK}/node_modules" "${APP_WS}/e2e-app/node_modules"
printf '%s\n' '{ "type": "module" }' > "${APP_WS}/package.json"
printf '%s\n' '{ "type": "module" }' > "${APP_WS}/e2e-app/package.json"

cat > "${APP_WS}/moon.work" <<EOF
members = [
  "../${SDK}",
  "e2e-app",
]
EOF

cat > "${APP_WS}/e2e-app/moon.mod" <<EOF
name = "demo/e2e-app"
version = "0.1.0"
import {
  "opraying/effect-ui@${VERSION}",
  "${EFFECT_SPEC}",
}
preferred_target = "js"
supported_targets = "js"
EOF

cat > "${APP_WS}/e2e-app/shared/moon.pkg" <<'EOF'
import {
  "moonbitlang/core/json",
  "opraying/effect/Atom",
  "opraying/effect/Effect",
  "opraying/effect/Schema",
  "opraying/effect-ui/Ui",
  "opraying/effect-ui/UiHtml",
  "opraying/effect-ui/UiKit",
}

supported_targets = "js"
EOF

cat > "${APP_WS}/e2e-app/shared/app.mbt" <<'EOF'
///|
extern "js" fn ffi_record_fetch() -> Unit =
  #| () => { globalThis.__mbtQueryFetches = (globalThis.__mbtQueryFetches || 0) + 1; }

///|
#derive(Eq, ToJson, @json.FromJson)
pub struct E2EModel {
  checked : Bool
  unit_clicks : Int32
  focused : Bool
  dialog_open : Bool
}

///|
pub enum E2EMsg {
  ToggleCb(Bool)
  BumpUnit
  FocusInput
  FocusDone(Bool)
  SetDialog(Bool)
}

///|
pub fn make_e2e_app() -> @Ui.UiComp[Unit, E2EModel, E2EMsg, @Effect.NoEnv] {
  let banner_q : @Ui.BoundQuery[String, String, @Effect.NoError] = @Ui.BoundQuery::make(
    "e2e/bannerQuery",
    fn(key : String) {
      @Effect.sync(fn() {
        ffi_record_fetch()
        "Banner:" + key
      })
    },
    args_schema=@Ui.AnySchema::from(@Schema.string()),
    value_schema=@Ui.AnySchema::from(@Schema.string()),
  )
  let unit_child : @Ui.UiEmitComp[Unit, Int32, Unit, Unit, @Effect.NoEnv] = @Ui.UiEmitComp::make(
    "E2EUnitChild",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg : Unit) { ctx.set(ctx.model() + 1).emit(()) },
    view=fn(h, c) {
      @UiHtml.html_button(h)
      .id("unit-btn")
      .on("click", ())
      .text_child("UnitBtn:" + c.to_string())
    },
  )
  let input_ref : @Ui.ElemRef[String] = @Ui.elem_ref("target-input")
  let base : @Ui.UiComp[Unit, E2EModel, E2EMsg, @Effect.NoEnv] = @UiHtml.html_component(
    "BrowserE2EApp",
    init=fn(ctx) {
      ctx.set({ checked: false, unit_clicks: 0, focused: false, dialog_open: false, })
    },
    update=fn(ctx, msg) {
      let st = ctx.model()
      match msg {
        ToggleCb(c) => ctx.set({ ..st, checked: c, })
        BumpUnit => ctx.set({ ..st, unit_clicks: st.unit_clicks + 1, })
        FocusInput =>
          ctx
          .set(st)
          .run_one(@UiHtml.html_focus(input_ref, fn(ok) { FocusDone(ok) }))
        FocusDone(ok) => ctx.set({ ..st, focused: ok, })
        SetDialog(o) => ctx.set({ ..st, dialog_open: o, })
      }
    },
    queries=[
      banner_q.comp_query("banner", fn(_p : Unit, _m : E2EModel) { Some("Ready") }),
    ],
    model_schema=@Ui.AnySchema::from(@Ui.schema_from_json()),
    view=fn(h, st) {
      let banner_res : @Atom.AsyncResult[String, @Effect.NoError] = h.query_result(
        "banner",
      )
      let banner_txt = match banner_res.view() {
        @Atom.Initial => "Loading"
        @Atom.Failure(_) => "Error"
        @Atom.Success(v) => v
      }
      @UiHtml.html_div(h)
      .id("e2e-root")
      .children([
        @UiHtml.html_p(h).id("banner-text").text_child(banner_txt),
        @UiKit.kit_checkbox(
          h,
          checked=st.checked,
          on_toggle=fn(c) { ToggleCb(c) },
          view=fn(parts) {
            parts
            .root(@UiHtml.html_button(h).id("cb-btn"))
            .children([
              parts.indicator(@UiHtml.html_span(h)).text_child("*"),
              h.text("ToggleCB"),
            ])
          },
        ),
        @UiHtml.html_span(h)
        .id("unit-count")
        .text_child(st.unit_clicks.to_string()),
        h.child_on(unit_child, (), on_emit=fn(_u : Unit) { Some(BumpUnit) }),
        @UiHtml.html_input(h).id("target-input").ref_(input_ref).children([]),
        @UiHtml.html_button(h)
        .id("focus-btn")
        .on("click", FocusInput)
        .text_child("FocusInput"),
        @UiHtml.html_span(h)
        .id("focus-ok")
        .text_child(if st.focused { "true" } else { "false" }),
        @UiKit.kit_dialog(
          h,
          open=st.dialog_open,
          modal=true,
          top_layer=true,
          on_open_change=fn(o) { SetDialog(o) },
          view=fn(parts) {
            let portal = match parts.portal(@UiHtml.html_dialog(h)) {
              Some(p) =>
                p
                .attr("data-testid", "demo-dialog")
                .children([
                  parts
                  .popup(
                    @UiHtml.html_div(h).attr(
                      "style",
                      "position: fixed; inset: 24px; background: white; padding: 16px;",
                    ),
                  )
                  .attr("data-testid", "demo-popup")
                  .children([
                    parts.title(@UiHtml.html_h2(h)).text_child("DialogReady"),
                    parts
                    .close(@UiHtml.html_button(h).id("close-dialog"))
                    .text_child("CloseDlg"),
                  ]),
                ])
              None => @Ui.ViewNode::empty()
            }
            @UiHtml.html_div(h).children([
              parts
              .trigger(@UiHtml.html_button(h).id("open-dialog"))
              .text_child("OpenDlg"),
              portal,
            ])
          },
        ),
      ])
    },
  )
  base.provide_query(banner_q)
}
EOF

cat > "${APP_WS}/e2e-app/ssr/moon.pkg" <<'EOF'
import {
  "opraying/effect/Async",
  "opraying/effect/Effect",
  "opraying/effect-ui/UiHtml",
  "demo/e2e-app/shared",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${APP_WS}/e2e-app/ssr/main.mbt" <<'EOF'
///|
async fn main {
  let comp = @shared.make_e2e_app()
  let eff : @Effect.Effect[
    @UiHtml.SsrResult[@shared.E2EModel],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, ())
  let ssr = @Async.wait(eff)
  let doc = ssr.format_document(
    "<!doctype html><html><head><meta charset=\"utf-8\"></head><body><div id=\"app\"><!--app-html--></div><script defer src=\"./client.iife.js\"></script></body></html>",
  )
  println(doc)
}
EOF

cat > "${APP_WS}/e2e-app/client/moon.pkg" <<'EOF'
import {
  "opraying/effect/Effect",
  "opraying/effect-ui/UiHtml",
  "demo/e2e-app/shared",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${APP_WS}/e2e-app/client/main.mbt" <<'EOF'
///|
extern "js" fn ffi_mark_client_booted() -> Unit =
  #| () => { globalThis.__mbtClientBooted = true; }

///|
fn main {
  match @UiHtml.DomDocument::global() {
    Some(doc) =>
      match doc.get_element_by_id("state") {
        Some(state_el) => {
          let state_json = state_el.text_content()
          let comp = @shared.make_e2e_app()
          let layer = @UiHtml.hydrate_by_id(doc, "app", comp, (), state_json)
          let eff : @Effect.Effect[Unit, Error, @Effect.NoEnv] = layer.launch()
          ignore(eff.run_fork())
          ffi_mark_client_booted()
        }
        None => ()
      }
    None => ()
  }
}
EOF

cat > "${APP_WS}/e2e-app/router_client/moon.pkg" <<'EOF'
import {
  "opraying/effect/Effect",
  "opraying/effect-ui/Ui",
  "opraying/effect-ui/UiHtml",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${APP_WS}/e2e-app/router_client/main.mbt" <<'EOF'
///|
extern "js" fn ffi_router_boot_probe() -> Unit =
  #| () => {
  #|   globalThis.__mbtRouterBootCount = (globalThis.__mbtRouterBootCount || 0) + 1;
  #|   globalThis.__mbtRouterBooted = true;
  #|   globalThis.__mbtRouterErrors = globalThis.__mbtRouterErrors || [];
  #|   addEventListener("error", (e) => globalThis.__mbtRouterErrors.push("onerror: " + e.message));
  #| }

///|
extern "js" fn ffi_location_pathname() -> String =
  #| () => globalThis.location ? globalThis.location.pathname : "/router"

///|
enum BRRoute {
  Home
  Item(String)
}

///|
enum BRMsg {
  RouteChanged(BRRoute)
  PushItem(String)
  GoBack
  NavDone
}

///|
fn main {
  guard @UiHtml.DomDocument::global() is Some(doc) else { return }
  let home = @Ui.UiRoute::make("/router")
  let item = @Ui.UiRoute::make("/items/:id", param_names=["id"])
  let routes = @Ui.TypedRoutes::make(
    [("Home", home), ("Item", item)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        "Item" =>
          match m.param("id") {
            Some(id) => Some(Item(id))
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        Item(id) => @Ui.MatchedRoute::make("Item", params=[("id", id)])
      }
    },
  )
  let comp : @Ui.UiComp[BRRoute, BRRoute, BRMsg, @Ui.RouterProvided] = @UiHtml.html_component(
    "BrowserRouterE2E",
    init=fn(ctx) { ctx.set(ctx.props()) },
    update=fn(ctx, msg) {
      match msg {
        RouteChanged(r) => ctx.set(r)
        PushItem(id) =>
          ctx.set(ctx.model()).run_one(routes.push(Item(id)).map(fn(_) { NavDone }))
        GoBack =>
          ctx.set(ctx.model()).run_one(@Ui.router_back_cmd().map(fn(_) { NavDone }))
        NavDone => ctx.set(ctx.model())
      }
    },
    subscriptions=fn(m, _p) {
      [routes.subscription(m, fn(r) { RouteChanged(r) })]
    },
    view=fn(h, m) {
      let label = match m {
        Home => "Home"
        Item(id) => "Item:" + id
      }
      @UiHtml.html_div(h)
      .id("router-root")
      .children([
        @UiHtml.html_p(h).id("route-label").text_child(label),
        h
        .el("a")
        .id("link-item-7")
        .attr("href", routes.print(Item("7")))
        .text_child("Link 7"),
        @UiHtml.html_button(h)
        .id("push-item-99")
        .on("click", PushItem("99"))
        .text_child("Push 99"),
        @UiHtml.html_button(h)
        .id("back-btn")
        .on("click", GoBack)
        .text_child("Back"),
      ])
    },
  )
  let initial = match routes.parse(ffi_location_pathname()) {
    Some(r) => r
    None => Home
  }
  let mounted : @Effect.Layer[@Effect.NoEnv, Error, @Ui.RouterProvided] = @UiHtml.mount_by_id(
    doc,
    "app",
    comp,
    initial,
  )
  let layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = mounted.provide(
    @UiHtml.typed_browser_router(routes),
  )
  let launch : @Effect.Effect[Unit, Error, @Effect.NoEnv] = layer.launch()
  ignore(launch.run_fork())
  ffi_router_boot_probe()
}
EOF

echo "==> building ssr-gen + client-app + router-client"
(
  cd "${APP_WS}/e2e-app"
  moon check --deny-warn --target js shared ssr client router_client
  moon build --target js --release ssr client router_client
)

SSR_JS="$(find "${APP_WS}" -path '*/release/build/*' -path '*/ssr/ssr.js' | head -1)"
CLIENT_JS="$(find "${APP_WS}" -path '*/release/build/*' -path '*/client/client.js' | head -1)"
ROUTER_CLIENT_JS="$(find "${APP_WS}" -path '*/release/build/*' -path '*/router_client/router_client.js' | head -1)"
if [[ -z "${SSR_JS}" || -z "${CLIENT_JS}" || -z "${ROUTER_CLIENT_JS}" ]]; then
  echo "error: built ssr.js, client.js, or router_client.js not found" >&2
  exit 1
fi

"${MOON_NODE_OVERRIDE:-node}" "${SSR_JS}" > "${WORK}/index.html"
"${ROOT}/node_modules/.bin/rolldown" "${CLIENT_JS}" \
  --format iife --platform browser --minify --file "${WORK}/client.iife.js" >/dev/null
"${ROOT}/node_modules/.bin/rolldown" "${ROUTER_CLIENT_JS}" \
  --format iife --platform browser --minify --file "${WORK}/router.iife.js" >/dev/null
cat > "${WORK}/router.html" <<'EOF'
<!doctype html><html><head><meta charset="utf-8"></head><body><div id="app"></div><script defer src="/router.iife.js"></script></body></html>
EOF

"${MOON_NODE_OVERRIDE:-node}" -e '
const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const work = process.argv[1];
const srv = http.createServer((req, res) => {
  const urlPath = (req.url || "/").split("?")[0];
  if (urlPath === "/router.iife.js") {
    res.writeHead(200, { "content-type": "application/javascript; charset=utf-8" });
    fs.createReadStream(path.join(work, "router.iife.js")).pipe(res);
    return;
  }
  res.writeHead(200, { "content-type": "text/html; charset=utf-8" });
  fs.createReadStream(path.join(work, "router.html")).pipe(res);
});
srv.listen(0, "127.0.0.1", () => {
  fs.writeFileSync(path.join(work, "router-port.txt"), String(srv.address().port));
});
setInterval(() => {}, 60000);
' "${WORK}" &
ROUTER_SRV_PID=$!
for _ in $(seq 1 50); do
  [[ -s "${WORK}/router-port.txt" ]] && break
  sleep 0.1
done
ROUTER_PORT="$(cat "${WORK}/router-port.txt")"
if [[ -z "${ROUTER_PORT}" ]]; then
  echo "error: router HTTP server failed to start" >&2
  exit 1
fi

echo "==> building examples/tasks ssr + client (realistic app hydration)"
(
  cd "${ROOT}"
  moon build examples/tasks/ssr examples/tasks/client --target js --release
)
"${MOON_NODE_OVERRIDE:-node}" "${ROOT}/_build/js/release/build/examples/tasks/ssr/ssr.js" > "${WORK}/tasks.html"
"${ROOT}/node_modules/.bin/rolldown" "${ROOT}/_build/js/release/build/examples/tasks/client/client.js" \
  --format iife --platform browser --minify --file "${WORK}/tasks.iife.js" >/dev/null

PW_WS="${WORK}/pw-runner"
mkdir -p "${PW_WS}"
ln -sf "${WORK}/node_modules" "${PW_WS}/node_modules"
printf '%s\n' '{ "type": "module" }' > "${PW_WS}/package.json"

cat > "${PW_WS}/moon.mod" <<EOF
name = "demo/pw-runner"
version = "0.1.0"
import {
  "opraying/playwright@0.4.1",
  "${EFFECT_SPEC}",
}
preferred_target = "js"
supported_targets = "js"
EOF

cat > "${PW_WS}/moon.pkg" <<'EOF'
import {
  "opraying/effect/Async",
  "opraying/effect/Effect",
  "opraying/playwright/Errors",
  "opraying/playwright/Model",
  "opraying/playwright/Playwright",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${PW_WS}/target.mbt" <<EOF
///|
let index_url : String = "file://${WORK}/index.html"

///|
let chrome_path : String = "${CHROME_BIN}"

///|
let tasks_url : String = "file://${WORK}/tasks.html"

///|
let router_url : String = "http://127.0.0.1:${ROUTER_PORT}/router"
EOF

cat > "${PW_WS}/main.mbt" <<'EOF'
///|
fn assert_str_eq(label : String, actual : String, expected : String) -> Unit {
  if actual != expected {
    abort("browser e2e failed [\{label}]: expected=\{expected}, actual=\{actual}")
  }
}

///|
fn assert_bool_eq(label : String, actual : Bool, expected : Bool) -> Unit {
  if actual != expected {
    abort("browser e2e failed [\{label}]: expected=\{expected}, actual=\{actual}")
  }
}

///|
fn has_text(text : String) -> String {
  "document.body.innerText.includes(" + ToJson::to_json(text).stringify() + ")"
}

///|
async fn main {
  let launch = @Model.LaunchOptions::make(
    headless=true,
    executable_path=chrome_path,
    timeout=20000,
  )
  let layer = @Playwright.Browser::layer(
    @Playwright.chromium(),
    options=launch,
  )
  let prog : @Effect.Effect[
    Unit,
    @Errors.PlaywrightError,
    @Effect.Provided[@Playwright.Browser],
  ] = @Effect.gen(g => {
    let browser = @Playwright.browser().bind(g)
    let page = browser.new_page().bind(g)
    ignore(page.goto(index_url).bind(g))
    page.wait_for_load_state().bind(g)
    page
    .wait_for_function(
      "Boolean(globalThis.__mbtClientBooted)",
      options=@Model.WaitForFunctionOptions::make(timeout=5000),
    )
    .bind(g)

    // 1. SSR Query hydration without client re-fetch
    page.locator("#banner-text").expect_text("Banner:Ready").bind(g)
    let client_fetches = page
      .evaluate_json("Number(globalThis.__mbtQueryFetches || 0)")
      .bind(g)
    assert_str_eq("client query fetches", client_fetches, "0")

    // 2. Headless UiKit Checkbox aria-checked toggle in real DOM
    let cb = page.locator("#cb-btn")
    cb.expect_attribute("aria-checked", Some("false")).bind(g)
    cb.click().bind(g)
    cb.expect_attribute("aria-checked", Some("true")).bind(g)

    // 3. Msg = Unit and Ev = Unit child_on roundtrip
    page.locator("#unit-count").expect_text("0").bind(g)
    page.locator("#unit-btn").click().bind(g)
    page.locator("#unit-count").expect_text("1").bind(g)

    // 4. ElemRef + html_focus real DOM activeElement
    page.locator("#focus-btn").click().bind(g)
    page.locator("#focus-ok").expect_text("true").bind(g)
    let active_id = page
      .evaluate_json(
        "document.activeElement ? document.activeElement.id : ''",
      )
      .bind(g)
    assert_str_eq("document.activeElement.id", active_id, "\"target-input\"")

    // 5. Real Chromium Top-Layer <dialog popover="manual"> open (:popover-open) + Escape close
    let dlg_popup = page.get_by_test_id("demo-popup")
    assert_bool_eq("dialog hidden initially", dlg_popup.is_visible().bind(g), false)
    page.locator("#open-dialog").click().bind(g)
    dlg_popup.expect_visible().bind(g)
    let in_top_layer = page
      .evaluate_json(
        "Boolean(document.querySelector('[data-testid=\"demo-dialog\"]')?.matches(':popover-open'))",
      )
      .bind(g)
    assert_str_eq("dialog :popover-open in top layer", in_top_layer, "true")
    page.keyboard().press("Escape").bind(g)
    dlg_popup.expect_hidden().bind(g)

    page.close().bind(g)

    // 6. examples/tasks: hydrate a realistic app and drive it like a user.
    let tasks = browser.new_page().bind(g)
    ignore(tasks.goto(tasks_url).bind(g))
    tasks.wait_for_load_state().bind(g)
    let wait_opts = @Model.WaitForFunctionOptions::make(timeout=5000)
    tasks.wait_for_function("globalThis.__tasksBooted === true", options=wait_opts).bind(g)
    tasks
    .wait_for_function(
      has_text("Buy milk") + " && " + has_text("3 left"),
      options=wait_opts,
    )
    .bind(g)
    assert_str_eq(
      "tasks: no client refetch after hydration",
      tasks.evaluate_json("globalThis.__tasksFetches()").bind(g),
      "0",
    )
    let submit = tasks.locator("[data-testid=new-task] button[type=submit]")
    submit.click().bind(g)
    tasks.wait_for_function(has_text("Give the task a title"), options=wait_opts).bind(g)
    tasks.get_by_test_id("title").fill("Write docs").bind(g)
    submit.click().bind(g)
    tasks
    .wait_for_function(
      has_text("Added \"Write docs\"") + " && " + has_text("4 left"),
      options=wait_opts,
    )
    .bind(g)
    tasks.get_by_label("Mark Buy milk done").click().bind(g)
    tasks.wait_for_function(has_text("3 left"), options=wait_opts).bind(g)
    tasks
    .get_by_label("Mark Buy milk done")
    .expect_attribute("aria-checked", Some("true"))
    .bind(g)
    tasks.locator("[role=tablist] > [role=tab]:nth-of-type(3)").click().bind(g)
    tasks
    .wait_for_function(
      has_text("Buy milk") + " && !" + has_text("Ship release"),
      options=wait_opts,
    )
    .bind(g)
    tasks.locator("[role=tablist] > [role=tab]:nth-of-type(1)").click().bind(g)
    tasks.wait_for_function(has_text("Ship release"), options=wait_opts).bind(g)
    tasks.get_by_test_id("delete-2").click().bind(g)
    let confirm = tasks.get_by_test_id("confirm")
    confirm.expect_visible().bind(g)
    tasks.get_by_test_id("confirm-delete").click().bind(g)
    tasks
    .wait_for_function(
      has_text("Deleted task #2") + " && !document.querySelector('[data-testid=task-2]')",
      options=wait_opts,
    )
    .bind(g)
    tasks.get_by_test_id("open-3").click().bind(g)
    tasks.wait_for_function(has_text("Status: to do"), options=wait_opts).bind(g)
    tasks.get_by_test_id("back").click().bind(g)
    tasks
    .wait_for_function(
      "Boolean(document.querySelector('[data-testid=task-3]'))",
      options=wait_opts,
    )
    .bind(g)
    assert_str_eq(
      "tasks: no runtime errors",
      tasks.evaluate_json("globalThis.__tasksErrors").bind(g),
      "[]",
    )
    tasks.close().bind(g)

    // 7. typed_browser_router: real History pushState URL changes, link interception, and go_back()
    let rpage = browser.new_page().bind(g)
    ignore(rpage.goto(router_url).bind(g))
    rpage.wait_for_load_state().bind(g)
    rpage.wait_for_function("Boolean(globalThis.__mbtRouterBooted)", options=wait_opts).bind(g)
    rpage.locator("#route-label").expect_text("Home").bind(g)
    rpage.locator("#link-item-7").click().bind(g)
    rpage.wait_for_url("**/items/7").bind(g)
    rpage.locator("#route-label").expect_text("Item:7").bind(g)
    assert_str_eq(
      "router: no full page reload on link click",
      rpage.evaluate_json("globalThis.__mbtRouterBootCount").bind(g),
      "1",
    )
    rpage.locator("#push-item-99").click().bind(g)
    rpage.wait_for_url("**/items/99").bind(g)
    rpage.locator("#route-label").expect_text("Item:99").bind(g)
    ignore(rpage.go_back().bind(g))
    rpage.wait_for_url("**/items/7").bind(g)
    rpage.locator("#route-label").expect_text("Item:7").bind(g)
    assert_str_eq(
      "router: no runtime errors",
      rpage.evaluate_json("globalThis.__mbtRouterErrors").bind(g),
      "[]",
    )
    rpage.close().bind(g)
  })
  try prog.provide_layer(layer) |> @Async.wait catch {
    err => abort("playwright browser e2e error: \{err}")
  }
  println("browser e2e: ok")
}
EOF

echo "==> launching Headless Chromium via opraying/playwright"
(
  cd "${PW_WS}"
  moon check . --target js --deny-warn
  moon run . --target js
)