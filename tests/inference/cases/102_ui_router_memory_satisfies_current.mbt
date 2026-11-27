// expect: ok
// import: Ui

///|
fn read_current_route_tag() -> @Effect.Effect[String, Error, @Effect.NoEnv] {
  let routes = @Ui.UiRoutes::union([("Home", @Ui.UiRoute::make("/"))])
  @Ui.router_current(routes)
  .map(fn(m) { m.tag() })
  .provide_layer(@Ui.router_memory_layer(routes))
}
