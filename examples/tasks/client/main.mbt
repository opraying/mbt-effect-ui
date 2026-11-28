///|
/// Lets the E2E driver read how many API fetches the client made (0 right after hydration).
extern "js" fn ffi_publish_probe(fetches : () -> Int32) -> Unit =
  #| (fetches) => {
  #|   globalThis.__tasksFetches = fetches; globalThis.__tasksBooted = true;
  #|   // Surface runtime defects (Effect logs them via console) so the E2E can assert there are none.
  #|   globalThis.__tasksErrors = [];
  #|   for (const k of ["error", "log"]) {
  #|     const o = console[k];
  #|     console[k] = (...a) => {
  #|       const s = a.map(String).join(" ");
  #|       if (k === "error" || s.includes(" ERROR ")) globalThis.__tasksErrors.push(s.slice(0, 600));
  #|       o(...a);
  #|     };
  #|   }
  #|   addEventListener("error", (e) => globalThis.__tasksErrors.push("onerror: " + e.message));
  #| }

///|
extern "js" fn ffi_pathname() -> String =
  #| () => globalThis.location ? globalThis.location.pathname : "/"

///|
fn main {
  guard @UiHtml.DomDocument::global() is Some(doc) else { return }
  guard doc.get_element_by_id("state") is Some(state_el) else { return }
  let store = @app.seeded_store()
  let app = @app.TasksApp::new(store)
  let layer = @UiHtml.hydrate_by_id(
    doc,
    "app",
    app.component(),
    app.route_of(ffi_pathname()),
    state_el.text_content(),
  )
  let launch : @Effect.Effect[Unit, Error, @Effect.NoEnv] = layer.launch()
  ignore(launch.run_fork())
  ffi_publish_probe(fn() { store.fetches() })
}
