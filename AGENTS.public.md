# opraying/effect-ui — Consumer Guide

## Architecture

`opraying/effect-ui` provides typed MoonBit bindings (`js` target) over Effect UI (`effect/ui`, `effect/ui/html`, `effect/ui/kit`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native`) and `opraying/effect`. Component state, commands, subscriptions, and views follow the Elm Architecture (`init` / `update` / `view`) without a duplicate JS UI runtime, with `UiReactive` offering an opt-in fine-grained signal bridge over `opraying/reactive`.

## Packages

- Core: `Ui` (components, `ViewCtx`, `TypedRoutes`, `FormValidator`, queries, virtualizer), `UiReactive` (fine-grained signal/DOM bindings)
- Browser & Headless UI: `UiHtml` (HTML elements, `component`, `browser_host_layer`, `render_to_html`, `browser_router`), `UiKit` (headless widgets)
- Terminal & Native: `UiOpenTui` (terminal elements & host), `UiNative` (React Native elements & host), `UiNativeKit` (native animations, alerts, accessibility)
- DevTools & Testing: `UiDevTools`, `UiTesting`, `UiHtmlTesting`, `UiOpenTuiTesting`, `UiNativeTesting`

## Common Usage Patterns

```moonbit
// 1. Typed route definitions and parsing (no DOM required)
enum AppRoute {
  Home
  Item(String)
}
let router = @Ui.TypedRoutes::make(
  [("Home", @Ui.UiRoute::make("/")), ("Item", @Ui.UiRoute::make("/items/:id", param_names=["id"]))],
  decode=fn(m) {
    match m.tag() {
      "Home" => Some(Home)
      "Item" => m.param("id").map(fn(id) { Item(id) })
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

// 2. Testing a component under UiTesting with scoped TestHost
let prog = @Effect.gen(g => {
  let root = @UiTesting.mount_test_root(comp, 10).bind(g)
  @UiTesting.test_host_settle().bind(g)
  root.click_text("+")
  @UiTesting.test_host_settle().bind(g)
  (root.model(), root.text())
})
```

## Consumer Invariants & Pitfalls

- **Satisfy Effect environment & scope explicitly**: Host mounting (`mount_test_root`, `browser_host_mount_effect`, `open_tui_host_mount_effect`, `native_app_mount_effect`) requires `@Effect.HasScope` plus the host capability; compose via `scoped_some` and `provide_layer` / `provide_layer_some`.
- **Keep host-specific packages separate**: Import `UiHtml` for DOM/SSR, `UiOpenTui` for terminal apps, and `UiNative` / `UiNativeKit` for React Native; only install peer npm packages required by the host you target.
- **Opt into `UiReactive` selectively**: Standard components re-render `view` from `Model`; reserve `@UiReactive` (`bind_text`, `bind_attr`, `scoped_owner`) for isolated reactive subtrees.
- **JS target only**: Every package targets `--target js` and expects npm `effect` at runtime.
