///|
let template : String =
  #|<!doctype html>
  #|<html><head><meta charset="utf-8"><title>Tasks</title>
  #|<style>
  #|  .tasks-app { font: 15px system-ui, sans-serif; max-width: 36rem; margin: 2rem auto; }
  #|  .task.done a { text-decoration: line-through; color: #888; }
  #|  [role=tab][aria-selected=true] { font-weight: 600; }
  #|  /* Kit is headless: the app positions the popup. */
  #|  .confirm-popup { position: fixed; inset: 30% 25% auto; padding: 1rem 1.25rem;
  #|    background: #fff; border-radius: 8px; box-shadow: 0 10px 40px #0004; }
  #|</style></head>
  #|<body><div id="app"><!--app-html--></div><script defer src="./tasks.iife.js"></script></body></html>

///|
async fn main {
  let app = @app.TasksApp::new(@app.seeded_store())
  let ssr = @Async.wait(
    (
      @UiHtml.render_to_html(app.component(), app.route_of("/")) :
      @Effect.Effect[
        @UiHtml.SsrResult[@app.Model],
        @Effect.NoError,
        @Effect.NoEnv,
      ]),
  )
  println(ssr.format_document(template))
}
