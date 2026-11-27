// expect: error 4014 Expr Type Mismatch
// There is no implicit E1 | E2: binding an E2 effect in an E1 block is rejected.

///|
fn[R] case() -> @Effect.Effect[String, E1, R] {
  @Effect.gen(g => {
    let a = g.bind(f1(1))
    let b = g.bind(f2(1))
    b + a.to_string()
  })
}
