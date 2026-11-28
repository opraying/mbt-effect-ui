// Domain model: plain MoonBit data with JSON codecs, so the same values travel through
// SSR dehydration (`schema_from_json`) and the in-memory API.

///|
/// Workflow state of a task.
#derive(Eq, Debug, ToJson, @json.FromJson)
pub(all) enum Status {
  Todo
  Done
}

///|
/// One task as the API returns it.
#derive(Eq, Debug, ToJson, @json.FromJson)
pub(all) struct Task {
  id : Int32
  title : String
  status : Status
}

///|
/// Which tasks the list shows.
#derive(Eq, Debug, ToJson, @json.FromJson)
pub(all) enum Filter {
  All
  Active
  Completed
}

///|
/// Failures the API reports. Rendered to the user, never thrown.
#derive(Eq, Debug)
pub(all) enum ApiError {
  NotFound(Int32)
  Duplicate(String)
}

///|
pub fn ApiError::message(self : ApiError) -> String {
  match self {
    NotFound(id) => "Task #\{id} no longer exists"
    Duplicate(title) => "A task named \"\{title}\" already exists"
  }
}

///|
pub fn Filter::matches(self : Filter, task : Task) -> Bool {
  match (self, task.status) {
    (All, _) => true
    (Active, Todo) => true
    (Completed, Done) => true
    _ => false
  }
}

///|
pub fn Filter::key(self : Filter) -> String {
  match self {
    All => "all"
    Active => "active"
    Completed => "done"
  }
}

///|
pub fn Filter::from_key(key : String) -> Filter {
  match key {
    "active" => Active
    "done" => Completed
    _ => All
  }
}
