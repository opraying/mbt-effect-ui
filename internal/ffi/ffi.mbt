///|
/// Untyped JavaScript value. Never part of a public signature of the module.
#external
pub type Js

///|
pub fn[A] js(a : A) -> Js = "%identity"

///|
pub fn[A] Js::cast(eff : Js) -> A = "%identity"

///|
#module("effect/Effect")
pub extern "js" fn ffi_succeed(a : Js) -> Js = "succeed"

///|
#module("effect/Effect")
pub extern "js" fn ffi_fail(e : Js) -> Js = "fail"

///|
#module("effect/Effect")
pub extern "js" fn ffi_die(defect : Js) -> Js = "die"

///|
#module("effect/Effect")
pub extern "js" fn ffi_sync(f : () -> Js) -> Js = "sync"

///|
#module("effect/Effect")
pub extern "js" fn ffi_suspend(f : () -> Js) -> Js = "suspend"

///|
#module("effect/Effect")
pub extern "js" fn ffi_map(eff : Js, f : (Js) -> Js) -> Js = "map"

///|
#module("effect/Effect")
pub extern "js" fn ffi_flat_map(eff : Js, f : (Js) -> Js) -> Js = "flatMap"

///|
#module("effect/Effect")
pub extern "js" fn ffi_tap(eff : Js, f : (Js) -> Js) -> Js = "tap"

///|
#module("effect/Effect")
pub extern "js" fn ffi_catch(eff : Js, f : (Js) -> Js) -> Js = "catch"

///|
#module("effect/Effect")
pub extern "js" fn ffi_map_error(eff : Js, f : (Js) -> Js) -> Js = "mapError"

///|
#module("effect/Effect")
pub extern "js" fn ffi_match_effect(eff : Js, handlers : Js) -> Js = "matchEffect"

///|
pub extern "js" fn ffi_match_handlers(
  on_failure : (Js) -> Js,
  on_success : (Js) -> Js,
) -> Js =
  #| (onFailure, onSuccess) => ({ onFailure, onSuccess })

///|
#module("effect/Effect")
pub extern "js" fn ffi_ensuring(eff : Js, finalizer : Js) -> Js = "ensuring"

///|
#module("effect/Effect")
pub extern "js" fn ffi_on_interrupt(eff : Js, finalizer : (Js) -> Js) -> Js = "onInterrupt"

///|
#module("effect/Effect")
pub extern "js" fn ffi_exit(eff : Js) -> Js = "exit"

///|
#module("effect/Effect")
pub extern "js" fn ffi_all(effects : FixedArray[Js], options : Js) -> Js = "all"

///|
pub extern "js" fn ffi_concurrency(n : Int32) -> Js =
  #| (n) => ({ concurrency: n <= 0 ? "unbounded" : n })

///|
#module("effect/Effect")
pub extern "js" fn ffi_sleep(duration : Js) -> Js = "sleep"

///|
#module("effect/Effect")
pub extern "js" fn ffi_timeout_option(eff : Js, duration : Js) -> Js = "timeoutOption"

///|
#module("effect/Effect")
pub extern "js" fn ffi_delay(eff : Js, duration : Js) -> Js = "delay"

///|
#module("effect/Effect")
pub extern "js" fn ffi_race(self_ : Js, that : Js) -> Js = "race"

///|
#module("effect/Effect")
pub extern "js" fn ffi_zip(self_ : Js, that : Js) -> Js = "zip"

///|
/// `Option<A>` of Effect -> MoonBit-friendly `{ some, value }`.
pub extern "js" fn ffi_option_is_some(o : Js) -> Bool =
  #| (o) => o !== null && typeof o === "object" && o._tag === "Some"

///|
pub extern "js" fn ffi_option_value(o : Js) -> Js =
  #| (o) => o.value

///|
#module("effect/Option")
pub extern "js" fn ffi_option_none() -> Js = "none"

///|
#module("effect/Option")
pub extern "js" fn ffi_option_some(value : Js) -> Js = "some"

///|
#module("effect/Effect")
pub extern "js" fn ffi_service(key : Js) -> Js = "service"

///|
#module("effect/Effect")
pub extern "js" fn ffi_provide_service(eff : Js, key : Js, value : Js) -> Js = "provideService"

///|
#module("effect/Effect")
pub extern "js" fn ffi_fork_child(eff : Js) -> Js = "forkChild"

///|
#module("effect/Effect")
pub extern "js" fn ffi_fork_scoped(eff : Js) -> Js = "forkScoped"

///|
#module("effect/Fiber")
pub extern "js" fn ffi_fiber_join(fiber : Js) -> Js = "join"

///|
#module("effect/Fiber")
pub extern "js" fn ffi_fiber_interrupt(fiber : Js) -> Js = "interrupt"

///|
#module("effect/Effect")
pub extern "js" fn ffi_run_sync_exit(eff : Js) -> Js = "runSyncExit"

///|
#module("effect/Effect")
pub extern "js" fn ffi_run_fork(eff : Js) -> Js = "runFork"

///|
pub extern "js" fn ffi_then(
  p : Js,
  on_ok : (Js) -> Unit,
  on_err : (Js) -> Unit,
) -> Unit =
  #| (p, ok, err) => { p.then(ok, err) }

///|
#module("effect/Context")
pub extern "js" fn ffi_service_key(id : String) -> Js = "Service"

///|
/// One `Context.Service` key object per id.
pub extern "js" fn ffi_service_key_cache(
  id : String,
  make : (String) -> Js,
) -> Js =
  #| (id, make) => {
  #|   const cache = (globalThis[Symbol.for("opraying/effect/keys")] ??= new Map());
  #|   let key = cache.get(id);
  #|   if (key === undefined) cache.set(id, key = make(id));
  #|   return key;
  #| }

///|
pub fn ffi_service_key_cached(id : String) -> Js {
  ffi_service_key_cache(id, ffi_service_key)
}

///|
#module("effect/Context")
pub extern "js" fn ffi_reference_key(id : String, options : Js) -> Js = "Reference"

///|
pub extern "js" fn ffi_reference_options(default_value : () -> Js) -> Js =
  #| (defaultValue) => ({ defaultValue })

///|
/// One `Context.Reference` key object per id.
pub extern "js" fn ffi_reference_key_cache(
  id : String,
  default_value : () -> Js,
  make : (String, Js) -> Js,
  opts : (() -> Js) -> Js,
) -> Js =
  #| (id, defaultValue, make, opts) => {
  #|   const cache = (globalThis[Symbol.for("opraying/effect/refs")] ??= new Map());
  #|   let key = cache.get(id);
  #|   if (key === undefined) cache.set(id, key = make(id, opts(defaultValue)));
  #|   return key;
  #| }

///|
pub fn ffi_reference_key_cached(id : String, default_value : () -> Js) -> Js {
  ffi_reference_key_cache(
    id, default_value, ffi_reference_key, ffi_reference_options,
  )
}

///|
/// Exit -> 0 success | 1 typed failure | 2 defect | 3 interrupted.
pub extern "js" fn ffi_exit_kind(exit : Js) -> Int32 =
  #| (exit) => {
  #|   if (exit._tag === "Success") return 0;
  #|   const rs = exit.cause.reasons;
  #|   if (rs.some((r) => r._tag === "Fail")) return 1;
  #|   if (rs.some((r) => r._tag === "Die")) return 2;
  #|   return 3;
  #| }

