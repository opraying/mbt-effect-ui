# Upstream boundaries

Every surprising behaviour found while wrapping `@effect/ui` falls into one of three groups. Each entry names the test that pins it.

- **Upstream design**: deliberate `@effect/ui` behaviour. The wrapper adapts to it, and its types make the constraint visible.
- **Upstream inconsistency**: two upstream code paths disagree. These could be reported upstream, and the wrapper neutralises them.
- **Wrapper**: a defect or limitation in this package, either fixed or documented.

## Upstream design

| Behaviour | Wrapper response | Pinned by |
|---|---|---|
| A handler result of `undefined` means "no message". MoonBit `()` *is* JS `undefined`. | Every MoonBit value handed to JS as a message, event, or Command result goes through `@ffi.box_value`. Component `update` / `on_emit` unbox. | `UiTesting/soundness_test.mbt` |
| `Query.Service.toLayer(fn)` calls the fetcher with **no** services. | Fetchers are typed `(Args) -> Effect[A, E, NoEnv]`. Fetchers that need services use `QueryKey::to_layer_effect`. | `Ui/ui_test.mbt` (BoundQuery / to_layer_effect) |
| `Query.get / prefetch / changes` need the query's fetcher service in context, besides `Cache`. | `BoundQuery` provides its own fetcher (`Effect.provideService`). | `Ui/ui_test.mbt`, inference cases 100/101 |
| A Story never runs fetchers. Every declared component query must be loaded, failed, or kept pending before the next step. | `StoryCursor::{loaded, load_failed, keep_pending}` take a typed `QuerySlot`, so the value type is checked. | `examples/tasks/app/app_test.mbt`, inference case 110 |
| `Router.currentRoute` dies when the URL does not parse. | `TypedRoutes::current` returns `R?`. | `Ui/ui_test.mbt` |
| Host listeners (Atom bridge, OpenTUI/Browser events) are `Subscription.direct` connectors and never run `stream`. | `SubItem::map` maps both the stream and the direct connector. | `UiTesting/ui_testing_test.mbt` |
| Mounting excludes only the host service from a component's requirements (`Exclude<R, Host>`). Everything else must be provided. | `mount_in_element`, `mount_test_root`, `ssr_verify_typed`, and `opentui_test_mount_typed` accept only `NoEnv` components. `mount_by_id` / `hydrate_by_id` / `render_to_html` carry `R` through. | inference cases 106/107 |

| Every component declares a `model` Schema, and SSR ships the Model through its JSON codec. If encoding fails, the instance is "deferred" and the client builds it fresh. | Without `model_schema` / `props_schema` / `value_schema`, the wrapper's default Schema (`ffi_mbt_data_schema`) encodes only values that survive JSON unchanged: primitives, tuples, `Array`s without `None` holes, and structs built from those. Enums (their `$tag` lives on the prototype), `Map`, `Int64`, `BigInt`, `Bytes`, `Json` and NaN are refused on *encode* only, so the type guard and in-memory uses (query patches) are unaffected. A refused Model or query entry is left out of the SSR state and the component is deferred: the client re-runs `init` and refetches, and upstream logs a warning naming the fix. Models that should hydrate derive `ToJson`/`FromJson` and pass `model_schema=AnySchema::from(schema_from_json())`. `FormState` implements both codecs, so it can live inside such a Model. | `UiHtml/ui_html_test.mbt` (enum model), `examples/tasks/app/app_test.mbt`, browser e2e |
| Query args become the cache key through the args Schema and a canonical JSON form that rejects class instances. | Without `args_schema`, only primitives and tuples/arrays of them work as args; a struct or enum arg makes upstream throw "the encoded args hold a value JSON can't carry". Pass `args_schema=AnySchema::from(schema_from_json())` for those. | upstream error message |
| `View.attr(name, value)` takes `string \| undefined`, where `undefined` removes the attribute. | `bool_attr` maps `true` to `""` and `false` to `undefined`. | `UiHtml/ui_html_test.mbt` |
| A child's `onEmit` record must cover every event tag (`onEmit[event._tag](event)`), and Kit components add events over time (`Dialog` gained `Settled`). | Kit helpers pass a function that routes known tags and ignores the rest. | browser e2e (tasks delete dialog) |
| Kit is headless: popups have no box until the app styles them. | The example ships its own CSS; nothing to fix in the wrapper. | browser e2e |
| `TestHost` does not model browser semantics (`disabled` attribute values, top-layer visibility, transitions). | Real-browser e2e for `examples/tasks` in `scripts/test-browser-e2e.sh`. | browser e2e |

## Upstream inconsistency

| Behaviour | Wrapper response | Pinned by |
|---|---|---|
| The runtime delivers `undefined` from Commands and Subscriptions to `update` (`commandRun` / `subscriptionRun` → `Kernel.send`). Story `dispatch` drops it ("`undefined` is a handler's no message"), so the same component behaves differently under Story and under a real host. | Boxing (above) makes a `Unit` message an object on both paths. | `soundness_test.mbt`: "Story settles Unit-valued queries and Unit service results" fails without boxing (`(0, 0, 0)`) |

## Wrapper: fixed in 0.4.0

- `UiComp::provide` / `UiEmitComp::provide` returned a component with an *arbitrary* requirement type. Any layer could "discharge" anything, which died at run time with `Service not found`. `provide` is now exact, and `provide_some(layer, proof)` handles partial provision. Pinned by inference cases 106, 108, and 109.
- Mount and test helpers dropped the component's requirements. Pinned by inference case 107.
- The default `props` Schema and query `value` Schema were also `Schema.Any`, so an enum query value hydrated corrupted. Both now use the same default as the Model. Pinned by `UiHtmlTesting` (struct value hydrates, enum value refetched).
- The default `model` Schema was `Schema.Any`, so a MoonBit Model holding an enum hydrated as `{"_0":0}` with the tag lost, and the client then rendered the wrong page. Found by the tasks browser e2e. The default no longer ships the Model; see above.
- `bool_attr(name, false)` rendered `disabled="false"`, which browsers treat as disabled. Found by the tasks browser e2e.
- Kit `onEmit` records crashed the parent component (`i[e._tag] is not a function`) on events they did not list. Found by the tasks browser e2e.
- `QueryKey::{get, changes, prefetch}` needed a fetcher layer the types did not track. They are now private: imperative reads go through `BoundQuery` / `QueryKey::bind(fetcher)`, and `to_layer_effect` dependencies surface as the component's requirement. Pinned by `soundness_test.mbt` ("to_layer_effect fetcher dependencies…") and inference cases 100/101.
- Unit results from Commands, `cmd_succeed`, HTML commands (`focus`/`blur`/`measure`/`pick`), Subscriptions, `StoryCursor::send`/`resolve_cmd`, `TestRoot::send`, and `emit` were passed unboxed.
- `SubItem::map` skipped direct subscriptions.
- `BoundQuery::get` died without the fetcher layer.
- `schema_from_json` decoded twice.
- `virtual_list_window` divided by zero.
- Query args were boxed inconsistently between imperative and declarative reads.

## Wrapper: known limitations

- `ViewCtx::query_result(name)` / `UpdateCtx::query_result(name)` are string-keyed, so the caller asserts `A`/`E`. Prefer `QuerySlot::read` / `read_update`.
- `CmdService[Args, A, E, R]`'s `R` is a phantom capability tag that the app declares (for example `#external type TaskApi`). Upstream has no type-level name for it.
- Generated low-level bindings (`Members`, `UiAny`, `*_raw`, `from_raw`) are untyped escape hatches.