///|
enum HydrateMsg {
  Bump
}

///|
struct SsrEnv {
  scope : @Effect.Provided[@Effect.Scope]
  host : @Effect.Provided[@UiTesting.TestHost]
}

///|
impl @Effect.HasScope for SsrEnv with fn scope_cap(self) {
  self.scope
}

///|
impl @UiTesting.HasTestHost for SsrEnv with fn test_host_cap(self) {
  self.host
}

///|
async test "HappyDomWindow renders SSR HTML and hydrates live container, plus Ssr.ssr verification" {
  let comp : @Ui.UiComp[Unit, Int32, HydrateMsg, @Effect.NoEnv] = @UiHtml.html_component(
    "HydratedCounter",
    init=fn(ctx) { ctx.set(5) },
    update=fn(ctx, msg) {
      match msg {
        Bump => ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      @UiHtml.html_div(h)
      .id("ssr-root")
      .children([
        @UiHtml.html_button(h)
        .on("click", Bump)
        .text_child("Val:" + count.to_string()),
      ])
    },
  )
  let ssr_eff : @Effect.Effect[
    @UiHtml.SsrResult[Int32],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @UiHtml.render_to_html(comp, ())
  let ssr_res = @Async.wait(ssr_eff)
  let dom_prog : @Effect.Effect[(String, Bool), Error, @Effect.ScopeOnly] = @Effect.gen(g => {
      let win = @UiHtmlTesting.open_happy_dom().bind(g)
      let _el = win.mount_root("app", initial_html=ssr_res.html())
      let doc = win.document()
      let found = doc.get_element_by_id("app")
      match found {
        Some(container) =>
          (container.inner_html(), container.text_content().contains("Val:5"))
        None => ("", false)
      }
    },
  )
  let (inner, has_text) = @Async.wait(dom_prog.scoped())
  assert_true(inner.contains("Val:5"))
  assert_true(has_text)

  let ssr_verify_prog : @Effect.Effect[Array[String], Error, SsrEnv] = @Effect.gen(g => {
      let ssr_out = @UiHtmlTesting.ssr_verify_typed(comp, ())
        .map_error(fn(e) { (e : Error) })
        .bind(g)
      ssr_out.adopted()
    },
  )
  let with_scope : @Effect.Effect[
    Array[String],
    Error,
    @Effect.Provided[@UiTesting.TestHost],
  ] = ssr_verify_prog.scoped_some(fn(host, scope) { { scope, host, } })
  let th_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @UiTesting.test_host_layer()
  let clock_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @Testing.test_clock_layer()
  let combined_layer : @Effect.Layer[
    @UiTesting.TestHostProvided,
    Error,
    @Effect.NoEnv,
  ] = th_layer.provide_merge(clock_layer, fn(r, _clock) { r })
  let adopted = @Async.wait(
    with_scope.provide_layer_some(combined_layer, fn(_, p) {
      @UiTesting.HasTestHost::test_host_cap(p)
    }),
  )
  assert_true(adopted.length() > 0)

  let mq_layer : @Effect.Layer[
    @Effect.Provided[@UiHtmlTesting.TestMediaQueries],
    Error,
    @Effect.NoEnv,
  ] = @UiHtmlTesting.test_media_queries_layer()
  let set_mq : @Effect.Effect[
    Unit,
    Error,
    @Effect.Provided[@UiHtmlTesting.TestMediaQueries],
  ] = @UiHtmlTesting.test_media_queries().map(fn(mq) {
    mq.set("(min-width: 800px)", true)
  })
  @Async.wait(set_mq.provide_layer(mq_layer))
}