///|
pub extern "js" fn ffi_exit_payload(exit : Js) -> Js =
  #| (exit) => {
  #|   if (exit._tag === "Success") return exit.value;
  #|   const rs = exit.cause.reasons;
  #|   const f = rs.find((r) => r._tag === "Fail");
  #|   if (f) return f.error;
  #|   const d = rs.find((r) => r._tag === "Die");
  #|   return d ? d.defect : undefined;
  #| }

///|
pub extern "js" fn ffi_to_string(v : Js) -> String =
  #| (v) => (v instanceof Error && v.stack) ? String(v.stack) : String(v)

///|
pub extern "js" fn ffi_new_error(message : String) -> Js =
  #| (message) => new Error(message)

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_succeed(key : Js, value : Js) -> Js = "succeed"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_effect(key : Js, build : Js) -> Js = "effect"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_provide(layer : Js, dep : Js) -> Js = "provide"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_merge2(a : Js, b : Js) -> Js = "mergeAll"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_merge3(a : Js, b : Js, c : Js) -> Js = "mergeAll"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_merge4(a : Js, b : Js, c : Js, d : Js) -> Js = "mergeAll"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_merge5(
  a : Js,
  b : Js,
  c : Js,
  d : Js,
  e : Js,
) -> Js = "mergeAll"

///|
#module("effect/Effect")
pub extern "js" fn ffi_provide_layer(eff : Js, layer : Js) -> Js = "provide"

///|
#module("effect/Effect")
pub extern "js" fn ffi_acquire_release(
  acquire : Js,
  release : (Js) -> Js,
) -> Js = "acquireRelease"

///|
#module("effect/Effect")
pub extern "js" fn ffi_add_finalizer(finalizer : (Js) -> Js) -> Js = "addFinalizer"

///|
#module("effect/Effect")
pub extern "js" fn ffi_scoped(eff : Js) -> Js = "scoped"

///|
/// `plain = false`: give the constructor of `e` a `_tag`, getters for its
/// positional fields, `toJSON` and Node's inspect hook, once (the prototype
/// is shared by every value of that constructor), and return `e`.
/// `plain = true`: return a fresh `{ _tag, ...fields }`.
///
/// Field names that would break the value are refused: a getter-only `_0`
/// on the prototype makes every later construction throw, `$tag` is what
/// `match` reads, and `then` would make the error a thenable.
pub extern "js" fn ffi_tag_error(
  e : Js,
  tag : String,
  fields : FixedArray[String],
  plain : Bool,
) -> Js =
  #| (e, tag, fields, plain) => {
  #|   const proto = Object.getPrototypeOf(e);
  #|   if (plain || !Object.hasOwn(proto, "_tag")) {
  #|     let arity = 0;
  #|     while (Object.hasOwn(e, "_" + arity)) arity++;
  #|     if (arity !== fields.length) {
  #|       throw new Error("opraying/effect: TaggedError \"" + tag + "\" names " + fields.length + " field(s), its constructor has " + arity);
  #|     }
  #|     const reserved = /^(_\d+|\$tag|_tag|toJSON|constructor|__proto__|then|toString|valueOf)$/;
  #|     fields.forEach((name, i) => {
  #|       if (reserved.test(name) || fields.indexOf(name) !== i) {
  #|         throw new Error("opraying/effect: TaggedError \"" + tag + "\" cannot have a field named \"" + name + "\"");
  #|       }
  #|     });
  #|   }
  #|   if (plain) {
  #|     const out = { _tag: tag };
  #|     fields.forEach((name, i) => { out[name] = e["_" + i]; });
  #|     return out;
  #|   }
  #|   if (!Object.hasOwn(proto, "_tag")) {
  #|     const toJSON = function () {
  #|       const out = { _tag: tag };
  #|       fields.forEach((name, i) => { out[name] = this["_" + i]; });
  #|       return out;
  #|     };
  #|     Object.defineProperty(proto, "_tag", { value: tag });
  #|     fields.forEach((name, i) => {
  #|       Object.defineProperty(proto, name, { get() { return this["_" + i]; } });
  #|     });
  #|     Object.defineProperty(proto, "toJSON", { value: toJSON });
  #|     Object.defineProperty(proto, Symbol.for("nodejs.util.inspect.custom"), { value: toJSON });
  #|   }
  #|   return e;
  #| }

///|
pub extern "js" fn ffi_error_tag(e : Js) -> String? =
  #| (e) => (e !== null && typeof e === "object" && typeof e._tag === "string") ? e._tag : undefined

///|
pub extern "js" fn ffi_error_message(e : Js) -> String =
  #| (e) => {
  #|   if (e !== null && typeof e === "object") {
  #|     if (typeof e.message === "string") return e.message;
  #|     try {
  #|       const s = JSON.stringify(e);
  #|       if (typeof s === "string") return s;
  #|     } catch {}
  #|   }
  #|   return String(e);
  #| }

///|
pub extern "js" fn ffi_get(value : Js, field : String) -> Js =
  #| (value, field) => value[field]

///|
pub extern "js" fn ffi_same(a : Js, b : Js) -> Bool =
  #| (a, b) => a === b

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_catch(layer : Js, f : (Js) -> Js) -> Js = "catch"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_unwrap(effect : Js) -> Js = "unwrap"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_provide_merge(layer : Js, dep : Js) -> Js = "provideMerge"

///|
#module("effect/Effect")
pub extern "js" fn ffi_promise(f : () -> Js) -> Js = "promise"

///|
#module("effect/Effect")
pub extern "js" fn ffi_catch_if(
  eff : Js,
  pred : (Js) -> Bool,
  f : (Js) -> Js,
) -> Js = "catchIf"

///|
/// `Cause.Done`: how a `Pull` or an ended `Queue` says "no more". It
/// travels in the failure channel, so it must be caught before a failure is
/// typed as `E`.
#module("effect/Cause")
pub extern "js" fn ffi_is_done(e : Js) -> Bool = "isDone"

///|
#module("effect/Effect")
pub extern "js" fn ffi_retry(eff : Js, policy : Js) -> Js = "retry"

///|
#module("effect/Effect")
pub extern "js" fn ffi_repeat(eff : Js, policy : Js) -> Js = "repeat"

///|
pub extern "js" fn ffi_retry_options(times : Int32, while_ : Js) -> Js =
  #| (times, while_) => (while_ === undefined ? { times } : { times, while: while_ })

///|
pub extern "js" fn ffi_undefined() -> Js =
  #| () => undefined

///|
pub extern "js" fn ffi_is_undefined(v : Js) -> Bool =
  #| (v) => v === undefined

///|
/// Return the shared frozen sentinel used to box MoonBit `Unit` (`()` -> `undefined`) across
/// `@effect/ui` event/query boundaries that reserve `undefined` for "ignore" / "disabled".
pub extern "js" fn ffi_unit_sentinel() -> Js =
  #| () => {
  #|   let s = globalThis.__mbtUiUnitSentinel;
  #|   if (s === undefined) {
  #|     s = Object.freeze({ "~mbtUnit": 1 });
  #|     globalThis.__mbtUiUnitSentinel = s;
  #|   }
  #|   return s;
  #| }

///|
/// Box JS `undefined` (MoonBit `Unit`) into the frozen unit sentinel while passing all other values through unchanged.
pub extern "js" fn ffi_box_msg(msg : Js) -> Js =
  #| (msg) => {
  #|   if (msg !== undefined) return msg;
  #|   let s = globalThis.__mbtUiUnitSentinel;
  #|   if (s === undefined) {
  #|     s = Object.freeze({ "~mbtUnit": 1 });
  #|     globalThis.__mbtUiUnitSentinel = s;
  #|   }
  #|   return s;
  #| }

