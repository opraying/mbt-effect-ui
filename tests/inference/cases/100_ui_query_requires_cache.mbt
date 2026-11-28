// expect: ok
// import: Ui

///|
fn query_greeting() -> @Effect.Effect[String, Error, @Effect.NoEnv] {
  let q : @Ui.QueryKey[String, String, @Effect.NoError] = @Ui.QueryKey::make(
    "infer/greet",
  )
  let prog : @Effect.Effect[String, Error, @Effect.Provided[@Ui.Cache]] = q
    .bind(fn(name) { @Effect.succeed("hi:" + name) })
    .get("world")
    .widen()
  prog.provide_layer(@Ui.query_cache_layer())
}
