///|
enum CounterMsg {
  Inc
}

///|
struct CounterHostEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
}

///|
impl @Effect.HasScope for CounterHostEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for CounterHostEnv with fn test_host_cap(self) {
  self.host
}

///|
async fn main {
  let comp : @Ui.UiComp[Int32, Int32, CounterMsg, @Effect.NoEnv] = @UiHtml.html_component(
    "CounterSsr",
    init=fn(ctx) { ctx.set(ctx.props()) },
    update=fn(ctx, msg) {
      match msg {
        Inc => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiHtml.html_div(h)
      .id("counter")
      .children([
        @UiHtml.html_span(h).text_child("count=\{count} "),
        @UiHtml.html_button(h).on_click(Inc).text_child("+"),
      ])
    },
  )
  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[Int32],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, 10)
  let ssr = @Async.wait(ssr_eff)
  println("ssr-has-10=\{(ssr.html().contains("count=10"))}")
  let prog : @Effect.Effect[(Int32, String), Error, CounterHostEnv] = @Effect.gen(g => {
      let root = @UiTesting.mount_test_root(comp, 10).bind(g)
      @UiTesting.test_host_settle().bind(g)
      root.click_text("+")
      root.click_text("+")
      @UiTesting.test_host_settle().bind(g)
      (root.model(), root.text())
    },
  )
  let with_scope : @Effect.Effect[
    (Int32, String),
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = prog.scoped_some(fn(host, scope) { { scope, host, } })
  let final_eff = with_scope.provide_layer_some(@UiTesting.test_host_layer(), fn(
    _,
    p,
  ) {
    @UiTesting.HasTestHost::test_host_cap(p)
  })
  let (model, text) = @Async.wait(final_eff)
  println("after-clicks: model=\{model} text=\{text}")
}