///|
/// Hand a MoonBit value that upstream may treat as a message/event to JS: `()` (JS `undefined`)
/// becomes the unit sentinel so upstream never mistakes it for "no message". Pair with `unbox_value`.
pub fn[T] box_value(v : T) -> Js {
  ffi_box_msg(js(v))
}

///|
/// Read back a value produced by `box_value` (the sentinel becomes `()` again).
pub fn[T] unbox_value(v : Js) -> T {
  ffi_unbox_msg(v).cast()
}

///|
/// Unbox the MoonBit unit sentinel back into JS `undefined` (`()`).
pub extern "js" fn ffi_unbox_msg(msg : Js) -> Js =
  #| (msg) => {
  #|   if (msg === globalThis.__mbtUiUnitSentinel) return undefined;
  #|   if (msg !== null && typeof msg === "object" && msg["~mbtUnit"] === 1 && Object.keys(msg).length === 1) {
  #|     return undefined;
  #|   }
  #|   return msg;
  #| }

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_recurs(times : Int32) -> Js = "recurs"

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_spaced(duration : Js) -> Js = "spaced"

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_fixed(duration : Js) -> Js = "fixed"

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_exponential(
  base_duration : Js,
  factor : Double,
) -> Js = "exponential"

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_while(schedule : Js, pred : (Js) -> Bool) -> Js = "while"

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_max(schedules : FixedArray[Js]) -> Js = "max"

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_min(schedules : FixedArray[Js]) -> Js = "min"

///|
#module("effect/Schedule")
pub extern "js" fn ffi_schedule_jittered(schedule : Js) -> Js = "jittered"

///|
pub extern "js" fn ffi_metadata_input(metadata : Js) -> Js =
  #| (metadata) => metadata.input

///|
pub extern "js" fn ffi_metadata_output(metadata : Js) -> Js =
  #| (metadata) => metadata.output

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_millis(duration : Js) -> Double = "toMillis"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_from_array(values : FixedArray[Js]) -> Js = "fromArray"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_from_effect(eff : Js) -> Js = "fromEffect"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_unfold(init : Js, step : (Js) -> Js) -> Js = "unfold"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_from_queue(queue : Js) -> Js = "fromQueue"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_map(stream : Js, f : (Js) -> Js) -> Js = "map"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_map_effect(
  stream : Js,
  f : (Js) -> Js,
  options : Js,
) -> Js = "mapEffect"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_flat_map(stream : Js, f : (Js) -> Js) -> Js = "flatMap"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_filter(stream : Js, f : (Js) -> Bool) -> Js = "filter"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_take(stream : Js, n : Int32) -> Js = "take"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_concat(stream : Js, that : Js) -> Js = "concat"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_ensuring(stream : Js, finalizer : Js) -> Js = "ensuring"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_run_collect(stream : Js) -> Js = "runCollect"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_run_for_each(stream : Js, f : (Js) -> Js) -> Js = "runForEach"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_run_fold(
  stream : Js,
  init : () -> Js,
  f : (Js, Js) -> Js,
) -> Js = "runFold"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_run_drain(stream : Js) -> Js = "runDrain"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_to_pull(stream : Js) -> Js = "toPull"

///|
pub extern "js" fn ffi_pair(a : Js, b : Js) -> Js =
  #| (a, b) => [a, b]

///|
#module("effect/Ref")
pub extern "js" fn ffi_ref_make(value : Js) -> Js = "make"

///|
#module("effect/Ref")
pub extern "js" fn ffi_ref_get(ref_ : Js) -> Js = "get"

///|
#module("effect/Ref")
pub extern "js" fn ffi_ref_set(ref_ : Js, value : Js) -> Js = "set"

///|
#module("effect/Ref")
pub extern "js" fn ffi_ref_update(ref_ : Js, f : (Js) -> Js) -> Js = "update"

///|
#module("effect/Ref")
pub extern "js" fn ffi_ref_update_and_get(ref_ : Js, f : (Js) -> Js) -> Js = "updateAndGet"

///|
#module("effect/Ref")
pub extern "js" fn ffi_ref_get_and_set(ref_ : Js, value : Js) -> Js = "getAndSet"

///|
#module("effect/Ref")
pub extern "js" fn ffi_ref_modify(ref_ : Js, f : (Js) -> Js) -> Js = "modify"

///|
#module("effect/Deferred")
pub extern "js" fn ffi_deferred_make() -> Js = "make"

///|
#module("effect/Deferred")
pub extern "js" fn ffi_deferred_await(deferred : Js) -> Js = "await"

///|
#module("effect/Deferred")
pub extern "js" fn ffi_deferred_succeed(deferred : Js, value : Js) -> Js = "succeed"

///|
#module("effect/Deferred")
pub extern "js" fn ffi_deferred_fail(deferred : Js, error : Js) -> Js = "fail"

///|
#module("effect/Deferred")
pub extern "js" fn ffi_deferred_is_done(deferred : Js) -> Js = "isDone"

///|
#module("effect/Queue")
pub extern "js" fn ffi_queue_bounded(capacity : Int32) -> Js = "bounded"

///|
#module("effect/Queue")
pub extern "js" fn ffi_queue_unbounded() -> Js = "unbounded"

///|
#module("effect/Queue")
pub extern "js" fn ffi_queue_offer(queue : Js, value : Js) -> Js = "offer"

///|
#module("effect/Queue")
pub extern "js" fn ffi_queue_take(queue : Js) -> Js = "take"

///|
#module("effect/Queue")
pub extern "js" fn ffi_queue_end(queue : Js) -> Js = "end"

///|
#module("effect/Queue")
pub extern "js" fn ffi_queue_size(queue : Js) -> Js = "size"

///|
#module("effect/ManagedRuntime")
pub extern "js" fn ffi_runtime_make(layer : Js) -> Js = "make"

///|
pub extern "js" fn ffi_runtime_run_sync_exit(runtime : Js, eff : Js) -> Js =
  #| (runtime, effect) => runtime.runSyncExit(effect)

///|
pub extern "js" fn ffi_runtime_run_fork(runtime : Js, eff : Js) -> Js =
  #| (runtime, effect) => runtime.runFork(effect)

///|
pub extern "js" fn ffi_runtime_context_effect(runtime : Js) -> Js =
  #| (runtime) => runtime.contextEffect

///|
pub extern "js" fn ffi_runtime_dispose_effect(runtime : Js) -> Js =
  #| (runtime) => runtime.disposeEffect

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_map_error(stream : Js, f : (Js) -> Js) -> Js = "mapError"

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_fail(error : Js) -> Js = "fail"

///|
#module("effect/Effect")
pub extern "js" fn ffi_tx(eff : Js) -> Js = "tx"

///|
#module("effect/Effect")
pub extern "js" fn ffi_tx_retry() -> Js = "txRetry"

///|
#module("effect/Sink")
pub extern "js" fn ffi_sink_map(sink : Js, f : (Js) -> Js) -> Js = "map"

///|
#module("effect/Sink")
pub extern "js" fn ffi_sink_map_error(sink : Js, f : (Js) -> Js) -> Js = "mapError"

///|
#module("effect/Sink")
pub extern "js" fn ffi_sink_unwrap(eff : Js) -> Js = "unwrap"

///|
#module("effect/Sink")
pub extern "js" fn ffi_sink_for_each_array(f : (FixedArray[Bytes]) -> Js) -> Js = "forEachArray"

