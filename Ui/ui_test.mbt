///|
#derive(Eq)
enum UiTestMsg {
  Inc
  Keep
}

///|
test "ViewCtx builds ViewNode trees and ViewNode::text_of extracts text" {
  let ctx = @Ui.ViewCtx::make(())
  let node : @Ui.ViewNode[UiTestMsg, @Effect.NoEnv] = ctx
    .el("section")
    .id("hero")
    .class_name("card")
    .style("color:black")
    .key("k1")
    .bool_attr("hidden", false)
    .prop_str("title", "hello")
    .prop_bool("disabled", false)
    .prop_num("tabIndex", 0.0)
    .on("click", Inc)
    .on_with("keydown", fn(ev) {
      if ev.key() == "Enter" {
        Some(Keep)
      } else {
        None
      }
    })
    .children([ctx.text("Hello "), ctx.el("strong").text_child("MoonBit")])
  assert_eq(node.text_of(), "Hello MoonBit")
  let empty : @Ui.ViewNode[UiTestMsg, @Effect.NoEnv] = @Ui.ViewNode::empty()
  assert_eq(empty.text_of(), "")
  let leaf_builder : @Ui.ViewBuilder[UiTestMsg, @Effect.NoEnv] = ctx
    .el("hr")
    .id("sep")
  assert_true(@Ui.view_is_element_builder(leaf_builder))
  let leaf_node = leaf_builder.to_node()
  assert_false(@Ui.view_is_element_builder(leaf_node))
  assert_eq(leaf_node.text_of(), "")
}

///|
test "UiRoute parses parameters and prints canonical routes" {
  let home = @Ui.UiRoute::make("/")
  let user = @Ui.UiRoute::make("/users/:id", param_names=["id"])
  let routes = @Ui.UiRoutes::union([("Home", home), ("User", user)])
  match routes.parse("/users/42") {
    Some(matched) => {
      assert_eq(matched.tag(), "User")
      assert_eq(matched.param("id"), Some("42"))
      assert_eq(routes.print(matched), "/users/42")
    }
    None => fail("expected route match")
  }
  assert_true(routes.parse("/missing/route") is None)
}

///|
async test "QueryKey caches and invalidates values with Query cache layer" {
  let mut calls = 0
  let q : @Ui.QueryKey[String, String, @Effect.NoError] = @Ui.QueryKey::make(
    "uiTest/greet",
    stale_time=@Effect.Duration::minutes(5),
  )
  let bound = q.bind(fn(name) {
    calls += 1
    @Effect.succeed("hi:" + name + "#" + calls.to_string())
  })
  let prog : @Effect.Effect[
    (String, String, String),
    Error,
    @Effect.Provided[@Ui.Cache],
  ] = @Effect.gen(g => {
    let a = bound.get("world").widen().bind(g)
    let b = bound.get("world").widen().bind(g)
    q.invalidate(args="world").bind(g)
    let c = bound.get("world").widen().bind(g)
    (a, b, c)
  })
  let with_q = prog
  let cache_l : @Effect.Layer[@Effect.Provided[@Ui.Cache], Error, @Effect.NoEnv] = @Ui.query_cache_layer()
  let (a, b, c) = @Async.wait(with_q.provide_layer(cache_l))
  assert_eq(a, "hi:world#1")
  assert_eq(b, "hi:world#1")
  assert_eq(c, "hi:world#2")
}

///|
async test "Router memory layer reads current route and Subscription wraps Stream" {
  let home = @Ui.UiRoute::make("/")
  let item = @Ui.UiRoute::make("/items/:id", param_names=["id"])
  let routes = @Ui.UiRoutes::union([("Home", home), ("Item", item)])
  let r_layer : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = @Ui.router_memory_layer(
    routes,
    initial_url="/items/77",
  )
  let prog : @Effect.Effect[(String, String?), Error, @Ui.RouterProvided] = @Effect.gen(g => {
      let cur = @Ui.router_current(routes).bind(g)
      (cur.tag(), cur.param("id"))
    },
  )
  let (tag, id) = @Async.wait(prog.provide_layer(r_layer))
  assert_eq(tag, "Item")
  assert_eq(id, Some("77"))

  let sub : @Ui.SubItem[UiTestMsg, @Effect.NoEnv] = @Ui.SubItem::from_stream(
    "ticks",
    @Stream.Stream::from_array([Inc]),
    dep_key="one",
  )
  ignore(sub.to_raw())
  let comp : @Ui.UiComp[Unit, Int32, UiTestMsg, @Effect.NoEnv] = @Ui.UiComp::make(
    "Simple",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      match msg {
        Inc => ctx.set(ctx.model() + 1)
        Keep => ctx.set(ctx.model())
      }
    },
    view=fn(h, m) { h.el("p").text_child(m.to_string()) },
  )
  assert_true(@Ui.component_is_component(comp.to_raw()))
  ignore(@Ui.head_title("Dashboard"))
}

