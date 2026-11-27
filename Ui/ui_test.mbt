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
  let q : @Ui.QueryKey[String, String, @Effect.NoError, @Effect.NoEnv] = @Ui.QueryKey::make(
    "uiTest/greet",
    stale_time="5 minutes",
  )
  let q_layer : @Effect.Layer[@Effect.NoEnv, Error, @Effect.Provided[@Ui.Cache]] = q
    .to_layer(fn(name) {
      calls += 1
      @Effect.succeed("hi:" + name + "#" + calls.to_string())
    })
    .relax()
  let prog : @Effect.Effect[
    (String, String, String),
    Error,
    @Effect.Provided[@Ui.Cache],
  ] = @Effect.gen(g => {
    let a = q.get("world").bind(g)
    let b = q.get("world").bind(g)
    q.invalidate(args="world").bind(g)
    let c = q.get("world").bind(g)
    (a, b, c)
  })
  let with_q = prog.provide_layer_some(q_layer, fn(cache, _) { cache })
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