// ---- Duration & Effect DX extensions --------------------------------------------

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_from_millis(ms : Double) -> Js = "millis"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_seconds(n : Double) -> Js = "seconds"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_minutes(n : Double) -> Js = "minutes"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_hours(n : Double) -> Js = "hours"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_days(n : Double) -> Js = "days"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_weeks(n : Double) -> Js = "weeks"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_from_input(input : Js) -> Js = "fromInput"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_from_input_unsafe(input : Js) -> Js = "fromInputUnsafe"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_from_iso(iso : String) -> Js = "fromIso"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_format(d : Js) -> String = "format"

///|
pub extern "js" fn ffi_duration_format_iso(d : Js, fmt : (Js) -> Js) -> String? =
  #| (d, fmt) => { const o = fmt(d); return o && o._tag === "Some" ? o.value : undefined }

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_format_iso_raw(d : Js) -> Js = "formatIso"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_to_seconds(d : Js) -> Double = "toSeconds"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_to_minutes(d : Js) -> Double = "toMinutes"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_to_hours(d : Js) -> Double = "toHours"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_to_days(d : Js) -> Double = "toDays"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_equals(a : Js, b : Js) -> Bool = "equals"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_less_than(a : Js, b : Js) -> Bool = "isLessThan"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_is_zero(d : Js) -> Bool = "isZero"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_is_finite(d : Js) -> Bool = "isFinite"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_sum(a : Js, b : Js) -> Js = "sum"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_subtract(a : Js, b : Js) -> Js = "subtract"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_times(d : Js, n : Double) -> Js = "times"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_max(a : Js, b : Js) -> Js = "max"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_min(a : Js, b : Js) -> Js = "min"

///|
pub extern "js" fn ffi_pos_infinity() -> Double =
  #| () => Infinity

///|
#module("effect/Effect")
pub extern "js" fn ffi_as(eff : Js, value : Js) -> Js = "as"

///|
#module("effect/Effect")
pub extern "js" fn ffi_as_void(eff : Js) -> Js = "asVoid"

///|
#module("effect/Effect")
pub extern "js" fn ffi_ignore(eff : Js) -> Js = "ignore"

///|
#module("effect/Effect")
pub extern "js" fn ffi_and_then(eff : Js, next : Js) -> Js = "andThen"

///|
#module("effect/Effect")
pub extern "js" fn ffi_tap_error(eff : Js, f : (Js) -> Js) -> Js = "tapError"

///|
#module("effect/Effect")
pub extern "js" fn ffi_or_else_succeed(eff : Js, f : () -> Js) -> Js = "orElseSucceed"

///|
#module("effect/Effect")
pub extern "js" fn ffi_flip(eff : Js) -> Js = "flip"

///|
#module("effect/Effect")
pub extern "js" fn ffi_forever(eff : Js) -> Js = "forever"

///|
#module("effect/Effect")
pub extern "js" fn ffi_for_each(
  items : FixedArray[Js],
  f : (Js) -> Js,
  options : Js,
) -> Js = "forEach"

///|
pub extern "js" fn ffi_for_each_options(
  concurrency : Int32,
  discard : Bool,
) -> Js =
  #| (n, discard) => ({ concurrency: n <= 0 ? "unbounded" : n, discard })

///|
#module("effect/Effect")
pub extern "js" fn ffi_option(eff : Js) -> Js = "option"

///|
#module("effect/Effect")
pub extern "js" fn ffi_result(eff : Js) -> Js = "result"

///|
pub extern "js" fn ffi_result_is_ok(r : Js) -> Bool =
  #| (r) => r !== null && typeof r === "object" && r._tag === "Success"

///|
pub extern "js" fn ffi_result_ok(r : Js) -> Js =
  #| (r) => r.success

///|
pub extern "js" fn ffi_result_err(r : Js) -> Js =
  #| (r) => r.failure

///|
#module("effect/Result")
pub extern "js" fn ffi_result_succeed(value : Js) -> Js = "succeed"

///|
#module("effect/Result")
pub extern "js" fn ffi_result_fail(error : Js) -> Js = "fail"

///|
#module("effect/Effect")
pub extern "js" fn ffi_race_all(effects : FixedArray[Js]) -> Js = "raceAll"

///|
#module("effect/Effect")
pub extern "js" fn ffi_timed(eff : Js) -> Js = "timed"

///|
pub extern "js" fn ffi_tuple_at(tup : Js, idx : Int32) -> Js =
  #| (tup, idx) => tup[idx]

///|
#module("effect/Effect")
pub extern "js" fn ffi_repeat_n(eff : Js, n : Int32) -> Js = "repeatN"

///|
#module("effect/Effect")
pub extern "js" fn ffi_timeout_or_else(eff : Js, options : Js) -> Js = "timeoutOrElse"

///|
pub extern "js" fn ffi_timeout_or_else_opts(
  duration : Js,
  on_timeout : () -> Js,
) -> Js =
  #| (duration, onTimeout) => ({ duration, onTimeout })

// ---- Phase 6: Cause, Tagged Errors, Pattern Matching, Layer & MemoMap ---------

///|
/// Cause -> 1 typed failure | 2 defect | 3 interrupted.
pub extern "js" fn ffi_cause_kind(cause : Js) -> Int32 =
  #| (cause) => {
  #|   const rs = cause.reasons;
  #|   if (rs.some((r) => r._tag === "Fail")) return 1;
  #|   if (rs.some((r) => r._tag === "Die")) return 2;
  #|   return 3;
  #| }

///|
pub extern "js" fn ffi_cause_payload(cause : Js) -> Js =
  #| (cause) => {
  #|   const rs = cause.reasons;
  #|   const f = rs.find((r) => r._tag === "Fail");
  #|   if (f) return f.error;
  #|   const d = rs.find((r) => r._tag === "Die");
  #|   return d ? d.defect : undefined;
  #| }

///|
#module("effect/Cause")
pub extern "js" fn ffi_cause_fail(error : Js) -> Js = "fail"

///|
#module("effect/Cause")
pub extern "js" fn ffi_cause_die(defect : Js) -> Js = "die"

///|
#module("effect/Cause")
pub extern "js" fn ffi_cause_interrupt() -> Js = "interrupt"

///|
#module("effect/Cause")
pub extern "js" fn ffi_cause_pretty(cause : Js) -> String = "pretty"

///|
pub extern "js" fn ffi_reason_tag(e : Js) -> String? =
  #| (e) => (e !== null && typeof e === "object" && e.reason !== null && typeof e.reason === "object" && typeof e.reason._tag === "string") ? e.reason._tag : undefined

///|
pub extern "js" fn ffi_reason_value(e : Js) -> Js =
  #| (e) => (e !== null && typeof e === "object") ? e.reason : undefined

///|
#module("effect/Effect")
pub extern "js" fn ffi_fail_cause(cause : Js) -> Js = "failCause"

///|
#module("effect/Effect")
pub extern "js" fn ffi_match(eff : Js, handlers : Js) -> Js = "match"

///|
#module("effect/Effect")
pub extern "js" fn ffi_match_cause(eff : Js, handlers : Js) -> Js = "matchCause"

///|
#module("effect/Effect")
pub extern "js" fn ffi_match_cause_effect(eff : Js, handlers : Js) -> Js = "matchCauseEffect"

///|
#module("effect/Effect")
pub extern "js" fn ffi_catch_cause(eff : Js, f : (Js) -> Js) -> Js = "catchCause"

///|
#module("effect/Effect")
pub extern "js" fn ffi_catch_defect(eff : Js, f : (Js) -> Js) -> Js = "catchDefect"

///|
#module("effect/Effect")
pub extern "js" fn ffi_tap_cause(eff : Js, f : (Js) -> Js) -> Js = "tapCause"

