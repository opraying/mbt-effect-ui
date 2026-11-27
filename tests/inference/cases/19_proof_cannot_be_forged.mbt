// expect: error 4014 Mismatch
// A Provided[Db] is not a Provided[Log]: providing Db does not discharge Log.

///|
fn[R2] case(db : Db) -> @Effect.Effect[Int32, E1, R2] {
  both(1).provide_service_some(db, fn(_rest : R2, p) -> AppDeps {
    { db: p, log: p, }
  })
}
