// expect: ok
// Exclude<R, Db>: provide Db, keep Log. The proof builds the inner environment from the rest and the new proof.

///|
fn[R2 : HasLog] case(db : Db) -> @Effect.Effect[Int32, E1, R2] {
  both(1).provide_service_some(db, fn(rest : R2, p) -> AppDeps {
    { db: p, log: rest.log_cap(), }
  })
}
