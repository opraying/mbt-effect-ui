// expect: warning 53 unused_trait_bound
// R is checked in the other direction too: a declared requirement nobody uses is reported.

///|
fn[R : HasDb + HasLog] case(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  @Effect.gen(g => g.bind(f1(x)) + g.bind(db()).n)
}
