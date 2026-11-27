// expect: error 4014 Mismatch
// A finalizer has error type NoError: an effect that can fail with E1 is rejected, infallible ones fit.

///|
fn[R] case() -> @Effect.Effect[Int32, E1, R] {
  f1(1).ensuring(f1(2).map(_ => ()))
}
