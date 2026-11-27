# opraying/ui

Effect-TS UI for MoonBit. MoonBit compiles **to JavaScript**. Components, views, queries, routers, HTML SSR, headless UI kit helpers, OpenTUI bindings, devtools, and testing harnesses are the upstream `@effect/ui*` objects themselves, typed directly with `Effect`, `Layer`, `Schema`, and `Stream` from [`opraying/effect`](https://github.com/opraying/mbt-effect). There is no second UI runtime and no dependency on `opraying/js`.

Upstream: [`Effect-TS/ui`](https://github.com/Effect-TS/ui) (`ec0cf0e`: `@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui`).

```bash
./scripts/ui-build.sh setup
./scripts/ui-build.sh generate
./scripts/ui-build.sh check
./scripts/ui-build.sh test
```

`moon.mod` depends on `opraying/effect@0.3.13` and `moonbitlang/async@0.22.10` (`for "test"` / `counter-ssr` awaiting via `@Async.wait`). The npm side pins `effect@4.1.6`, `@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@opentui/core@0.9.9`, and `happy-dom@21.0.4`.

| MoonBit package | Upstream | Modules |
| --- | --- | --- |
| `Ui` | `@effect/ui/*` (core, `Component`, `View`, `Command`, `Query`, `Subscription`, `Route`, `Router`, `Head`, `MessageLog`, `Validation`, …) | 15 |
| `UiTesting` | `@effect/ui/testing/*` (`TestHost`, `Story`, `Play`, `Locator`, `Ffi`, `Errors`) | 7 |
| `UiHtml` | `@effect/ui/html/*` (`Html`, `HtmlServer`, `HtmlHydrate`, `BrowserHost`, `Markdown`, `MarkdownParser`, …) | 16 |
| `UiHtmlTesting` | `@effect/ui/html/testing/*` (`Ssr`, `HtmlPlay`, `TestDom`, `TestMediaQueries`, …) | 9 |
| `UiKit` | `@effect/ui-kit/*` (`Button`, `Dialog`, `Tabs`, `Typeahead`, `VirtualList`, `DataTable`, …) | 49 |
| `UiOpenTui` | `@effect/ui-opentui/*` (`OpenTui`, `OpenTuiHost`, `OpenTuiRuntime`, `Node`, …) | 5 |
| `UiOpenTuiTesting` | `@effect/ui-opentui/testing/*` (`OpenTuiTest`, `TestOpenTuiEvents`) | 2 |
| `UiDevTools` | `@effect/ui-devtools/{DevTools,DevToolsHeadless,Inspector,node/DevToolsServer}` | 4 |

Excluded upstream targets: Vite plugins (`HtmlServerVite`, `MarkdownVite`, `DevToolsVite`), ambient-only virtual modules (`MarkdownContent`, `HtmlServerViteDocument`), and barrel `index` re-exports.

## Typed Components, Testing, and SSR

Define components with `@Ui.UiComp::make` or `@UiHtml.html_component`, drive state deterministically with `@UiTesting.story_open` or `@UiTesting.mount_test_root`, and render SSR HTML with `@UiHtml.render_to_html`:

```mbt nocheck
let counter : @Ui.UiComp[Int, Int, Msg, @Effect.NoEnv] = @UiHtml.html_component(
  "Counter",
  init=fn(ctx) { ctx.set(ctx.props()) },
  update=fn(ctx, msg) { match msg { Inc => ctx.set(ctx.model() + 1) } },
  view=fn(h, count) {
    @UiHtml.html_div(h).children([
      @UiHtml.html_span(h).text_child("count=" + count.to_string()),
      @UiKit.kit_button_view(h, "+", on_press=Inc),
    ])
  },
)
```

- **Capability tracking**: `@Ui.QueryKey::get` requires `@Ui.HasCache` (`@Ui.query_cache_layer()`); `@Ui.router_current` requires `@Ui.HasRouter` (`@Ui.router_memory_layer(...)`); `@UiTesting.mount_test_root` requires `@Effect.HasScope + @UiTesting.HasTestHost` (`@UiTesting.test_host_layer()`).
- **Synchronous pure core**: `Ui`, `UiKit`, and `@UiTesting.story_open` run cleanly via `.run_sync()` in both Node and Hermes bytecode (`examples/app`).
