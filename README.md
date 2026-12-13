# opraying/effect-ui

Effect UI for MoonBit (`js` target), built directly on `opraying/effect` and `opraying/reactive`. Components, views, queries, routes, and host services wrap the upstream Effect UI objects directly with zero second runtime and no `opraying/js` dependency.

- **Supported targets**: `js`
- **Dependencies**: `opraying/effect`, `opraying/reactive` (plus npm `effect` and optional host/peer packages `@effect/ui-devtools`, `@effect/ui-opentui`, `@effect/ui-native`)

## Packages

| Group | Packages | Role |
| --- | --- | --- |
| Core & Reactivity | `opraying/effect-ui/Ui` | Elm-Architecture component model (`UiComp`, `ViewCtx`, `ViewNode`, `IssuedCmd`, `SubItem`), typed routing (`UiRoute`, `TypedRoutes`), form validation (`FormValidator`, `FormRule`), queries, virtualizer |
| | `opraying/effect-ui/UiReactive` | Opt-in fine-grained reactive bindings (`bind_attr`, `bind_class`, `bind_style`, `bind_text`, `scoped_owner`, `stream_from_signal`, `sub_from_signal`) over `opraying/reactive` |
| Web & Headless UI | `opraying/effect-ui/UiHtml` | Browser DOM elements (`div`, `span`, `button`, `a`), `component`, browser host mounting (`browser_host_layer`, `browser_host_mount`), SSR (`render_to_html`, `SsrResult`), browser router |
| | `opraying/effect-ui/UiKit` | Headless accessible UI primitives (`accordion`, `alert_dialog`, `autocomplete`, `button`, `calendar`, `checkbox`, `combobox`, `dialog`, `drawer`) |
| Terminal & Native | `opraying/effect-ui/UiOpenTui` | Terminal UI elements and host (`box`, `input`, `component`, `open_tui_host_layer`, `open_tui_host_mount`, `open_tui_host_run`, `quit_cmd`) |
| | `opraying/effect-ui/UiNative` | React Native primitives and host (`view`, `text`, `scroll`, `input`, `component`, `native_app_mount`, `native_app_register`) |
| | `opraying/effect-ui/UiNativeKit` | Native animations, alerts, accessibility announcements, and app-state helpers |
| DevTools & Testing | `opraying/effect-ui/UiDevTools` | Inspector and DevTools layers (`dev_tools_layer`, `dev_tools_server_layer`, `headless_layer`, `Inspector`) |
| | `opraying/effect-ui/UiTesting`, `UiHtmlTesting`, `UiOpenTuiTesting`, `UiNativeTesting` | Host-neutral test harness (`test_host_layer`, `mount_test_root`, `story_open`, `story_check`), SSR/DOM testing, OpenTUI cursor/events, and iOS/Android simulated test devices |

## Usage

Add `opraying/effect-ui` to your `moon.mod` and install npm runtime dependencies (`effect`, plus `@effect/ui-devtools`, `@effect/ui-opentui`, or `@effect/ui-native` as needed):

```json
{
  "opraying/effect-ui": "0.9.2"
}
```

Define a component with `@UiHtml.component`, render HTML via `render_to_html`, or test interactions deterministically with `@UiTesting.mount_test_root`:

```moonbit
enum CounterMsg {
  Inc
}

async fn main {
  let comp : @Ui.UiComp[Int32, Int32, CounterMsg, @Effect.NoEnv] = @UiHtml.component(
    "Counter",
    init=fn(ctx) { ctx.set(ctx.props()) },
    update=fn(ctx, msg) {
      match msg {
        Inc => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiHtml.div(h).children([
        @UiHtml.span(h).text_child("count=\{count} "),
        @UiHtml.button(h).on_click(Inc).text_child("+"),
      ])
    },
  )
  let ssr = @Async.wait(@UiHtml.render_to_html(comp, 10))
  println(ssr.html())
}
```

### Runtime Notes

- **Target restriction**: `opraying/effect-ui` compiles only for `--target js`.
- **Optional host peers**: `UiDevTools`, `UiOpenTui`, and `UiNative` dynamically import `@effect/ui-devtools`, `@effect/ui-opentui`, and `@effect/ui-native` when used; core `Ui` and `UiHtml` require only `effect`.
- **Pure-MoonBit UI**: For a cross-target (`native+js`) pure-MoonBit UI stack, use `opraying/ui`.

## Changelog & License

See [CHANGELOG.md](CHANGELOG.md) for release history and [LICENSE](LICENSE) (Apache-2.0). Copyright the opraying contributors. Effect is MIT, copyright the Effect authors.
