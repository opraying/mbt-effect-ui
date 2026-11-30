// Typed MoonBit frontend & terminal UI framework over Effect UI (`@effect/ui`,
// `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui`) and `opraying/effect`.
// MoonBit compiles to JS; there is no second UI runtime and no dependency on `opraying/js`.

name = "opraying/effect-ui"

version = "0.7.3"

repository = "https://github.com/opraying/mbt-effect-ui"

readme = "README.md"

license = "Apache-2.0"

keywords = [
  "effect-ui",
  "ui",
  "elm-architecture",
  "html",
  "ssr",
  "opentui",
  "effect",
  "typescript",
  "js",
  "ffi",
  "moonbit",
]

preferred_target = "js"

supported_targets = "js"

description = "Effect UI for MoonBit: typed Elm-Architecture components, HTML/SSR/hydration, headless UI kit, DevTools, and OpenTUI over opraying/effect"

import {
  "opraying/effect@0.7.2",
  "opraying/reactive@0.1.0",
}
