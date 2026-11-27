// expect: ok
// A foreign error type handled on the spot keeps the block precise; the catch must be exhaustive.

///|
fn[R] case() -> @Effect.Effect[String, E1, R] {
  @Effect.gen(g => {
    let a = g.bind(f1(1))
    let b = g.bind_other(f2(1)) catch { A2 => "fallback" }
    b + a.to_string()
  })
}