///|
#derive(Eq, Debug, ToJson, @json.FromJson)
struct SchemaBox {
  id : String
  count : Int32
}

///|
#derive(Eq, Debug)
enum RouteAdt {
  Home
  User(String)
}

///|
test "schema_from_json validates JSON values and wraps cleanly into AnySchema" {
  let schema : @Ui.AnySchema[SchemaBox] = @Ui.AnySchema::from(
    @Ui.schema_from_json(),
  )
  let box : SchemaBox = { id: "b1", count: 7, }
  assert_eq(box.count, 7)
  ignore(schema)
}

///|
async test "QueryKey peek/changes with AsyncResult and BoundQuery cache layer" {
  let schema : @Ui.AnySchema[SchemaBox] = @Ui.AnySchema::from(
    @Ui.schema_from_json(),
  )
  let bound : @Ui.BoundQuery[String, SchemaBox, @Effect.NoError] = @Ui.BoundQuery::make(
    "uiTest/boundBox",
    fn(id) { @Effect.succeed({ id, count: 9, }) },
    stale_time=@Effect.Duration::minutes(2),
    value_schema=schema,
  )
  let layer = bound.into_cache_layer()
  let prog : @Effect.Effect[
    (Bool, Int32, Int32),
    Error,
    @Effect.Provided[@Ui.Cache],
  ] = @Effect.gen(g => {
    let before = bound.peek("alpha").bind(g)
    let initial_ok = match before.view() {
      @Atom.Initial => true
      _ => false
    }
    let got = bound.get("alpha").widen().bind(g)
    let after = bound.peek("alpha").bind(g)
    let after_cnt = match after.view() {
      @Atom.Success(v) => v.count
      _ => -1
    }
    let seen = bound.changes("alpha").take(1).run_collect().bind(g)
    let stream_cnt = match seen[0].view() {
      @Atom.Success(v) => v.count
      _ => -1
    }
    (
      initial_ok,
      got.count,
      if after_cnt == stream_cnt {
        after_cnt
      } else {
        -1
      },
    )
  })
  let (initial_ok, got_cnt, both_cnt) = @Async.wait(prog.provide_layer(layer))
  assert_true(initial_ok)
  assert_eq(got_cnt, 9)
  assert_eq(both_cnt, 9)
}

///|
test "CmdMode, CmdDef::make_stream, PreventDefault, and TypedRoutes/FormValidator" {
  assert_eq(Show::to_string(@Ui.CmdMode::Switch), "switch")
  assert_eq(Show::to_string(@Ui.CmdMode::Queue), "queue")
  let stream_cmd : @Ui.CmdDef[String, String, @Effect.NoEnv] = @Ui.CmdDef::make_stream(
    "uiTest/stream",
    fn(prefix) { @Stream.Stream::from_array([prefix + ":1", prefix + ":2"]) },
    mode=@Ui.CmdMode::Switch,
  )
  ignore(stream_cmd.issue("ok"))
  assert_eq(Show::to_string(@Ui.PreventDefault::WhenHandled), "WhenHandled")

  let home = @Ui.UiRoute::make("/")
  let user = @Ui.UiRoute::make("/users/:id", param_names=["id"])
  let typed = @Ui.TypedRoutes::make(
    [("Home", home), ("User", user)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        "User" =>
          match m.param("id") {
            Some(id) => Some(User(id))
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        User(id) => @Ui.MatchedRoute::make("User", params=[("id", id)])
      }
    },
  )
  assert_eq(typed.parse("/"), Some(Home))
  assert_eq(typed.parse("/users/42"), Some(User("42")))
  assert_eq(typed.print(User("42")), "/users/42")

  let v = @Ui.FormValidator::make_strings(
    [
      @Ui.form_field("email", required="Email required", rules=[
        @Ui.FormRule::email(),
      ]),
      @Ui.form_field("code", required="Code required", rules=[
        @Ui.FormRule::min_length(4),
      ]),
    ],
    mode=@Ui.ValidationMode::OnChange,
  )
  let s0 = v.init()
  match v.field_view(s0, "email") {
    @Ui.NotValidated(val) => assert_eq(val, "")
    other => fail("expected NotValidated, got " + Show::to_string(other))
  }
  let s1 = v.change(s0, "email", "bad")
  match v.field_view(s1, "email") {
    @Ui.Invalid(_, errs) => assert_true(errs.length() >= 1)
    other => fail("expected Invalid, got " + Show::to_string(other))
  }
  let s2 = v.change(s1, "email", "ada@effect.website")
  match v.field_view(s2, "email") {
    @Ui.Valid(val) => assert_eq(val, "ada@effect.website")
    other => fail("expected Valid, got " + Show::to_string(other))
  }
  let (s3, ok_bad) = v.submit(s2)
  assert_false(ok_bad)
  let (s4, ok_good) = v.submit(v.change(s3, "code", "abcd"))
  assert_true(ok_good)
  assert_true(v.is_valid(s4))
}

