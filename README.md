# opraying/effect-ui

Effect-TS UI for MoonBit. MoonBit compiles **to JavaScript**. Components, views, shared atoms, queries, routers, HTML SSR, headless UI kit helpers, OpenTUI bindings, React Native / Fabric bindings, devtools, and testing harnesses are the upstream `effect/ui*` and `@effect/ui-*` objects themselves, typed directly with `Atom`, `Effect`, `Layer`, `Schema`, `State`, and `Stream` from [`opraying/effect`](https://github.com/opraying/mbt-effect). There is no second UI runtime and no dependency on `opraying/js`.

Upstream: [`Effect-TS/effect`](https://github.com/Effect-TS/effect) (`4641c9c7`: `effect/ui/*`, `effect/ui/kit/*`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native`).

```bash
./scripts/effect-ui-build.sh setup
./scripts/effect-ui-build.sh generate
./scripts/effect-ui-build.sh check
./scripts/effect-ui-build.sh test
```

`moon.mod` (`0.8.0`) depends on `opraying/effect@0.8.0` and `opraying/reactive@0.1.0`; async tests use the standard library's `moonbitlang/core/async` (`for "test"`). The npm side pins the unified `4641c9c7` snapshot (`effect`, `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native`, `@effect/platform-browser`, `@effect/platform-node`), `@opentui/core@0.9.9`, and `happy-dom@21.0.4`.

| MoonBit package | Upstream | Modules |
| --- | --- | ---: |
| `Ui` | `effect/ui/*` (`Component`, `View`, `UiAtom`, `Feature`, `Command`, `Query`, `QueryPersistence`, `Subscription`, `Route`, `Router`, `Virtualizer`, `Head`, `MessageLog`, `Validation`, …) | 19 |
| `UiTesting` | `effect/ui/testing/*` (`TestHost`, `Story`, `Scene`, `Case`, `Play`, `Locator`, `Ffi`, `Errors`) | 8 |
| `UiHtml` | `effect/ui/html/*` (`Html`, `HtmlServer`, `HtmlHydrate`, `BrowserHost`, `HtmlFiles`, `Markdown`, `MarkdownParser`, …) | 16 |
| `UiHtmlTesting` | `effect/ui/html/testing/*` (`Ssr`, `HtmlPlay`, `HtmlLocator`, `BrowserCase`, `HtmlScene`, `TestDom`, `TestMediaQueries`, …) | 11 |
| `UiKit` | `effect/ui/kit/*` (43 headless widget overlays: `Button`, `Checkbox`, `Switch`, `Tabs`, `Dialog`, `AlertDialog`, `Menu`, `Combobox`, `Calendar`, `DatePicker`, `Drawer`, `NavigationMenu`, `OTPField`, `SortableList`, `VirtualList`, `VirtualGrid`, …) | 55 |
| `UiOpenTui` | `@effect/ui-opentui/*` (`OpenTui`, `OpenTuiHost`, `OpenTuiCommand`, `OpenTuiRuntime`, `Node`) | 5 |
| `UiOpenTuiTesting` | `@effect/ui-opentui/testing/*` (`OpenTuiTest`, `OpenTuiPlay`, `TestOpenTuiEvents`) | 3 |
| `UiDevTools` | `@effect/ui-devtools/{DevTools,DevToolsHeadless,Inspector,node/DevToolsServer}` | 4 |
| `UiNative` | `@effect/ui-native/*` (`Native`, `NativeApp`, `NativeHost`, `NativeHttpClient`, `NativeRouter`) | 5 |
| `UiNativeKit` | `@effect/ui-native/kit/*` (`Pressable`, `Pan`, `Animation`, `VirtualList`, `Stack`, `Modal`, `SafeArea`, `Drawer`, `Image`, `RefreshControl`, `ActivityIndicator`, `Switch`, `Css`, `PlatformColor`, device APIs, …) | 35 |
| `UiNativeTesting` | `@effect/ui-native/testing/*` (`TestDevice`) | 1 |
| `UiReactive` | Opt-in fine-grained reactivity bridge over `opraying/reactive@0.1.0` (`SubItem`/`Stream`/`Scope`/zero-VDOM `Mount` binders) | 1 |

Excluded upstream targets: build plugins (`HtmlServerVite`, `MarkdownVite`, `DevToolsVite`, `NativeMetro`, `NativeVitest`), ambient-only virtual modules (`MarkdownContent`, `HtmlServerViteDocument`, `@effect/ui-native/assets`), and barrel `index` re-exports.

## Typed Components, Testing, SSR, Native, and Effect Integration

Define components with `@Ui.UiComp::make`, `@Ui.UiEmitComp::make`, `@UiHtml.component`, `@UiOpenTui.component`, or `@UiNative.component` (optionally passing `@Ui.AnySchema::from(@Ui.schema_from_json())` for JSON-serializable MoonBit ADTs/structs), compose child trees with `h.child` / `h.child_on` / `h.keep_alive` and `@Ui.ElemRef[N]`, drive state deterministically with `@UiTesting.story_open` (`explore`, `check`, `resolve_cmd`, `resolve_service`, `fail_service`) or `@UiTesting.mount_test_root`, and render SSR HTML with `@UiHtml.render_to_html`:

```mbt nocheck
let counter : @Ui.UiComp[Int32, Int32, Msg, @Effect.NoEnv] = @UiHtml.component(
  "Counter",
  init=fn(ctx) { ctx.set(ctx.props()) },
  update=fn(ctx, msg) { match msg { Inc => ctx.set(ctx.model() + 1) } },
  view=fn(h, count) {
    @UiHtml.div(h).children([
      @UiHtml.span(h).text_child("count=" + count.to_string()),
      @UiHtml.button(h).on_click(Inc).text_child("+"),
    ])
  },
)
```

- **Shared atoms, features, queries, and virtualization**: `@Ui.SharedAtom` / `WritableSharedAtom` / `AtomFamilyKey` (`UiAtom`), `@Ui.Feature` (`make`/`to_layer`/`render`), `@Ui.QueryKey` / `@Ui.BoundQuery` / `@Ui.StreamQueryKey` (`QueryPersistence::layer_kvs`, `reactivity_keys`, `comp_query`, `to_layer`), `@Ui.VirtualProps` / `VirtualPlan` / `ScrollTo`, and `#11188` `KeepAliveScope`.
- **Headless UiKit parts (43 widgets)**: `@UiKit.{button, checkbox, switch, tabs, dialog, alert_dialog, menu, menubar, context_menu, combobox, autocomplete, calendar, range_calendar, date_field, date_picker, drawer, navigation_menu, number_field, otp_field, sortable_list, scroll_area, toolbar, toggle, toggle_group, toast_provider, time_field, avatar, meter, separator, field, fieldset, form, virtual_list, virtual_grid, ...}` decorate `@UiHtml.*` builders cleanly inside `component`.
- **React Native / Fabric (`UiNative`, `UiNativeKit`, `UiNativeTesting`)**: Full typed FFI + builders for `@effect/ui-native` (`view`, `text`, `scroll`, `input`, `pressable`, `pan`, `Animation`, `virtual_list`, `stack`, `modal`, `safe_area`, `drawer`, `image`, `refresh_control`, `activity_indicator`, `switch_`, `Css`, `PlatformColor`, device APIs, and `TestDevice`).
- **Unit (`()`) messages & real browser E2E**: `Msg = Unit` / `Ev = Unit` events pass safely through frozen sentinel boxing in `internal/ffi` (`None` stays ignored); `./scripts/effect-ui-build.sh browser-e2e` verifies SSR `"~query"` hydration, ARIA toggles, `ElemRef` focus, and top-layer dialogs in Real Headless Chromium via `opraying/playwright`.
- **Synchronous pure core**: `Ui`, `UiKit`, `TypedRoutes`, `FormValidator`, and `@UiTesting.story_open` run cleanly via `.run_sync()` in both Node and Hermes bytecode (`examples/app`).
- **Reference app**: `examples/tasks` is a full task tracker (typed routes, SSR-dehydrated component queries, command services with cache invalidation, typed API errors, form validation, Kit tabs/checkbox/dialog, child components, PubSub push subscription) with tests covering SSR, a complete TestHost user flow, and Story-driven update logic.
