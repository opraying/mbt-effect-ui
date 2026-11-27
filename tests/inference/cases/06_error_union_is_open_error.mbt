// expect: ok
// E1 | E2: declare the open `Error`; bind_other widens each effect automatically.

///|
fn[R] case() -> @Effect.Effect[String, Error, R] {
  @Effect.gen(g => {
    let a = g.bind_other(f1(1))
    let b = g.bind_other(f2(1))
    b + a.to_string()
  })
}