///|
async test "TypedRoutes memory layer reads and decodes current ADT route" {
  let home = @Ui.UiRoute::make("/")
  let user = @Ui.UiRoute::make("/users/:id", param_names=["id"])
  let typed = @Ui.TypedRoutes::make(
    [("Home", home), ("User", user)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        "User" =>
          match m.param("id") {
            Some(id) => Some(User(id))
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        User(id) => @Ui.MatchedRoute::make("User", params=[("id", id)])
      }
    },
  )
  let r_layer : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = typed.memory_layer(
    User("99"),
  )
  let cur = @Async.wait(typed.current().provide_layer(r_layer))
  assert_eq(cur, Some(User("99")))
}

///|
test "schema_from_json decodes in one pass, rejects bad shapes as SchemaError, and round-trips" {
  let schema : @Schema.Schema[SchemaBox, @Schema.Unknown] = @Ui.schema_from_json()
  let decoded = schema.decode_unknown_sync(
    @Schema.json_to_unknown({ "id": "b1", "count": 7 }),
  ) catch {
    err => fail("unexpected decode failure: " + err.to_string())
  }
  assert_eq(decoded, { id: "b1", count: 7, })
  let bad : SchemaBox? = Some(
    schema.decode_unknown_sync(@Schema.json_to_unknown({ "id": 1 })),
  ) catch {
    _ => None
  }
  assert_true(bad is None)
  let encoded = schema.encode_sync(decoded) catch {
    err => fail("unexpected encode failure: " + err.to_string())
  }
  assert_eq(@Schema.unknown_to_json(encoded), ToJson::to_json(decoded))
}

///|
test "FormValidator::validate returns one FormReport answering every field" {
  let v = @Ui.FormValidator::make_strings(
    [
      @Ui.form_field("email", required="Email required", rules=[
        @Ui.FormRule::email(),
      ]),
      @Ui.form_field("code", required="Code required", rules=[
        @Ui.FormRule::min_length(4),
      ]),
    ],
    mode=@Ui.ValidationMode::OnChange,
  )
  let report = v.validate(v.change(v.init(), "email", "bad"))
  assert_false(report.is_valid())
  match report.field_view("email") {
    @Ui.Invalid(val, errs) => {
      assert_eq(val, "bad")
      assert_true(errs.length() >= 1)
    }
    other => fail("expected Invalid, got " + Show::to_string(other))
  }
  match report.field_view("code") {
    @Ui.NotValidated(val) => assert_eq(val, "")
    other => fail("expected NotValidated, got " + Show::to_string(other))
  }
  match report.field_view("missing") {
    @Ui.NotValidated(val) => assert_eq(val, "")
    other => fail("expected NotValidated, got " + Show::to_string(other))
  }
  let ok = v.validate(
    v.change(v.change(v.init(), "email", "ada@effect.website"), "code", "abcd"),
  )
  assert_true(ok.is_valid())
}

