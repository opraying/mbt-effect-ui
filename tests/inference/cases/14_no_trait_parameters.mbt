// expect: error 3002 Parse error
// LIMIT: traits take no type parameters, so there is no generic `Has[S]`: one capability trait per service.

///|
trait Has[S] {
  get(Self) -> S
}