///|
#module("effect/Effect")
pub extern "js" fn ffi_tap_defect(eff : Js, f : (Js) -> Js) -> Js = "tapDefect"

///|
#module("effect/Effect")
pub extern "js" fn ffi_ignore_cause(eff : Js) -> Js = "ignoreCause"

///|
#module("effect/Effect")
pub extern "js" fn ffi_catch_tag(eff : Js, tag : String, f : (Js) -> Js) -> Js = "catchTag"

///|
#module("effect/Effect")
pub extern "js" fn ffi_catch_tags(eff : Js, handlers : Js) -> Js = "catchTags"

///|
pub extern "js" fn ffi_make_tag_handlers(
  tags : FixedArray[String],
  fns : FixedArray[(Js) -> Js],
) -> Js =
  #| (tags, fns) => {
  #|   const o = {};
  #|   for (let i = 0; i < tags.length; i++) {
  #|     const k = tags[i];
  #|     if (k === "__proto__") {
  #|       Object.defineProperty(o, k, { value: fns[i], writable: true, enumerable: true, configurable: true });
  #|     } else {
  #|       o[k] = fns[i];
  #|     }
  #|   }
  #|   return o;
  #| }

///|
#module("effect/Effect")
pub extern "js" fn ffi_catch_reason(
  eff : Js,
  error_tag : String,
  reason_tag : String,
  f : (Js) -> Js,
) -> Js = "catchReason"

///|
#module("effect/Effect")
pub extern "js" fn ffi_unwrap_reason(eff : Js, error_tag : String) -> Js = "unwrapReason"

///|
#module("effect/Effect")
pub extern "js" fn ffi_tap_error_tag(
  eff : Js,
  tag : String,
  f : (Js) -> Js,
) -> Js = "tapErrorTag"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_effect_discard(eff : Js) -> Js = "effectDiscard"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_fresh(layer : Js) -> Js = "fresh"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_or_die(layer : Js) -> Js = "orDie"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_catch_tag(
  layer : Js,
  tag : String,
  f : (Js) -> Js,
) -> Js = "catchTag"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_catch_cause(layer : Js, f : (Js) -> Js) -> Js = "catchCause"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_tap(layer : Js, f : (Js) -> Js) -> Js = "tap"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_tap_error(layer : Js, f : (Js) -> Js) -> Js = "tapError"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_tap_cause(layer : Js, f : (Js) -> Js) -> Js = "tapCause"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_launch(layer : Js) -> Js = "launch"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_mock(key : Js, partial : Js) -> Js = "mock"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_make_memo_map_unsafe() -> Js = "makeMemoMapUnsafe"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_fork_memo_map(parent : Js) -> Js = "forkMemoMap"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_build_with_memo_map(
  layer : Js,
  memo_map : Js,
  scope : Js,
) -> Js = "buildWithMemoMap"

///|
#module("effect/Layer")
pub extern "js" fn ffi_layer_from_build_memo(build : (Js, Js) -> Js) -> Js = "fromBuildMemo"

///|
#module("effect/Context")
pub extern "js" fn ffi_context_get(ctx : Js, key : Js) -> Js = "get"

///|
#module("effect/Context")
pub extern "js" fn ffi_context_get_option(ctx : Js, key : Js) -> Js = "getOption"

///|
#module("effect/Effect")
pub extern "js" fn ffi_effect_context() -> Js = "context"

///|
#module("effect/Effect")
pub extern "js" fn ffi_effect_with_span(eff : Js, name : String) -> Js = "withSpan"

///|
#module("effect/Effect")
pub extern "js" fn ffi_effect_sandbox(eff : Js) -> Js = "sandbox"

// ---- Phase 10: RawError, Json, DateTime/ByteSize & Reference helpers --------

///|
/// Read an arbitrary property from a raw JS error object (`undefined` if absent or non-object).
pub extern "js" fn ffi_raw_get(e : Js, key : String) -> Js =
  #| (e, key) => (e !== null && typeof e === "object" && key in e) ? e[key] : undefined

///|
/// Read the nested `cause` property from a raw JS error object (`undefined` if nullish/absent).
pub extern "js" fn ffi_raw_cause(e : Js) -> Js =
  #| (e) => (e !== null && typeof e === "object" && e.cause != null) ? e.cause : undefined

///|
/// Classify an arbitrary JS value for lossless `Json` conversion.
pub extern "js" fn ffi_js_value_kind(v : Js) -> String =
  #| (v) => {
  #|   if (v === null || v === undefined) return "null";
  #|   if (v === true) return "true";
  #|   if (v === false) return "false";
  #|   if (typeof v === "number") return Number.isFinite(v) ? "number" : "string";
  #|   if (typeof v === "string") return "string";
  #|   if (Array.isArray(v)) return "array";
  #|   if (typeof v === "object") return "object";
  #|   return "string";
  #| }

///|
/// Convert a MoonBit `Json` value into a plain JS value (`__proto__`-safe).
pub fn ffi_json_to_js(j : Json) -> Js {
  match j {
    Null => ffi_null()
    True => js(true)
    False => js(false)
    Number(n, ..) => js(n)
    String(s) => js(s)
    Array(xs) => {
      let arr : FixedArray[Js] = FixedArray::makei(xs.length(), fn(i) {
        ffi_json_to_js(xs[i])
      })
      js(arr)
    }
    Object(m) => {
      let obj = ffi_obj_new()
      for k, v in m {
        ffi_obj_set(obj, k, ffi_json_to_js(v))
      }
      obj
    }
  }
}

///|
fn ffi_js_to_json_depth(v : Js, depth : Int32) -> Json {
  if depth <= 0 {
    return Json::string(ffi_to_string(v))
  }
  match ffi_js_value_kind(v) {
    "null" => Json::null()
    "true" => Json::boolean(true)
    "false" => Json::boolean(false)
    "number" => Json::number(v.cast())
    "string" => Json::string(ffi_to_string(v))
    "array" => {
      let raw : FixedArray[Js] = v.cast()
      let out : Array[Json] = Array::makei(raw.length(), fn(i) {
        ffi_js_to_json_depth(raw[i], depth - 1)
      })
      Json::array(out)
    }
    "object" => {
      let out : Map[String, Json] = Map([])
      for k in ffi_record_keys(v) {
        out[k] = ffi_js_to_json_depth(ffi_record_get(v, k), depth - 1)
      }
      Json::object(out)
    }
    _ => Json::string(ffi_to_string(v))
  }
}

///|
/// Convert an arbitrary JS value into MoonBit `Json` (depth-bounded against cycles).
pub fn ffi_js_to_json(v : Js) -> Json {
  ffi_js_to_json_depth(v, 32)
}

///|
/// Build an Effect `Partial<DateTime.Parts>` object (singular keys:
/// `year`, `month`, `day`, `hour`, `minute`, `second`, `millisecond`).
pub extern "js" fn ffi_date_time_parts(
  year : Js,
  month : Js,
  day : Js,
  hour : Js,
  minute : Js,
  second : Js,
  millisecond : Js,
) -> Js =
  #| (year, month, day, hour, minute, second, millisecond) => {
  #|   const o = {};
  #|   if (year !== undefined) o.year = year;
  #|   if (month !== undefined) o.month = month;
  #|   if (day !== undefined) o.day = day;
  #|   if (hour !== undefined) o.hour = hour;
  #|   if (minute !== undefined) o.minute = minute;
  #|   if (second !== undefined) o.second = second;
  #|   if (millisecond !== undefined) o.millisecond = millisecond;
  #|   return o;
  #| }

///|
#module("effect/ByteSize")
pub extern "js" fn ffi_byte_size_from_input_unsafe(input : Js) -> Js = "fromInputUnsafe"

