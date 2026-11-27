// expect: error 4018 NoEnv does not implement trait @opraying/effect/Effect.HasScope
// acquire_release needs a Scope: forgetting `scoped` is a compile error.

///|
fn[R : @Effect.HasScope] resource() -> @Effect.Effect[Int32, E1, R] {
  @Effect.acquire_release(f1(1), fn(_) { @Effect.succeed(()) })
}

///|
fn case() -> Int32 raise {
  resource().run_sync()
}
