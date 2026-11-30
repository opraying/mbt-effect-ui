# Translator contract (`opraying/effect-ui`)

`scripts/gen-ui.mjs` emits MoonBit bindings for `@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, and `@effect/ui-opentui` from `scripts/tsrs-ir.mjs` semantic IR, reusing `scripts/effect-manifest.mjs` (`opraying/effect@0.4.4`) and the JS ABI rules in `scripts/abi.mjs`.

No generator writes `.ts` or `.js` files into the repository.

## Source of truth

| Concern | Input |
| --- | --- |
| Public modules | `package.json` `exports` subpaths expanded via `tsrs-ir.mjs` (`dist/*.d.ts` wildcards; `#dev`/`#hot` internal subpaths skipped) |
| Exclusions | Vite plugins (`HtmlServerVite`, `MarkdownVite`, `DevToolsVite`), ambient virtual `.d.ts` (`MarkdownContent`, `HtmlServerViteDocument`), barrel `index.d.ts` (`scripts/ui-manifest.mjs`) |
| IR | `scripts/tsrs-ir.mjs`, cache `_build/tsrs-ir.json` |
| Package map | `scripts/ui-manifest.mjs` (`Ui`, `UiTesting`, `UiHtml`, `UiHtmlTesting`, `UiKit`, `UiOpenTui`, `UiOpenTuiTesting`, `UiDevTools`) |
| Effect types & schemas | `scripts/effect-manifest.mjs`, `opraying/effect@0.4.4`, and `@Ui.schema_from_json()` (`@Schema.Schema` + `ToJson`/`@json.FromJson`) |
| ABI, integer params & idioms | `scripts/abi.mjs`, `UI_INT32_PARAM_TABLE`, `internal/ffi/ffi.mbt`, `scripts/check-extern-abi.mjs`, `scripts/check-mbt-idioms.mjs` |

## Can / Cannot / Excluded

| Bucket | Status | Details |
| --- | --- | --- |
| Callable exports, Effect services, layers, references | Can | Static `#module("<export-subpath>")` for functions; constant values/layers use lazy `import()` (`check-service-keys.mjs` verifies all 32 tag `.key` strings at runtime). |
| Disambiguated generic/service names | Handled in generator | `BASE_KNOWN_MBT_TYPES` & `UI_KNOWN_MBT_SERVICES` strip cross-package `@Process.Command` / `@Path.Path` / `@State.{Ref,Subscription}` collisions; generic UI containers map explicitly to `ElemRef[N]`, `@Ui.SubItem[Msg, R]`, and `IssuedCmd[Msg, R]`. |
| Upstream `Data.TaggedError`s | Generated `suberror` | JSDoc-tolerant `DTS_TAGGED_CLASSES` emits typed `suberror` definitions (`FileReadError`, `SsrError`, `RootCrashed`, `SettleError`, `ProblemsError`) with `::from_raw`. |
| `Effect` / `Layer` / `Schema` / `Stream` / `Atom` / `State` | Can | Mapped to `opraying/effect`, never re-emitted. |
| DOM (`Document`, `Element`, `HTMLElement`, `Blob`, `File`) | Can | Mapped to `#external` handles in `UiHtml/dom_handles.mbt`; zero `opraying/js` dependency. |
| Builder / Elm-Architecture factories (`Component.define`, `Html.component`, `OpenTui.component`, `Query.Service`, `Route.make`) | Hand-written overlays | Exposed with phantom `Props`/`Model`/`Msg`/`R` types in package overlay files (`/// - **Extension**:`). Non-`curated.mbt` overlays use `- **Extension**:` so generated low-level APIs are preserved. |
| Vite plugins & ambient virtual modules | Excluded | Build-time Vite middleware / virtual asset declarations (`SKIP_UI_SPECS`). |

## Write-if-changed

`gen-ui.mjs` formats with `moonfmt` and skips writes when formatted content is unchanged.

## Upstream `@effect/ui` runtime constraints (v0.3.0 notes)

- **`undefined` sentinel vs MoonBit `Unit`**: Upstream View handlers and child `onEmit` treat `undefined` as "ignore event", and `queries` treats `args === undefined` as "query disabled". Overlays box MoonBit `()` into `ffi_unit_sentinel()` on emission/query-args and unbox via `ffi_unbox_msg()` in component `update` / `QueryKey::to_layer` / `child_on`.
- **Element `.disabled` & `Object.hasOwn`**: Upstream `@effect/ui` uses ES2022 `Object.hasOwn` across hot view/validation paths, and `@effect/ui-kit` parts (`Switch`, etc.) require `Html.Element` builders (`.disabled(...)`), provided automatically by `ffi_html_tag` in `UiHtml/html.mbt`.
- **Top-layer `<dialog popover="manual">` & generated IDs**: `Dialog`/`Popover` reset `<dialog>` geometry to a `0x0` manual-popover top-layer wrapper and assign owned `portalId`/`popupId` values for `aria-labelledby`; chain custom `data-testid` or style `.popup` explicitly after applying parts.