///|
/// Construct a JS `Set` from a `FixedArray[Js]`.
pub extern "js" fn ffi_set_from_array(items : FixedArray[Js]) -> Js =
  #| (items) => new Set(items)

///|
#module("effect/Effect")
pub extern "js" fn ffi_with_fiber_succeed(f : (Js) -> Js) -> Js = "withFiberSucceed"

///|
pub extern "js" fn ffi_fiber_scheduler(fiber : Js) -> Js =
  #| (fiber) => fiber.cache.scheduler

///|
/// Construct a fresh Effect `MixedScheduler` (`"sync"` | `"async"`) from the
/// runtime's default scheduler class constructor.
pub extern "js" fn ffi_scheduler_new_from_default(
  default_scheduler : Js,
  mode : String,
) -> Js =
  #| (sched, mode) => new sched.constructor(mode)

///|
#module("effect/Stream")
pub extern "js" fn ffi_stream_unwrap(eff : Js) -> Js = "unwrap"

///|
#module("effect/DateTime")
pub extern "js" fn ffi_date_from_utc(dt : Js) -> Js = "toDateUtc"

///|
#module("effect/DateTime")
pub extern "js" fn ffi_utc_from_date(date : Js) -> Js = "fromDateUnsafe"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_nanos_js(nanos : Js) -> Js = "nanos"

///|
#module("effect/Duration")
pub extern "js" fn ffi_duration_micros_js(micros : Js) -> Js = "micros"

// ---- Phase 9: JS ABI normalization, nullish, URL, object & Cause helpers -----

///|
/// Normalize a MoonBit `Int64` to a signed 64-bit JS `BigInt`.
/// MoonBit `--target js` may hold negative `Int64` values in unsigned two's-complement form.
pub extern "js" fn ffi_i64_out(x : Int64) -> Js =
  #| (x) => BigInt.asIntN(64, x)

///|
/// Normalize a MoonBit `UInt` to an unsigned 32-bit JS number (`>>> 0`).
pub extern "js" fn ffi_u32_out(x : UInt32) -> Js =
  #| (x) => x >>> 0

///|
/// True iff `v === null || v === undefined` (`v == null`).
pub extern "js" fn ffi_is_nullish(v : Js) -> Bool =
  #| (v) => v == null

///|
/// True iff `e` is already a compiled MoonBit `suberror` instance (payload or payload-less),
/// including `@Interop.tagged` instances whose `_tag` lives on the prototype.
/// Checks `$tag` specifically on `Object.getPrototypeOf(e)` (own prototype property) so plain
/// JS objects like `{ $tag: 7, message: "x" }` are NOT misclassified as MoonBit errors.
pub extern "js" fn ffi_is_mbt_error(e : Js) -> Bool =
  #| (e) => {
  #|   if (e === null || typeof e !== "object" || Object.hasOwn(e, "_tag")) return false;
  #|   const p = Object.getPrototypeOf(e);
  #|   return p !== null && Object.hasOwn(p, "$tag") && typeof p.$tag === "number";
  #| }

///|
/// Coerce a JS value to a canonical JS boolean (`Boolean(v)`).
pub extern "js" fn ffi_to_bool(v : Js) -> Bool =
  #| (v) => Boolean(v)

///|
/// Truncate a JS number to a canonical 32-bit signed integer (`v | 0`).
pub extern "js" fn ffi_to_int32(v : Js) -> Int32 =
  #| (v) => v | 0

///|
/// Normalize a JS unsigned 32-bit number to MoonBit's internal `UInt32` representation (`v | 0`).
pub extern "js" fn ffi_to_u32(v : Js) -> UInt32 =
  #| (v) => v | 0

///|
pub extern "js" fn ffi_null() -> Js =
  #| () => null

///|
pub extern "js" fn ffi_obj_new() -> Js =
  #| () => ({})

///|
/// Set an own enumerable property on `obj`, guarding `"__proto__"` via `Object.defineProperty`.
pub extern "js" fn ffi_obj_set(obj : Js, key : String, value : Js) -> Unit =
  #| (obj, key, value) => {
  #|   if (key === "__proto__") {
  #|     Object.defineProperty(obj, key, { value, writable: true, enumerable: true, configurable: true });
  #|   } else {
  #|     obj[key] = value;
  #|   }
  #| }

///|
pub extern "js" fn ffi_url_from_string(s : String) -> Js =
  #| (s) => new URL(s)

///|
pub extern "js" fn ffi_url_to_string(u : Js) -> String =
  #| (u) => typeof u === "string" ? u : u.href

///|
pub extern "js" fn ffi_exit_cause(exit : Js) -> Js =
  #| (exit) => exit._tag === "Failure" ? exit.cause : undefined

///|
pub extern "js" fn ffi_cause_reasons(cause : Js) -> FixedArray[Js] =
  #| (cause) => cause && Array.isArray(cause.reasons) ? cause.reasons : []

///|
/// CauseReason -> 1 Fail | 2 Die | 3 Interrupt.
pub extern "js" fn ffi_cause_reason_kind(reason : Js) -> Int32 =
  #| (r) => {
  #|   if (r && r._tag === "Fail") return 1;
  #|   if (r && r._tag === "Die") return 2;
  #|   return 3;
  #| }

///|
pub extern "js" fn ffi_cause_reason_payload(reason : Js) -> Js =
  #| (r) => {
  #|   if (r && r._tag === "Fail") return r.error;
  #|   if (r && r._tag === "Die") return r.defect;
  #|   return undefined;
  #| }

///|
#module("effect/Cause")
pub extern "js" fn ffi_cause_map(cause : Js, f : (Js) -> Js) -> Js = "map"

///|
/// Associate a MoonBit `Cause` object (`Fail` / `Die`) with its original Effect JS `Cause`
/// via a GC-safe `WeakMap` so compound causes (e.g. `[Interrupt, Die]`, `ensuring(fail, die)`)
/// retain every reason without breaking the 3-variant `Cause[E]` enum ABI.
pub extern "js" fn ffi_cause_attach(mbt_cause : Js, raw_cause : Js) -> Unit =
  #| (mbtCause, rawCause) => {
  #|   if (mbtCause !== null && typeof mbtCause === "object" && rawCause !== null && typeof rawCause === "object") {
  #|     const wm = (globalThis[Symbol.for("opraying/effect/cause_reasons")] ??= new WeakMap());
  #|     wm.set(mbtCause, rawCause);
  #|   }
  #| }

///|
pub extern "js" fn ffi_cause_get_attached(mbt_cause : Js) -> Js =
  #| (mbtCause) => {
  #|   if (mbtCause === null || typeof mbtCause !== "object") return undefined;
  #|   const wm = globalThis[Symbol.for("opraying/effect/cause_reasons")];
  #|   return wm ? wm.get(mbtCause) : undefined;
  #| }

///|
pub extern "js" fn ffi_record_from_entries(
  keys : FixedArray[String],
  values : FixedArray[Js],
) -> Js =
  #| (keys, values) => {
  #|   const o = {};
  #|   for (let i = 0; i < keys.length; i++) {
  #|     const k = keys[i];
  #|     if (k === "__proto__") {
  #|       Object.defineProperty(o, k, { value: values[i], writable: true, enumerable: true, configurable: true });
  #|     } else {
  #|       o[k] = values[i];
  #|     }
  #|   }
  #|   return o;
  #| }

///|
pub extern "js" fn ffi_record_keys(obj : Js) -> FixedArray[String] =
  #| (obj) => obj && typeof obj === "object" ? Object.keys(obj) : []

