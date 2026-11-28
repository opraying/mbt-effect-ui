// URL <-> Route ADT. `TypedRoutes` keeps parsing and printing in one place, so links,
// SSR entry URLs, and tests can never disagree about the URL shape.

///|
/// Every page of the app.
#derive(Eq, Debug, ToJson, @json.FromJson)
pub(all) enum Route {
  List(Filter)
  Detail(Int32)
}

///|
pub fn task_routes() -> @Ui.TypedRoutes[Route] {
  @Ui.TypedRoutes::make(
    [
      ("All", @Ui.UiRoute::make("/")),
      ("Active", @Ui.UiRoute::make("/active")),
      ("Completed", @Ui.UiRoute::make("/done")),
      ("Detail", @Ui.UiRoute::make("/tasks/:id", param_names=["id"])),
    ],
    decode=fn(m) {
      match m.tag() {
        "All" => Some(List(All))
        "Active" => Some(List(Active))
        "Completed" => Some(List(Completed))
        "Detail" =>
          match m.param("id") {
            Some(raw) => parse_id(raw).map(fn(id) { Detail(id) })
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        List(All) => @Ui.MatchedRoute::make("All")
        List(Active) => @Ui.MatchedRoute::make("Active")
        List(Completed) => @Ui.MatchedRoute::make("Completed")
        Detail(id) =>
          @Ui.MatchedRoute::make("Detail", params=[("id", id.to_string())])
      }
    },
  )
}

///|
/// Positive decimal ids only; anything else is "no such page", not a crash.
fn parse_id(raw : String) -> Int32? {
  if raw.is_empty() || raw.length() > 9 {
    return None
  }
  let mut n = 0
  for c in raw {
    if c < '0' || c > '9' {
      return None
    }
    n = n * 10 + (c.to_int() - '0'.to_int())
  }
  if n > 0 {
    Some(n)
  } else {
    None
  }
}
