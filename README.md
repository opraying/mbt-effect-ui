# opraying/effect-ui

Effect UI for MoonBit. A component is the upstream component: the same update function, the same view, the same services. `Effect` comes from `opraying/effect`. There is no second UI runtime and no dependency on `opraying/js`.

The pure-MoonBit UI, which also runs on `native`, is `opraying/ui`.

## Scripts

`./scripts/effect-ui-build.sh` is the entry point: `setup`, `generate`, `check`, and `test`. `./scripts/ci.sh` is the full gate. `./scripts/new-app.sh` scaffolds an example. Commands and invariants are in `AGENTS.md`.

## Design

The surface is `effect/ui`, `effect/ui/html`, and `effect/ui/kit` inside [Effect](https://github.com/Effect-TS/effect), plus devtools, OpenTUI, and native UI from the same repository. Core packages stay one-to-one with that surface. `UiReactive` is the optional bridge onto `opraying/reactive`. The upstream pin lives in the repository `package.json`.

## Example

`examples/app` parses a typed route without mounting a document:

```moonbit
let home = @Ui.UiRoute::make("/")
let item = @Ui.UiRoute::make("/items/:id", param_names=["id"])
let router = @Ui.TypedRoutes::make(
  [("Home", home), ("Item", item)],
  decode=fn(m) { /* tag and params to AppRoute */ None },
  encode=fn(r) { @Ui.MatchedRoute::make("Home") },
)
let _ = router.parse("/items/42")
```

`examples/tasks` is a task list with server rendering and client hydration. `examples/counter-ssr` is the smaller rendering case.

## Packages

`Ui` is the component model, router, query, and virtualizer. `UiHtml` and `UiKit` are the browser elements and the headless widgets. `UiOpenTui` is the terminal. `UiNative` and `UiNativeKit` are the React Native host. `UiDevTools` and the testing packages sit beside them.

## License

Apache-2.0. Copyright the opraying contributors.

Effect is MIT, copyright the Effect authors.
