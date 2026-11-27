// expect: error 4018 Type Unit does not implement trait HasLog
// LIMIT: a raising call needs its error type when it is checked; with no expected type the block gets E = Error, R = Unit.

///|
fn[R : HasLog] case(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  let c = @Effect.gen(g => {
    g.bind(log("hi"))
    g.bind(f1(x)) * 2
  })
  c.map(n => n + 1)
}
