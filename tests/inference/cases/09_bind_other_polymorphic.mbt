// expect: error 4118 The error type is mismatched
// LIMIT: bind_other on an E-polymorphic effect cannot resolve E (use bind, which ties it to the block).

///|
fn[R : HasDb] case() -> @Effect.Effect[Int32, E1, R] {
  @Effect.gen(g => {
    let d = g.bind_other(db())
    d.n + g.bind_other(f1(1))
  })
}
