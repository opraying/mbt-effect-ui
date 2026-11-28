// In-memory stand-in for a remote task API. Every call is an Effect with a typed
// `ApiError`, and every mutation publishes a version to a `PubSub` the UI subscribes to (a
// server push).

///|
/// The task "server". Share one instance between the app and its tests.
pub struct TaskStore {
  priv tasks : Array[Task]
  priv mut next_id : Int32
  priv mut version : Int32
  priv changes : @State.PubSub[Int32]
  priv mut fetches : Int32
}

///|
pub fn TaskStore::new(seed : ArrayView[String]) -> TaskStore {
  let store = {
    tasks: [],
    next_id: 1,
    version: 0,
    changes: unbounded_pubsub(),
    fetches: 0,
  }
  for title in seed {
    store.insert(title) |> ignore
  }
  store
}

///|
/// The demo data every entry point (SSR, hydrating client, tests) starts from, so server and
/// client agree before the first mutation.
pub fn seeded_store() -> TaskStore {
  TaskStore::new(["Buy milk", "Ship release", "Call Ada"])
}

///|
fn TaskStore::insert(self : TaskStore, title : String) -> Task {
  let task = { id: self.next_id, title, status: Todo, }
  self.next_id += 1
  self.tasks.push(task)
  task
}

///|
fn TaskStore::bump(self : TaskStore) -> Unit {
  self.version += 1
  // Unbounded, so publishing never suspends; a `false` only means the hub was shut down.
  self.changes.publish_unsafe(self.version) |> ignore
}

///|
fn unbounded_pubsub() -> @State.PubSub[Int32] {
  let make : @Effect.Effect[
    @State.PubSub[Int32],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @State.PubSub::unbounded()
  match make.run_sync_exit() {
    Success(hub) => hub
    Failure(_) => abort("PubSub.unbounded cannot fail")
  }
}

///|
/// Number of list/detail fetches served (lets tests prove cache hits and invalidation).
pub fn TaskStore::fetches(self : TaskStore) -> Int32 {
  self.fetches
}

///|
/// Mutation counter pushed to subscribers.
pub fn TaskStore::changes(self : TaskStore) -> @State.PubSub[Int32] {
  self.changes
}

///|
pub fn TaskStore::list(
  self : TaskStore,
) -> @Effect.Effect[Array[Task], ApiError, @Effect.NoEnv] {
  @Effect.sync(fn() {
    self.fetches += 1
    self.tasks.copy()
  })
}

///|
fn TaskStore::index_of(self : TaskStore, id : Int32) -> Int32? {
  for i, t in self.tasks {
    if t.id == id {
      return Some(i)
    }
  }
  None
}

///|
pub fn TaskStore::get(
  self : TaskStore,
  id : Int32,
) -> @Effect.Effect[Task, ApiError, @Effect.NoEnv] {
  @Effect.defer_(fn() {
    self.fetches += 1
    match self.index_of(id) {
      Some(i) => @Effect.succeed(self.tasks[i])
      None => @Effect.fail(NotFound(id))
    }
  })
}

///|
pub fn TaskStore::create(
  self : TaskStore,
  title : String,
) -> @Effect.Effect[Task, ApiError, @Effect.NoEnv] {
  @Effect.defer_(fn() {
    let clean = title.trim().to_owned()
    if self.tasks.iter().any(fn(t) { t.title.to_lower() == clean.to_lower() }) {
      @Effect.fail(Duplicate(clean))
    } else {
      let task = self.insert(clean)
      self.bump()
      @Effect.succeed(task)
    }
  })
}

///|
pub fn TaskStore::set_status(
  self : TaskStore,
  id : Int32,
  status : Status,
) -> @Effect.Effect[Task, ApiError, @Effect.NoEnv] {
  @Effect.defer_(fn() {
    match self.index_of(id) {
      Some(i) => {
        let next = { ..self.tasks[i], status, }
        self.tasks[i] = next
        self.bump()
        @Effect.succeed(next)
      }
      None => @Effect.fail(NotFound(id))
    }
  })
}

///|
pub fn TaskStore::delete(
  self : TaskStore,
  id : Int32,
) -> @Effect.Effect[Int32, ApiError, @Effect.NoEnv] {
  @Effect.defer_(fn() {
    match self.index_of(id) {
      Some(i) => {
        self.tasks.remove(i) |> ignore
        self.bump()
        @Effect.succeed(id)
      }
      None => @Effect.fail(NotFound(id))
    }
  })
}
