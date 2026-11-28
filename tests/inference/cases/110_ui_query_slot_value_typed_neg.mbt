// expect: error 4014 Mismatch
// import: Ui UiTesting
// A Story settles a query through its typed slot: loading a String into an Int32 query is rejected.

///|
fn wrong_load(
  c : @UiTesting.StoryCursor[Int32, Unit],
) -> @UiTesting.StoryCursor[Int32, Unit] {
  let q : @Ui.BoundQuery[Unit, Int32, @Effect.NoError] = @Ui.BoundQuery::make(
    "infer/n",
    fn(_) { @Effect.succeed(1) },
  )
  let slot : @Ui.QuerySlot[Unit, Int32, Int32, @Effect.NoError] = q.slot("n", fn(
    _,
    _,
  ) {
    Some(())
  })
  c.loaded(slot, "not a number")
}
