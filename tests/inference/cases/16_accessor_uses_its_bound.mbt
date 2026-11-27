// expect: ok
// Passing the trait method to `service` uses the bound: no unused_trait_bound on a leaf accessor, and no value of R exists at run time. The id of the service comes from its ServiceTag impl.

///|
struct Clock {
  now : Int32
}

///|
impl @Effect.ServiceTag for Clock with fn service_id() {
  "inference/Clock"
}

///|
trait HasClock {
  fn clock_cap(Self) -> @Effect.Provided[Clock]
}

///|
fn[R : HasClock, E] now() -> @Effect.Effect[Int32, E, R] {
  @Effect.service(HasClock::clock_cap).map(c => c.now)
}
