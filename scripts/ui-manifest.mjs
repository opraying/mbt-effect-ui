// MoonBit package map for `@effect/ui*` libraries (`Effect-TS/ui` at commit `ec0cf0e`).
//
// Not mapped (deliberately):
// - `@effect/ui/html/HtmlServerVite` — Vite build-time plugin.
// - `@effect/ui/html/MarkdownVite` — Vite build-time plugin.
// - `@effect/ui/html/MarkdownContent` — ambient-only virtual module `.d.ts`.
// - `@effect/ui/html/HtmlServerViteDocument` — ambient-only virtual module `.d.ts`.
// - `@effect/ui-devtools/node/DevToolsVite` — Vite build-time plugin.
// - Index barrels (`index`, `testing/index`, `html/index`, `html/testing/index`, `node/index`).
// - `effect` — existing `opraying/effect@0.3.13`.

export const UI_NPM_PACKAGES = [
  "@effect/ui",
  "@effect/ui-kit",
  "@effect/ui-devtools",
  "@effect/ui-opentui",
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
}

export const UI_PACKAGE_NAMES = Object.keys(UI_PACKAGES).sort()

export const SKIP_UI_SPECS = new Set([
  "@effect/ui/html/HtmlServerVite",
  "@effect/ui/html/MarkdownVite",
  "@effect/ui/html/MarkdownContent",
  "@effect/ui/html/HtmlServerViteDocument",
  "@effect/ui-devtools/node/DevToolsVite",
])

export function resolveUiPkg(spec) {
  if (SKIP_UI_SPECS.has(spec)) return undefined
  if (spec.startsWith("@effect/ui/html/testing/")) return "UiHtmlTesting"
  if (spec.startsWith("@effect/ui/html/")) return "UiHtml"
  if (spec.startsWith("@effect/ui/testing/")) return "UiTesting"
  if (spec.startsWith("@effect/ui/")) return "Ui"
  if (spec.startsWith("@effect/ui-kit/")) return "UiKit"
  if (spec.startsWith("@effect/ui-opentui/testing/")) return "UiOpenTuiTesting"
  if (spec.startsWith("@effect/ui-opentui/")) return "UiOpenTui"
  if (spec.startsWith("@effect/ui-devtools/")) return "UiDevTools"
  return undefined
}