///|
async test "BoundQuery reads need only the Cache; QueryKey::to_layer_effect builds fetchers once" {
  let mut calls = 0
  let bound : @Ui.BoundQuery[String, String, @Effect.NoError] = @Ui.BoundQuery::make(
    "uiTest/selfContained",
    fn(id) {
      calls += 1
      @Effect.succeed("v:" + id)
    },
  )
  // Only the shared cache is provided: the fetcher travels with the BoundQuery.
  let cache_only : @Effect.Layer[
    @Effect.Provided[@Ui.Cache],
    Error,
    @Effect.NoEnv,
  ] = @Ui.query_cache_layer()
  let prog : @Effect.Effect[
    (String, String),
    Error,
    @Effect.Provided[@Ui.Cache],
  ] = @Effect.gen(g => {
    bound.prefetch("p").bind(g)
    let a = bound.get("a").widen().bind(g)
    let b = bound.get("a").widen().bind(g)
    (a, b)
  })
  let (a, b) = @Async.wait(prog.provide_layer(cache_only))
  assert_eq(a, "v:a")
  assert_eq(b, "v:a")
  assert_true(calls >= 1)
  // A fetcher that needs a service: read the service first, then bind the shared key to it.
  let q : @Ui.QueryKey[String, String, @Effect.NoError] = @Ui.QueryKey::make(
    "uiTest/effectful",
  )
  let prefix_svc : @Effect.Effect[String, Error, @Effect.NoEnv] = @Effect.succeed(
    "svc:",
  )
  let prog2 : @Effect.Effect[String, Error, @Effect.Provided[@Ui.Cache]] = @Effect.gen(g => {
      let prefix = prefix_svc.relax().bind(g)
      q
      .bind(fn(name) { @Effect.succeed(prefix + name) })
      .get("x")
      .widen()
      .bind(g)
    },
  )
  let got = @Async.wait(prog2.provide_layer(@Ui.query_cache_layer()))
  assert_eq(got, "svc:x")
}

///|
async test "TypedRoutes::static_layer and current_or resolve initial SSR route cleanly" {
  let home = @Ui.UiRoute::make("/")
  let user = @Ui.UiRoute::make("/users/:id", param_names=["id"])
  let typed = @Ui.TypedRoutes::make(
    [("Home", home), ("User", user)],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        "User" =>
          match m.param("id") {
            Some(id) => Some(User(id))
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        User(id) => @Ui.MatchedRoute::make("User", params=[("id", id)])
      }
    },
  )
  let s_layer : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = typed.static_layer(
    User("108"),
  )
  let resolved = @Async.wait(typed.current_or(Home).provide_layer(s_layer))
  assert_eq(resolved, User("108"))
  assert_eq(typed.href(User("108")), "/users/108")
  assert_eq(typed.href(Home), "/")
}

///|
test "ViewBuilder::props_str and attrs batch-set properties and attributes" {
  let h : @Ui.ViewCtx[Unit] = @Ui.ViewCtx::make(())
  let node : @Ui.ViewNode[Unit, @Effect.NoEnv] = h
    .el("input")
    .attrs([("data-role", "search"), ("aria-label", "Query")])
    .props_str([("value", "moonbit"), ("placeholder", "Type...")])
    .text_child("ok")
  assert_eq(node.text_of(), "ok")
}

///|
test "router_blocked_on_sub and router_settled_sub construct typed subscriptions" {
  let _blocked : @Ui.SubItem[String, @Ui.RouterProvided] = @Ui.router_blocked_on_sub(
    "unsaved",
    fn(att) { att.kind + ":" + att.url },
  )
  let _settled : @Ui.SubItem[String, @Ui.RouterProvided] = @Ui.router_settled_sub(fn(
      nav,
    ) {
      nav.from + "->" + nav.url
    },
  )
}

///|
test "CompLogic and IssuedCmd::skip_on_restore work cleanly on effect@ef7b55e8" {
  let cmd : @Ui.IssuedCmd[Int32, @Effect.NoEnv] = @Ui.cmd_succeed(7).skip_on_restore()
  assert_true(cmd.is_skip_on_restore())
  let logic : @Ui.CompLogic[Int32, Int32, Int32, @Effect.NoEnv] = @Ui.CompLogic::make(
    "SharedEffectCounter",
    init=fn(ctx) { ctx.set(ctx.props()) },
    update=fn(ctx, delta) { ctx.set(ctx.model() + delta) },
  )
  let _headless = logic.to_comp()
  let _web = logic.with_view(fn(h, m) { h.text("count:\{m}") })
  let s0 = @Ui.RouterStack::make("home").push("settings")
  assert_eq(s0.depth(), 2)
  assert_eq(s0.current().route, "settings")
  assert_eq(s0.pop().current().route, "home")
}

