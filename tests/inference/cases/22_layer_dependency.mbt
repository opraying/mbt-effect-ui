// expect: ok
// Layer.provide: a Log layer that needs Db, fed by a Db layer; then partial provision of the result.

///|
struct DbOnly {
  db : @Effect.Provided[Db]
}

///|
impl HasDb for DbOnly with fn db_cap(self) {
  self.db
}

///|
fn[R : HasDb, E] log_layer() -> @Effect.Layer[@Effect.Provided[Log], E, R] {
  @Effect.Layer::effect(db().map(d => { lines: [d.n.to_string()], }))
}

///|
fn[R2 : HasDb] case() -> @Effect.Effect[Int32, E1, R2] {
  let db_layer = @Effect.Layer::succeed(({ n: 1, } : Db)).prove(fn(
    db,
  ) -> DbOnly {
    { db, }
  })
  both(1).provide_layer_some(log_layer().provide(db_layer), fn(
    rest : R2,
    log,
  ) -> AppDeps {
    { db: rest.db_cap(), log, }
  })
}
