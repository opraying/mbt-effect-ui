// expect: ok
// A, E and R flow through `let` and combinator chains with no annotation in the body.

///|
fn[R : HasDb] case(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  let a = f1(x)
  let b = a.flat_map(n => db().map(d => d.n + n))
  b.map(n => n + 1)
}