///|
pub extern "js" fn ffi_record_get(obj : Js, key : String) -> Js =
  #| (obj, key) => obj[key]

///|
pub fn[V] ffi_map_to_record(m : Map[String, V], encode : (V) -> Js) -> Js {
  let obj = ffi_obj_new()
  m.each(fn(k, v) { ffi_obj_set(obj, k, encode(v)) })
  obj
}

///|
pub fn[V] ffi_record_to_map(obj : Js, decode : (Js) -> V) -> Map[String, V] {
  let out : Map[String, V] = Map([])
  for k in ffi_record_keys(obj) {
    out[k] = decode(ffi_record_get(obj, k))
  }
  out
}

///|
#module("effect/SchemaRepresentation")
extern "js" fn ffi_schema_from_repr_init(doc : Js, rev : Js) -> Js = "fromRepresentation"

///|
extern "js" fn ffi_any_doc_init() -> Js =
  #| () => ({ representation: { _tag: "Any", checks: [] }, references: {} })

///|
extern "js" fn ffi_empty_rev_init() -> Js =
  #| () => ({ revivers: [] })

///|
let cached_schema_any : Ref[Js?] = { val: None, }

///|
/// Return the process-wide cached `Schema.Any` instance (initialized lazily on first call).
pub fn ffi_schema_any() -> Js {
  match cached_schema_any.val {
    Some(s) => s
    None => {
      let s = ffi_schema_from_repr_init(
        ffi_any_doc_init(),
        ffi_empty_rev_init(),
      )
      cached_schema_any.val = Some(s)
      s
    }
  }
}

///|
/// Safely parse JSON string into `{ ok: true, value }` or `{ ok: false, error }` without throwing.
pub extern "js" fn ffi_parse_json_safe(s : String) -> Js =
  #| (s) => {
  #|   try { return { ok: true, value: JSON.parse(s) }; }
  #|   catch (e) { return { ok: false, error: e instanceof Error ? e.message : String(e) }; }
  #| }

///|
/// Resolve an optional typed schema handle to its JS value, defaulting to the cached `Schema.Any`.
pub fn[S] ffi_schema_or_any(schema : S?) -> Js {
  match schema {
    Some(s) => js(s)
    None => ffi_schema_any()
  }
}

///|
/// The `model` Schema used when a component gives no `model_schema`; see [ffi_mbt_data_schema].
/// A refused Model is not shipped: the client re-runs `init` for that component (upstream
/// "deferred" path, with a warning).
pub fn[S] ffi_model_schema_or_unshipped(schema : S?) -> Js {
  match schema {
    Some(s) => js(s)
    None => ffi_unshipped_model_schema()
  }
}

///|
/// Whether a MoonBit value survives a JSON round trip unchanged: primitives (finite numbers),
/// tuples, `Array`s without `None` holes, and structs whose fields all qualify. Enums (their
/// `$tag` lives on the prototype, which JSON drops), `Map`, `Int64`, `BigInt`, `Bytes`,
/// `Json`, NaN and cycles do not.
extern "js" fn ffi_mbt_data_check(message : String) -> Js =
  #| (message) => [
  #|   (u) => {
  #|     const seen = new Set();
  #|     const builtin = (v) => Array.isArray(v) || ArrayBuffer.isView(v) || v instanceof ArrayBuffer ||
  #|       v instanceof Map || v instanceof Set || v instanceof Date || v instanceof RegExp ||
  #|       v instanceof Error || v instanceof Promise || v instanceof WeakMap || v instanceof WeakSet;
  #|     const ok = (v, inArray) => {
  #|       if (v === undefined) return !inArray;
  #|       if (v === null) return true;
  #|       const t = typeof v;
  #|       if (t === "boolean" || t === "string") return true;
  #|       if (t === "number") return Number.isFinite(v);
  #|       if (t !== "object" || seen.has(v)) return false;
  #|       seen.add(v);
  #|       let r;
  #|       if (Array.isArray(v)) {
  #|         r = Object.getPrototypeOf(v) === Array.prototype && v.length === Object.keys(v).length &&
  #|           v.every((x) => ok(x, true));
  #|       } else {
  #|         const p = Object.getPrototypeOf(v);
  #|         // A MoonBit struct is a class instance with only own data fields; an enum keeps its
  #|         // `$tag` on the prototype, which JSON drops.
  #|         const plain = p === Object.prototype || p === null ||
  #|           (!builtin(v) && !("$tag" in p) && Object.getOwnPropertyNames(p).every((k) => k === "constructor") &&
  #|             Object.getPrototypeOf(p) === Object.prototype);
  #|         r = plain && Object.getOwnPropertySymbols(v).length === 0 &&
  #|           Object.values(v).every((x) => ok(x, false));
  #|       }
  #|       seen.delete(v);
  #|       return r;
  #|     };
  #|     return ok(u, false);
  #|   },
  #|   { message },
  #| ]

///|
#module("effect/Schema")
extern "js" fn ffi_schema_decode_to(to : Js, transformation : Js) -> Js = "decodeTo"

///|
#module("effect/SchemaTransformation")
extern "js" fn ffi_transform_effect(options : Js) -> Js = "transformEffect"

///|
/// An `InvalidValue` issue carrying `message` (how Schema turns a filter's string result into
/// an issue). It leaves the value out: that is user data and may be large.
#module("effect/SchemaIssue")
extern "js" fn ffi_issue_from_message(message : String) -> Js = "makeSingle"

///|
#module("effect/Effect")
extern "js" fn ffi_effect_succeed_js(value : Js) -> Js = "succeed"

///|
#module("effect/Effect")
extern "js" fn ffi_effect_fail_js(error : Js) -> Js = "fail"

///|
extern "js" fn ffi_transform_opts(
  decode : (Js) -> Js,
  encode : (Js) -> Js,
) -> Js =
  #| (decode, encode) => ({ decode: (u) => decode(u), encode: (u) => encode(u) })

///|
extern "js" fn ffi_pipe(value : Js, f : Js) -> Js =
  #| (value, f) => value.pipe(f)

///|
extern "js" fn ffi_call_check(check : Js, value : Js) -> Bool =
  #| (check, value) => check[0](value)

///|
/// A `Schema.Any` whose *encoding* fails with `message` for values [ffi_mbt_data_check]
/// rejects. Decoding and the type guard accept anything, so in-memory uses (query patches,
/// equality) are unaffected; only shipping the value through JSON is refused. Used as the default
/// for Schemas whose values upstream ships across SSR hydration (Model, props, query values):
/// `Schema.Any` there silently corrupted MoonBit enums (`Route::List(All)` hydrated as
/// `{"_0":0}`).
pub fn ffi_mbt_data_schema(message : String) -> Js {
  let check = ffi_mbt_data_check(message)
  let transformation = ffi_transform_effect(
    ffi_transform_opts(ffi_effect_succeed_js, fn(u) {
      if ffi_call_check(check, u) {
        ffi_effect_succeed_js(u)
      } else {
        ffi_effect_fail_js(ffi_issue_from_message(message))
      }
    }),
  )
  let any_schema = ffi_schema_any()
  ffi_pipe(any_schema, ffi_schema_decode_to(any_schema, transformation))
}

///|
let cached_props_schema : Ref[Js?] = { val: None, }

