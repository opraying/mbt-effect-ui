// expect: error 4018 does not implement trait
// import: Ui

///|
fn missing_query_cache() -> @Effect.Effect[String, Error, @Effect.NoEnv] {
  let q : @Ui.BoundQuery[String, String, @Effect.NoError] = @Ui.BoundQuery::make(
    "infer/missing",
    fn(name) { @Effect.succeed(name) },
  )
  q.get("world").widen()
}
