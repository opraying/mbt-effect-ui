// expect: error 4018 does not implement trait HasLog
// A layer that provides only Db does not satisfy an effect that needs Db and Log.

///|
struct DbOnly {
  db : @Effect.Provided[Db]
}

///|
impl HasDb for DbOnly with fn db_cap(self) {
  self.db
}

///|
fn case() -> Int32 raise {
  let layer = @Effect.Layer::succeed(({ n: 1, } : Db)).prove(fn(db) -> DbOnly {
    { db, }
  })
  both(1).provide_layer(layer).run_sync()
}
