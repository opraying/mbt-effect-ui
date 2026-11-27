// expect: error 4056 has been defined
// LIMIT: no overlapping impls, so no generic type-level list of services: a pass-through impl collides with the head impl. Environments are declared structs of proofs instead.

///|
struct With[S, R] {
  head : @Effect.Provided[S]
  rest : R
}

///|
impl[R] HasLog for With[Log, R] with fn log_cap(self) {
  self.head
}

///|
impl[S, R : HasLog] HasLog for With[S, R] with fn log_cap(self) {
  self.rest.log_cap()
}
