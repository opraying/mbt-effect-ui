# opraying/effect-ui

Effect-TS UI for MoonBit. MoonBit compiles **to JavaScript**. Components, views, queries, routers, HTML SSR, headless UI kit helpers, OpenTUI bindings, devtools, and testing harnesses are the upstream `@effect/ui*` objects themselves, typed directly with `Atom`, `Effect`, `Layer`, `Schema`, `State`, and `Stream` from [`opraying/effect`](https://github.com/opraying/mbt-effect). There is no second UI runtime and no dependency on `opraying/js`.

Upstream: [`Effect-TS/ui`](https://github.com/Effect-TS/ui) (`ec0cf0e`: `@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui`).

```bash
./scripts/effect-ui-build.sh setup
./scripts/effect-ui-build.sh generate
./scripts/effect-ui-build.sh check
./scripts/effect-ui-build.sh test
```

`moon.mod` depends on `opraying/effect@0.4.4`; async tests use the standard library's `moonbitlang/core/async` (`for "test"`). The npm side pins `effect@4.1.7`, `@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@opentui/core@0.9.9`, and `happy-dom@21.0.4`.

| MoonBit package | Upstream | Modules |
| --- | --- | --- |
| `Ui` | `@effect/ui/*` (core, `Component`, `View`, `Command`, `Query`, `Subscription`, `Route`, `Router`, `Head`, `MessageLog`, `Validation`, …) | 15 |
| `UiTesting` | `@effect/ui/testing/*` (`TestHost`, `Story`, `Play`, `Locator`, `Ffi`, `Errors`) | 7 |
| `UiHtml` | `@effect/ui/html/*` (`Html`, `HtmlServer`, `HtmlHydrate`, `BrowserHost`, `Markdown`, `MarkdownParser`, …) | 16 |
| `UiHtmlTesting` | `@effect/ui/html/testing/*` (`Ssr`, `HtmlPlay`, `TestDom`, `TestMediaQueries`, …) | 9 |
| `UiKit` | `@effect/ui-kit/*` (`Button`, `Checkbox`, `Switch`, `Tabs`, `Dialog`, `Typeahead`, `VirtualList`, …) | 49 |
| `UiOpenTui` | `@effect/ui-opentui/*` (`OpenTui`, `OpenTuiHost`, `OpenTuiRuntime`, `Node`, …) | 5 |
| `UiOpenTuiTesting` | `@effect/ui-opentui/testing/*` (`OpenTuiTest`, `TestOpenTuiEvents`) | 2 |
| `UiDevTools` | `@effect/ui-devtools/{DevTools,DevToolsHeadless,Inspector,node/DevToolsServer}` | 4 |
| `UiReactive` | Opt-in fine-grained reactivity bridge over `opraying/reactive@0.1.0` (`SubItem`/`Stream`/`Scope`/zero-VDOM `Mount` binders) | 1 |

Excluded upstream targets: Vite plugins (`HtmlServerVite`, `MarkdownVite`, `DevToolsVite`), ambient-only virtual modules (`MarkdownContent`, `HtmlServerViteDocument`), and barrel `index` re-exports.

## Typed Components, Testing, SSR, and Effect Integration

Define components with `@Ui.UiComp::make`, `@Ui.UiEmitComp::make`, or `@UiHtml.html_component` (optionally passing `@Ui.AnySchema::from(@Ui.schema_from_json())` for JSON-serializable MoonBit ADTs/structs), compose child trees with `h.child` / `h.child_on` and `@Ui.ElemRef[N]`, drive state deterministically with `@UiTesting.story_open` (`resolve_cmd`, `resolve_service`, `fail_service`) or `@UiTesting.mount_test_root`, and render SSR HTML with `@UiHtml.render_to_html`:

```mbt nocheck
let counter : @Ui.UiComp[Int32, Int32, Msg, @Effect.NoEnv] = @UiHtml.html_component(
  "Counter",
  init=fn(ctx) { ctx.set(ctx.props()) },
  update=fn(ctx, msg) { match msg { Inc => ctx.set(ctx.model() + 1) } },
  view=fn(h, count) {
    @UiHtml.html_div(h).children([
      @UiHtml.html_span(h).text_child("count=" + count.to_string()),
      @UiHtml.html_button(h).on_click(Inc).text_child("+"),
    ])
  },
)
```

- **Capability & Command services**: `@Ui.QueryKey` / `@Ui.BoundQuery` (`get`, `peek`, `changes`, `prefetch`, `comp_query`, `to_layer`) return `@Atom.AsyncResult[A, E]` and require only `@Ui.HasCache` (`BoundQuery` carries its own fetcher; `QueryKey::to_layer_effect` builds fetchers that need services); components accept declarative `queries?` via `@Ui.CompQuery`, discharge query layers via `.provide_query(...)`, and read results with `{ViewCtx, UpdateCtx, EmitUpdateCtx}::query_result`; `@Ui.CmdService` separates service capability requirements from `to_layer`; `@Ui.TypedRoutes[R]` decodes/prints MoonBit route ADTs; `@Ui.SubItem::{make, make_keyed, from_stream}` subscribe to Effect `Stream`s (e.g. `Stream::from_pubsub`, `Stream::changes`); `@Ui.FormValidator` projects fields into `FieldView[String]`.
- **Headless UiKit parts**: `@UiKit.{kit_checkbox, kit_switch, kit_tabs, kit_dialog, kit_collapsible, kit_accordion, kit_accordion_item, kit_radio_group, kit_tooltip, kit_popover, kit_select, kit_progress, kit_slider}` decorate `@UiHtml.html_*` element builders cleanly inside `html_component`.
- **Unit (`()`) messages & real browser E2E**: `Msg = Unit` / `Ev = Unit` events pass safely through frozen sentinel boxing in `internal/ffi` (`None` stays ignored); `./scripts/effect-ui-build.sh browser-e2e` verifies SSR `"~query"` hydration, ARIA toggles, `ElemRef` focus, and top-layer `<dialog popover="manual">` in Real Headless Chromium via `opraying/playwright`.
- **Synchronous pure core**: `Ui`, `UiKit`, `TypedRoutes`, `FormValidator`, and `@UiTesting.story_open` run cleanly via `.run_sync()` in both Node and Hermes bytecode (`examples/app`).
- **Reference app**: `examples/tasks` is a full task tracker (typed routes, SSR-dehydrated component queries, command services with cache invalidation, typed API errors, form validation, Kit tabs/checkbox/dialog, child components, PubSub push subscription) with tests covering SSR, a complete TestHost user flow, and Story-driven update logic.