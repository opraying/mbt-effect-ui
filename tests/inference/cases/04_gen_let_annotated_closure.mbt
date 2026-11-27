// expect: ok
// Same block starting with an E-polymorphic effect: annotate the error type of the closure.

///|
fn[R : HasLog] case(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  let c = @Effect.gen(async fn(g) raise E1 {
    g.bind(log("hi"))
    g.bind(f1(x)) * 2
  })
  c.map(n => n + 1)
}
