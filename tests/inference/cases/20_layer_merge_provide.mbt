// expect: ok
// Layers: merge two services into AppDeps, provide, run. The result needs nothing (NoEnv).

///|
fn case() -> Int32 raise {
  let layer = @Effect.Layer::merge2(
    @Effect.Layer::succeed(({ n: 1, } : Db)),
    @Effect.Layer::succeed(({ lines: [], } : Log)),
    fn(db, log) -> AppDeps { { db, log, } },
  )
  both(1).provide_layer(layer).run_sync()
}