///|
/// The `props` Schema used when a component gives no `props_schema`; see [ffi_mbt_data_schema].
pub fn[S] ffi_props_schema_or_data(schema : S?) -> Js {
  match schema {
    Some(s) => js(s)
    None =>
      match cached_props_schema.val {
        Some(s) => s
        None => {
          let s = ffi_mbt_data_schema(
            "no props_schema: these MoonBit props don't survive JSON, so they are left out of the SSR state " +
            "(pass props_schema=AnySchema::from(schema_from_json()) to ship them)",
          )
          cached_props_schema.val = Some(s)
          s
        }
      }
  }
}

///|
let cached_unshipped_model_schema : Ref[Js?] = { val: None, }

///|
fn ffi_unshipped_model_schema() -> Js {
  match cached_unshipped_model_schema.val {
    Some(s) => s
    None => {
      let s = ffi_mbt_data_schema(
        "no model_schema: this MoonBit Model doesn't survive JSON, so it is not sent to the client, " +
        "which re-runs init (pass model_schema=AnySchema::from(schema_from_json()) to hydrate it)",
      )
      cached_unshipped_model_schema.val = Some(s)
      s
    }
  }
}

///|
/// Build `Component.define` / `Html.component` / `OpenTui.component` definition options.
/// `events`, `elements`, and `queries` are omitted when `undefined`.
pub extern "js" fn ffi_component_def_opts(
  name : String,
  props_schema : Js,
  model_schema : Js,
  msg_schema : Js,
  events_schema : Js,
  elements : Js,
  queries : Js,
) -> Js =
  #| (name, props, model, message, events, elements, queries) => {
  #|   const o = { name, props, model, message };
  #|   if (events !== undefined) o.events = events;
  #|   if (elements !== undefined) o.elements = elements;
  #|   if (queries !== undefined) o.queries = queries;
  #|   return o;
  #| }

///|
/// Attach optional `reads` record and `children` binding factory to a `Component.define` options object.
pub extern "js" fn ffi_component_def_attach_ext(
  opts : Js,
  reads : Js,
  children : Js,
) -> Js =
  #| (o, reads, children) => {
  #|   if (reads !== undefined) o.reads = reads;
  #|   if (children !== undefined) o.children = children;
  #|   return o;
  #| }

///|
/// Call `definition.make({ init, update, view, subscriptions? })` on any component definition.
pub extern "js" fn ffi_component_make(definition : Js, opts : Js) -> Js =
  #| (d, o) => d.make(o)

///|
extern "js" fn ffi_component_make_opts_raw(
  init : (Js) -> Js,
  update : (Js, Js) -> Js,
  view : (Js, Js) -> Js,
  subscriptions : Js,
) -> Js =
  #| (init, update, view, subscriptions) => {
  #|   const o = { init, update, view };
  #|   if (subscriptions !== undefined) o.subscriptions = subscriptions;
  #|   return o;
  #| }

///|
extern "js" fn ffi_wrap_component_subs(f : (Js, Js) -> FixedArray[Js]) -> Js =
  #| (f) => ({ model, props }) => f(model, props)

///|
/// Shared Elm-Architecture `make` options for every typed component constructor
/// (`UiComp`, `UiEmitComp`, `component`, `emit_component`, `component`).
/// Incoming messages are unboxed from the `Unit` sentinel before reaching `update`.
pub fn[Init, Step, Upd, Msg, H, Model, Node, Props, Sub] ffi_component_make_opts(
  init : (Init) -> Step,
  update : (Upd, Msg) -> Step,
  view : (H, Model) -> Node,
  subscriptions : ((Model, Props) -> Array[Sub])?,
) -> Js {
  let subs = match subscriptions {
    Some(sfn) =>
      ffi_wrap_component_subs(fn(model : Js, props : Js) -> FixedArray[Js] {
        let arr = sfn(model.cast(), props.cast())
        FixedArray::makei(arr.length(), fn(i) { js(arr[i]) })
      })
    None => ffi_undefined()
  }
  ffi_component_make_opts_raw(
    fn(ctx) { js(init(ctx.cast())) },
    fn(ctx, msg) { js(update(ctx.cast(), ffi_unbox_msg(msg).cast())) },
    fn(h, model) { js(view(h.cast(), model.cast())) },
    subs,
  )
}

// ---- Router.Back / Router.Forward -------------------------------------------
// `Back` and `Forward` are class *values* of `@effect/ui/Router`. A `#module`
// import is emitted as `import { name as alias }` (ESM) or
// `const { name: alias } = require(...)` (CJS) and is only ever *called*, so it
// cannot bind a value, and upstream has no function export that issues them.
// A bare `require(...)` in inline JS exists only in the CJS output (`moon test`)
// and in bundles; in the ESM output that `moon build` / `moon run` produce it
// throws `ReferenceError: require is not defined` under Node and Bun.
//
// So the definitions are rebuilt here from function exports only, the way
// upstream declares them (`Command.Service()(key, { args: {}, success: Outcome })`).
// A Command resolves its handler from the Context by `key`, so these issue
// against the handlers of the upstream `Back.layer` / `Forward.layer`.
// `UiTesting/router_cmd_parity_test.mbt` compares them with the upstream classes.

///|
#module("effect/ui/Command")
extern "js" fn ffi_router_cmd_service_factory() -> Js = "Service"

///|
#module("effect/Schema")
extern "js" fn ffi_router_outcome_literals(vals : FixedArray[String]) -> Js = "Literals"

///|
extern "js" fn ffi_router_cmd_define(
  factory : Js,
  key : String,
  outcome : Js,
) -> Js =
  #| (factory, key, outcome) => factory(key, { args: {}, success: outcome })

///|
extern "js" fn ffi_router_cmd_issue(definition : Js) -> Js =
  #| (definition) => definition.make({})

///|
/// One definition per key for the whole program: each `Command.Service()` call
/// makes a new class.
let router_cmd_defs : Ref[Map[String, Js]?] = { val: None, }

///|
fn router_cmd_def(key : String) -> Js {
  let defs = match router_cmd_defs.val {
    Some(m) => m
    None => {
      let m : Map[String, Js] = Map([])
      router_cmd_defs.val = Some(m)
      m
    }
  }
  match defs.get(key) {
    Some(definition) => definition
    None => {
      let definition = ffi_router_cmd_define(
        ffi_router_cmd_service_factory(),
        key,
        ffi_router_outcome_literals(["navigated", "blocked"]),
      )
      defs[key] = definition
      definition
    }
  }
}

///|
/// The `@effect/ui/Router/Back` Command definition (`Outcome = "navigated" | "blocked"`),
/// equal to upstream `@effect/ui/Router.Back`.
///
/// - **Extension**: MoonBit JS FFI helper in `opraying/effect-ui/internal/ffi`.
pub fn ffi_router_back_def() -> Js {
  router_cmd_def("effect/ui/Router/Back")
}

///|
/// The `@effect/ui/Router/Forward` Command definition, equal to upstream `@effect/ui/Router.Forward`.
///
/// - **Extension**: MoonBit JS FFI helper in `opraying/effect-ui/internal/ffi`.
pub fn ffi_router_forward_def() -> Js {
  router_cmd_def("effect/ui/Router/Forward")
}

///|
/// Issue `@effect/ui/Router.Back` (`Back.make({})`).
///
/// - **Extension**: MoonBit JS FFI helper in `opraying/effect-ui/internal/ffi`.
pub fn ffi_router_back_make() -> Js {
  ffi_router_cmd_issue(ffi_router_back_def())
}

///|
/// Issue `@effect/ui/Router.Forward` (`Forward.make({})`).
///
/// - **Extension**: MoonBit JS FFI helper in `opraying/effect-ui/internal/ffi`.
pub fn ffi_router_forward_make() -> Js {
  ffi_router_cmd_issue(ffi_router_forward_def())
}
