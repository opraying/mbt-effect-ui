// MoonBit package map for `@effect/ui*` libraries (`Effect-TS/effect` snapshot).
//
// Not mapped (deliberately):
// - `effect/ui/html/HtmlServerVite` — Vite build-time plugin.
// - `effect/ui/html/MarkdownVite` — Vite build-time plugin.
// - `effect/ui/html/MarkdownContent` — ambient-only virtual module `.d.ts`.
// - `effect/ui/html/HtmlServerViteDocument` — ambient-only virtual module `.d.ts`.
// - `@effect/ui-devtools/node/DevToolsVite` — Vite build-time plugin.
// - `@effect/ui-native/node/NativeMetro` — Metro build-time plugin.
// - `@effect/ui-native/node/NativeVitest` — Vitest build-time plugin.
// - `@effect/ui-native/assets` — ambient-only asset module `.d.ts`.
// - Index barrels (`index`, `testing/index`, `html/index`, `html/testing/index`, `kit/index`, `node/index`, `networking/index`).
// - `effect` (non-UI) — `opraying/effect`.

export const UI_NPM_PACKAGES = [
  "effect",
  "@effect/ui-devtools",
  "@effect/ui-opentui",
  "@effect/ui-native",
]

export const UI_PACKAGES = {
  Ui: { layer: 10 },
  UiTesting: { layer: 11 },
  UiHtml: { layer: 11 },
  UiHtmlTesting: { layer: 12 },
  UiKit: { layer: 12 },
  UiOpenTui: { layer: 12 },
  UiOpenTuiTesting: { layer: 13 },
  UiDevTools: { layer: 13 },
  UiNative: { layer: 12 },
  UiNativeKit: { layer: 13 },
  UiNativeTesting: { layer: 13 },
}

export const UI_PACKAGE_NAMES = Object.keys(UI_PACKAGES).sort()

export const SKIP_UI_SPECS = new Set([
  "effect/ui/html/HtmlServerVite",
  "effect/ui/html/MarkdownVite",
  "effect/ui/html/MarkdownContent",
  "effect/ui/html/HtmlServerViteDocument",
  "@effect/ui-devtools/node/DevToolsVite",
  "@effect/ui-native/node/NativeMetro",
  "@effect/ui-native/node/NativeVitest",
  "@effect/ui-native/assets",
])

export function resolveUiPkg(spec) {
  if (SKIP_UI_SPECS.has(spec)) return undefined
  if (spec.startsWith("effect/ui/html/testing/")) return "UiHtmlTesting"
  if (spec.startsWith("effect/ui/html/")) return "UiHtml"
  if (spec.startsWith("effect/ui/testing/")) return "UiTesting"
  if (spec.startsWith("effect/ui/kit/")) return "UiKit"
  if (spec.startsWith("effect/ui/")) return "Ui"
  if (spec.startsWith("@effect/ui-opentui/testing/")) return "UiOpenTuiTesting"
  if (spec.startsWith("@effect/ui-opentui/")) return "UiOpenTui"
  if (spec.startsWith("@effect/ui-devtools/")) return "UiDevTools"
  if (spec.startsWith("@effect/ui-native/kit/")) return "UiNativeKit"
  if (spec.startsWith("@effect/ui-native/testing/")) return "UiNativeTesting"
  if (spec.startsWith("@effect/ui-native/")) return "UiNative"
  return undefined
}
