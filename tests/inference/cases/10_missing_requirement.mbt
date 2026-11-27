// expect: error 4018 Type R does not implement trait HasLog: HasLog is missing from its declaration
// R is checked: a requirement missing from the signature is a compile error naming the trait.

///|
fn[R : HasDb] case(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  @Effect.gen(g => {
    g.bind(log("hi"))
    g.bind(f1(x)) + g.bind(db()).n
  })
}
