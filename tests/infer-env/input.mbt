///|
/// Needs Db and Log, declares nothing.
fn[R] level1(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  @Effect.gen(g => {
    log("hi").bind(g)
    f1(x).bind(g) + db().bind(g).n
  })
}

///|
/// Declares one of the two.
fn[R : HasLog] level2(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  level1(x).map(n => n + 1)
}

///|
/// A multi-line parameter list, two calls deep.
pub fn[A, R] level3(a : A, x : Int32) -> @Effect.Effect[A, E1, R] {
  level2(x).flat_map(n => level1(n)).map(_ => a)
}

///|
struct Runner {
  base : Int32
}

///|
/// A method.
fn[R] Runner::run(self : Runner) -> @Effect.Effect[Int32, E1, R] {
  level1(self.base)
}

///|
/// A capability of another package.
fn[R] resource() -> @Effect.Effect[Int32, E1, R] {
  @Effect.acquire_release(f1(1), fn(_) { @Effect.succeed(()) })
}

///|
/// Declares what it does not use (--prune).
fn[R : HasDb + HasLog] pure_(x : Int32) -> @Effect.Effect[Int32, E1, R] {
  f1(x)
}

///|
/// An environment struct that lacks a capability (--structs).
struct Small {
  db : @Effect.Provided[Db]
}

///|
impl HasDb for Small with fn db_cap(self) {
  self.db
}

///|
fn concrete() -> @Effect.Effect[Int32, E1, Small] {
  both(1)
}

///|
fn scoped_concrete() -> @Effect.Effect[Int32, E1, Small] {
  resource()
}