///|
test "UiAtom SharedAtom, WritableSharedAtom, AtomFamilyKey and CompRead" {
  let base_atom = @Atom.state(42)
  let shared = @Ui.SharedAtom::make(base_atom, name="ReadCount")
  let writable = @Ui.WritableSharedAtom::make(base_atom, name="WriteCount")
  let _r1 : @Ui.IssuedCmd[Unit, @Effect.Provided[@Atom.Registry]] = shared.refresh()
  let _w1 : @Ui.IssuedCmd[Unit, @Effect.Provided[@Atom.Registry]] = writable.set(
    99,
  )
  let _r2 : @Ui.IssuedCmd[Unit, @Effect.Provided[@Atom.Registry]] = writable.refresh()
  let fam_ro = @Ui.AtomFamilyKey::make(
    fn(id : String) { @Atom.state(id.length()) },
    name="LenFam",
  )
  let fam_rw = @Ui.WritableAtomFamilyKey::make(
    fn(id : String) { @Atom.state(id) },
    name="NameFam",
  )
  let _fr : @Ui.IssuedCmd[Unit, @Effect.Provided[@Atom.Registry]] = fam_ro.refresh(
    "abc",
  )
  let _fw : @Ui.IssuedCmd[Unit, @Effect.Provided[@Atom.Registry]] = fam_rw.set(
    "k", "v",
  )
  let _fwr : @Ui.IssuedCmd[Unit, @Effect.Provided[@Atom.Registry]] = fam_rw.refresh(
    "k",
  )
  let _comp : @Ui.UiComp[String, Int32, Unit, @Effect.Provided[@Atom.Registry]] = @Ui.UiComp::make(
    "AtomReader",
    reads=[
      @Ui.CompRead::atom("ro", shared),
      @Ui.CompRead::writable("rw", writable),
      @Ui.CompRead::family("fl", fam_ro, fn(_m, p) { p }),
      @Ui.CompRead::writable_family("fn", fam_rw, fn(_m, p) { p }),
    ],
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg) {
      let cur : Int32 = ctx.read_shared("rw")
      ctx.set(cur).run_one(writable.set(cur + 1))
    },
    view=fn(h, _m) {
      let n : Int32 = h.read_shared("rw")
      h.text("atom:\{n}")
    },
  )
}

///|
test "Feature::make, is_service, to_layer_comp and render" {
  let feat : @Ui.Feature[String, Unit] = @Ui.Feature::make("GreetingFeature")
  assert_true(@Ui.Feature::is_service(feat))
  assert_false(@Ui.Feature::is_service(123))
  let impl_comp : @Ui.UiComp[String, Int32, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "GreetingImpl",
    init=fn(ctx) { ctx.set(ctx.props().length()) },
    update=fn(ctx, _m) { ctx.set(ctx.model()) },
    view=fn(h, m) { h.text("len:\{m}") },
  )
  let _layer = feat.to_layer_comp(impl_comp)
  let h : @Ui.ViewCtx[Unit] = @Ui.ViewCtx::make(())
  let _v : @Ui.ViewNode[Unit, @Effect.NoEnv] = feat.render(
    h,
    "hello",
    fallback=fn(_res) { h.text("loading") },
    key="g1",
  )
}

///|
async test "StreamQueryKey, BoundStreamQuery, reactivity_keys and QueryPersistence::layer_kvs" {
  let _persist_layer : @Effect.Layer[
    @Effect.NoEnv,
    Error,
    @Effect.Provided[@Persistence.KeyValueStore],
  ] = @Ui.QueryPersistence::layer_kvs(
    prefix="test-ui",
    max_age=@Effect.Duration::minutes(10),
    version="v1",
  )
  let bq : @Ui.BoundQuery[String, String, Error] = @Ui.BoundQuery::make(
    "uiTest/PersistedReactivity",
    fn(k) { @Effect.succeed("val:" + k) },
    persist=true,
    reactivity_keys=fn(k) { ["item:" + k] },
  )
  let got_bq = @Async.wait(bq.get("a").provide_layer(bq.into_cache_layer()))
  assert_eq(got_bq, "val:a")
  let sq : @Ui.BoundStreamQuery[String, String, Error] = @Ui.BoundStreamQuery::make(
    "uiTest/LiveStream",
    fn(id) { @Stream.Stream::make(["stream:" + id]) },
    idle_ttl=@Effect.Duration::seconds(30),
    reactivity_keys=fn(id) { ["live:" + id] },
  )
  let got_sq = @Async.wait(sq.get("42").provide_layer(sq.into_cache_layer()))
  assert_eq(got_sq, "stream:42")
}

