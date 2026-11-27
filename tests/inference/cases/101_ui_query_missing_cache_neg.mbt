// expect: error 4018 does not implement trait
// import: Ui

///|
fn missing_query_cache() -> @Effect.Effect[String, Error, @Effect.NoEnv] {
  let q : @Ui.QueryKey[String, String, @Effect.NoError, @Effect.NoEnv] = @Ui.QueryKey::make(
    "infer/missing",
  )
  q.get("world")
}
