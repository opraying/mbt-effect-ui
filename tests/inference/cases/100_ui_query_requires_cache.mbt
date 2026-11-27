// expect: ok
// import: Ui

///|
fn query_greeting() -> @Effect.Effect[String, Error, @Effect.NoEnv] {
  let q : @Ui.QueryKey[String, String, @Effect.NoError, @Effect.NoEnv] = @Ui.QueryKey::make(
    "infer/greet",
  )
  let q_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.Provided[@Ui.Cache]] = q
    .to_layer(fn(name) { @Effect.succeed("hi:" + name) })
    .relax()
  let prog : @Effect.Effect[String, Error, @Effect.Provided[@Ui.Cache]] = q.get(
    "world",
  )
  prog
  .provide_layer_some(q_layer, fn(cache, _) { cache })
  .provide_layer(@Ui.query_cache_layer())
}
