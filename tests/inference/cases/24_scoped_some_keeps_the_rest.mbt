// expect: ok
// scoped_some discharges the Scope and keeps Log; scoped closes an effect that needs only a Scope.

///|
struct LogScope {
  log : @Effect.Provided[Log]
  scope : @Effect.Provided[@Effect.Scope]
}

///|
impl HasLog for LogScope with fn log_cap(self) {
  self.log
}

///|
impl @Effect.HasScope for LogScope with fn scope_cap(self) {
  self.scope
}

///|
fn[R : @Effect.HasScope + HasLog] resource() -> @Effect.Effect[Int32, E1, R] {
  @Effect.acquire_release(f1(1), fn(_) { log("released") })
}

///|
fn[R2 : HasLog] case() -> @Effect.Effect[Int32, E1, R2] {
  resource().scoped_some(fn(rest : R2, scope) -> LogScope {
    { log: rest.log_cap(), scope, }
  })
}

///|
fn only_scope() -> Int32 raise {
  @Effect.acquire_release(f1(1), fn(_) { @Effect.succeed(()) })
  .scoped()
  .run_sync()
}
