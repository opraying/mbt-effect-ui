// expect: error 4074 Missing type annotation for the return value
// LIMIT: a top-level function must declare its return type; Effect[A, E, R] is always written once per function.

///|
fn[R : HasDb] case() {
  db().map(fn(d : Db) { d.n })
}