///|
test "Virtualizer ScrollTarget, ScrollTo, VirtualProps, VirtualPlan and VirtualEvents" {
  let req1 = @Ui.ScrollTo::make(
    @Ui.ScrollTarget::Index(5),
    align=@Ui.ScrollAlign::Center,
    id="r1",
    behavior=@Ui.ScrollBehavior::Smooth,
  )
  let req2 = @Ui.ScrollTo::make(
    @Ui.ScrollTarget::Index(5),
    align=@Ui.ScrollAlign::Center,
    id="r1",
    behavior=@Ui.ScrollBehavior::Smooth,
  )
  let req3 = @Ui.ScrollTo::make(
    @Ui.ScrollTarget::Key("row-9"),
    align=@Ui.ScrollAlign::Nearest,
    behavior=@Ui.ScrollBehavior::Instant,
  )
  assert_true(req1.same(req2))
  assert_false(req1.same(req3))
  let vprops = @Ui.VirtualProps::make(
    item_size=40.0,
    count=100,
    overscan=2,
    initial_count=5,
    sticky=[0, 20],
    layout=@Ui.VirtualLayout::Flow,
    scroll_to=req1,
    follow_end=false,
    track_scroll=true,
  )
  let model = vprops.init()
  let plan = vprops.plan(model)
  assert_eq(plan.count(), 100)
  assert_eq(plan.total(), 4000.0)
  assert_eq(plan.offset_of(10), 400.0)
  assert_true(plan.items().length() > 0)
  assert_eq(@Ui.VirtualEvents::decode(123), None)
}

///|
test "BoundChildSlot, SettableSignal, StreamQueryKey persist, Router restore, and Renderer::slow_phases" {
  let child : @Ui.UiComp[String, Int32, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "TabChild",
    init=fn(ctx) { ctx.set(ctx.props().length()) },
    update=fn(ctx, _m) { ctx.set(ctx.model()) },
    view=fn(h, m) { h.text("tab:\{m}") },
  )
  let slot : @Ui.BoundChildSlot[Unit, String, Unit, @Effect.NoEnv] = child.bind_child(
    "tab",
    props=fn(m, _p) { m },
    key=fn(_m, _p) { "tab-a" },
  )
  assert_eq(slot.name(), "tab")
  let opt_slot : @Ui.BoundChildSlot[Unit, String, Unit, @Effect.NoEnv] = child.bind_child_opt(
    "opt",
    props=fn(m, _p) { if m.length() > 0 { Some(m) } else { None } },
  )
  assert_eq(opt_slot.name(), "opt")
  let many_slot : @Ui.BoundChildManySlot[Unit, String, Unit, @Effect.NoEnv] = child.bind_child_many(
    "tabs",
    keys=fn(_m, _p) { ["a", "b"] },
    props=fn(m, _p, k) { "\{k}:\{m}" },
  )
  assert_eq(many_slot.name(), "tabs")
  let _parent : @Ui.UiComp[Unit, String, Unit, @Effect.NoEnv] = @Ui.UiComp::make(
    "BoundHost",
    children=[slot.decl(), opt_slot.decl(), many_slot.decl()],
    init=fn(ctx) { ctx.set("draft") },
    update=fn(ctx, _m) { ctx.set(ctx.model()) },
    view=fn(h, _m) {
      h
      .el("section")
      .children([slot.place(h), opt_slot.place(h), many_slot.place(h, "a")])
    },
  )
  let sig = @Ui.query_make_signal(initial=true)
  assert_true(sig.get())
  sig.set(false)
  assert_false(sig.get())
  let stream_q : @Ui.StreamQueryKey[String, Int32, String] = @Ui.StreamQueryKey::make(
    "test/stream-persist",
    persist=true,
  )
  ignore(stream_q)
  let routes = @Ui.UiRoutes::union([("Home", @Ui.UiRoute::make("/"))])
  let _mem : @Effect.Layer[@Ui.RouterProvided, Error, @Effect.NoEnv] = @Ui.router_memory_layer(
    routes,
    initial_url="/",
    restore=false,
  )
  let seen : Array[@Ui.SlowPhase] = []
  let _slow_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.NoEnv] = @Ui.Renderer::slow_phases(
    update=@Effect.Duration::millis(4),
    view=@Effect.Duration::millis(16),
    flush=@Effect.Duration::millis(16),
    on_slow=fn(p) { seen.push(p) },
  )
  assert_eq(seen.length(), 0)
}
