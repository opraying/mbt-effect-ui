// expect: error 4015 has no method log_cap
// The proof cannot invent the Log capability: the remaining environment must have it.

///|
fn[R2] case(db : Db) -> @Effect.Effect[Int32, E1, R2] {
  both(1).provide_service_some(db, fn(rest : R2, p) -> AppDeps {
    { db: p, log: rest.log_cap(), }
  })
}
