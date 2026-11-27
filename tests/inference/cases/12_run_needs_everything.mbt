// expect: error 4018 NoEnv does not implement trait HasDb
// An effect with open requirements cannot be run.

///|
fn[R : HasDb] needs() -> @Effect.Effect[Int32, E1, R] {
  db().map(d => d.n)
}

///|
fn case() -> Int32 raise {
  needs().run_sync()
}
