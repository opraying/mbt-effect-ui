#!/usr/bin/env node
// Typed .d.ts for a MoonBit package that is used from TypeScript: a module of an
// application written in MoonBit, next to modules written in TypeScript.
//
// "moon build" writes a .d.ts next to the linked .js, but every non-primitive
// type in it is "any". This reads the package interface (pkg.generated.mbti,
// written by "moon info") and the package sources, and keeps the types:
//
//   pub fn load(path : String) -> @Effect.Effect[Settings, @Interop.Tagged[SettingsError], Files]
//   export declare function load(path: string): Effect.Effect<Settings, TaggedSettingsError, FileSystem.FileSystem>
//
//   A   primitives, FixedArray, T?, plain structs (readonly object types)
//   E   @Interop.Tagged[X]      -> the "_tag" union of the constructors of X (MoonBit values)
//       @Interop.TaggedPlain[X] -> the same union as plain objects, without the brand
//       @Effect.NoError -> never;  any other suberror -> an opaque brand
//   R   a struct of @Effect.Provided[S] fields -> the union of the services S
//       @Effect.NoEnv -> never;  a service Effect itself defines (Scope, FileSystem,
//       AtomRegistry) -> its TypeScript type;  any other service -> an opaque brand
//   @Effect.Layer, @Stream.Stream, @Schedule.Schedule, @Schema.Schema (Codec), @Effect.ManagedRuntime
//
// Nothing but the .d.ts is written, and it imports types only.
//
// Usage: gen-dts.mjs <package-dir> <out.d.ts>
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs"
import { basename, join } from "node:path"

const [pkgDir, outFile] = process.argv.slice(2)
if (!pkgDir || !outFile) {
  console.error("usage: gen-dts.mjs <package-dir> <out.d.ts>")
  process.exit(2)
}
const die = (message) => {
  console.error("gen-dts: " + message)
  process.exit(1)
}

const mbtiPath = join(pkgDir, "pkg.generated.mbti")
if (!existsSync(mbtiPath)) die(mbtiPath + " not found (run: moon info --target js)")
const mbti = readFileSync(mbtiPath, "utf8")
const pkg = readFileSync(join(pkgDir, "moon.pkg"), "utf8")
const exportsMatch = pkg.match(/"exports"\s*:\s*\[([^\]]*)\]/)
if (!exportsMatch) die("no link.js.exports in " + pkgDir + "/moon.pkg")
const exported = [...exportsMatch[1].matchAll(/"([^"]+)"/g)].map((m) => m[1])
const sources = readdirSync(pkgDir)
  .filter((f) => f.endsWith(".mbt") && !f.endsWith("_test.mbt"))
  .sort()
  .map((f) => readFileSync(join(pkgDir, f), "utf8"))
  .join("\n")

// ---- MoonBit type parser ---------------------------------------------------
// type := atom ('?')* | '(' types ')' ('->' type)?        atom := path ('[' types ']')?
function parseType(src) {
  let i = 0
  const ws = () => { while (src[i] === " " || src[i] === "\n") i++ }
  const list = (close) => {
    const out = []
    ws()
    while (src[i] !== close) {
      out.push(type())
      ws()
      if (src[i] === ",") i++
      ws()
    }
    i++
    return out
  }
  const type = () => {
    ws()
    let t
    if (src.startsWith("async ", i)) i += 6
    if (src[i] === "(") {
      i++
      const items = list(")")
      ws()
      if (src.startsWith("->", i)) {
        i += 2
        const ret = type()
        ws()
        if (src.startsWith("raise", i)) {
          i += 5
          ws()
          if (/[A-Za-z@?]/.test(src[i] ?? "")) type()
        } else if (src.startsWith("noraise", i)) i += 7
        t = { kind: "fn", params: items, ret }
      } else t = { kind: "tuple", items }
    } else {
      const m = /^[@A-Za-z_][\w./]*/.exec(src.slice(i))
      if (!m) throw new Error(`cannot parse type: ${src} at ${i}`)
      i += m[0].length
      let targs = []
      if (src[i] === "[") {
        i++
        targs = list("]")
      }
      t = { kind: "named", name: m[0], args: targs }
    }
    while (src[i] === "?") {
      i++
      t = { kind: "option", item: t }
    }
    return t
  }
  const t = type()
  return { type: t, rest: src.slice(i) }
}

function splitTop(src) {
  const out = []
  let depth = 0
  let cur = ""
  for (const ch of src) {
    if ("([{".includes(ch)) depth++
    if (")]}".includes(ch)) depth--
    if (ch === "," && depth === 0) {
      out.push(cur.trim())
      cur = ""
    } else cur += ch
  }
  if (cur.trim()) out.push(cur.trim())
  return out
}

// ---- what the package declares ---------------------------------------------
const structs = new Map() // name -> [{ name, type }] (readable fields)
for (const m of mbti.matchAll(/^pub(?:\(all\))? struct (\w+) \{\n([\s\S]*?)^\}/gm)) {
  const fields = m[2].split("\n").map((l) => l.trim()).filter((l) => l && !l.startsWith("//"))
    .map((l) => /^(?:mut )?(\w+) : (.*)$/.exec(l)).filter(Boolean)
    .map((f) => ({ name: f[1], type: parseType(f[2]).type }))
  structs.set(m[1], fields)
}
const suberrors = new Map() // name -> [{ name, fields: [{ label, type }] }]
for (const m of mbti.matchAll(/^pub(?:\(all\))? suberror (\w+) \{\n([\s\S]*?)^\}/gm)) {
  const ctors = m[2].split("\n").map((l) => l.trim()).filter(Boolean).map((l) => {
    const c = /^(\w+)(?:\((.*)\))?$/.exec(l)
    const fields = c[2] ? splitTop(c[2]).map((f) => {
      const labeled = /^(\w+)~ : (.*)$/.exec(f)
      return labeled ? { label: labeled[1], type: parseType(labeled[2]).type } : { label: undefined, type: parseType(f).type }
    }) : []
    return { name: c[1], fields }
  })
  suberrors.set(m[1], ctors)
}

// Parameter names are not in the interface: read them from the source.
function paramNames(fn) {
  const at = new RegExp(`^pub fn ${fn}\\(`, "m").exec(sources)
  if (!at) return []
  let i = at.index + at[0].length
  let depth = 1
  let body = ""
  while (i < sources.length && depth > 0) {
    const ch = sources[i++]
    if ("([".includes(ch)) depth++
    if (")]".includes(ch)) depth--
    if (depth > 0) body += ch
  }
  return splitTop(body).map((p) => /^(\w+)[~?]?\s*:/.exec(p)?.[1])
}

// ---- MoonBit -> TypeScript -------------------------------------------------
const primitives = {
  Int: "number", Int32: "number", UInt: "number", UInt32: "number", Int16: "number",
  UInt16: "number", Byte: "number", Double: "number", Float: "number", Char: "number",
  Int64: "bigint", UInt64: "bigint", String: "string", Bool: "boolean", Unit: "void",
  Bytes: "Uint8Array",
}
// "import type * as <name> from <module>", added when a type needs it.
const imports = new Map()
const use = (name, module) => {
  imports.set(name, module)
  return name
}
// Services that Effect defines: their TypeScript types are known.
const knownServices = {
  "@Effect.Scope": () => use("Scope", "effect/Scope") + ".Scope",
  "@FileSystem.FileSystem": () => use("FileSystem", "effect/FileSystem") + ".FileSystem",
  "@Path.Path": () => use("Path", "effect/Path") + ".Path",
  "@Process.ChildProcessSpawner": () => use("ChildProcessSpawner", "effect/process/ChildProcessSpawner") + ".ChildProcessSpawner",
  "@Atom.Registry": () => use("AtomRegistry", "effect/reactivity/AtomRegistry") + ".AtomRegistry",
  "@Observe.Clock": () => use("Clock", "effect/Clock") + ".Clock",
  "@Persistence.KeyValueStore": () => use("KeyValueStore", "effect/persistence/KeyValueStore") + ".KeyValueStore",
  "@Persistence.RateLimiter": () => use("RateLimiter", "effect/persistence/RateLimiter") + ".RateLimiter",
  "@Http.HttpClient": () => use("HttpClient", "effect/http/HttpClient") + ".HttpClient",
  "@Sql.SqlClient": () => use("SqlClient", "effect/sql/SqlClient") + ".SqlClient",
  "@Ai.LanguageModel": () => use("LanguageModel", "effect/ai/LanguageModel") + ".LanguageModel",
  "@Ai.EmbeddingModel": () => use("EmbeddingModel", "effect/ai/EmbeddingModel") + ".EmbeddingModel",
  "@Providers.Stdio": () => use("Stdio", "effect/Stdio") + ".Stdio",
  "@Providers.Terminal": () => use("Terminal", "effect/Terminal") + ".Terminal",
  "@Workflow.WorkflowEngine": () => use("WorkflowEngine", "effect/workflow/WorkflowEngine") + ".WorkflowEngine",
  "@EventLog.EventLog": () => use("EventLog", "effect/eventlog/EventLog") + ".EventLog",
  "@EventLog.EventJournal": () => use("EventJournal", "effect/eventlog/EventJournal") + ".EventJournal",
  "@Cluster.Sharding": () => use("Sharding", "effect/cluster/Sharding") + ".Sharding",
  "@Mcp.McpServer": () => use("McpServer", "effect/ai/McpServer") + ".McpServer",
  "@Crypto.Digest": () => use("Digest", "effect/crypto/Digest") + ".Digest",
  "@Crypto.Mac": () => use("Mac", "effect/crypto/Mac") + ".Mac",
  "@Crypto.Aead": () => use("Aead", "effect/crypto/Aead") + ".Aead",
  "@Crypto.Signature": () => use("Signature", "effect/crypto/Signature") + ".Signature",
  "@Crypto.SecureRandom": () => use("SecureRandom", "effect/crypto/SecureRandom") + ".SecureRandom",
  "@Socket.Socket": () => use("Socket", "effect/socket/Socket") + ".Socket",
  "@Socket.WebSocketConstructor": () => use("Socket", "effect/socket/Socket") + ".WebSocketConstructor",
  "@GraphQL.GraphQLClient": () => use("GraphQLClient", "effect/graphql/GraphQLClient") + ".GraphQLClient",
  "@GraphQL.GraphQLProtocol": () => use("GraphQLProtocol", "effect/graphql/GraphQLProtocol") + ".GraphQLProtocol",
}
const opaque = new Set() // MoonBit types TypeScript only passes around
const dataTypes = new Set() // plain structs, emitted as readonly object types
const tagged = new Set() // suberrors used as @Interop.Tagged[X]
const taggedPlain = new Set() // suberrors used as @Interop.TaggedPlain[X]
const short = (name) => name.replace(/^@[\w./]+\./, "")
const is = (t, qualified) => t.kind === "named" && t.name === qualified
const provided = (t) => (is(t, "@Effect.Provided") ? t.args[0] : undefined)

// The TypeScript identifier of a service (what appears in R).
function serviceId(t) {
  const known = knownServices[t.name]
  if (known) return known()
  const name = short(t.name)
  opaque.add(name)
  return name
}

// R: a bundle of proofs -> the union of the services it proves.
function env(t) {
  if (t.kind !== "named") die("an environment must be a named type, found " + JSON.stringify(t))
  if (is(t, "@Effect.NoEnv")) return "never"
  if (is(t, "@Effect.ScopeOnly")) return knownServices["@Effect.Scope"]()
  const single = provided(t)
  if (single) return serviceId(single)
  const fields = structs.get(t.name)
  if (!fields || fields.length === 0 || !fields.every((f) => provided(f.type))) {
    die("the environment " + t.name + " is not a pub struct of this package whose fields are all @Effect.Provided[S]")
  }
  return [...new Set(fields.map((f) => serviceId(provided(f.type))))].join(" | ")
}

function error(t) {
  if (is(t, "@Effect.NoError")) return "never"
  if (is(t, "@Interop.JsError") || is(t, "Error")) return "unknown"
  if (is(t, "@Interop.Tagged") || is(t, "@Interop.TaggedPlain")) {
    const name = short(t.args[0].name)
    if (!suberrors.has(name)) die(t.name + "[" + name + "]: " + name + " is not a pub suberror of this package")
    if (is(t, "@Interop.TaggedPlain")) {
      taggedPlain.add(name)
      return "Plain" + name
    }
    tagged.add(name)
    opaque.add(name)
    return "Tagged" + name
  }
  return ts(t)
}

function ts(t) {
  switch (t.kind) {
    case "fn":
      return "(" + t.params.map((p, n) => "_" + n + ": " + ts(p)).join(", ") + ") => " + ts(t.ret)
    case "tuple":
      return "{ " + t.items.map((p, n) => "readonly _" + n + ": " + ts(p)).join("; ") + " }"
    case "option": {
      // "T?" is "T | undefined" only if T is not boxed by MoonBit.
      const inner = ts(t.item)
      const boxed = t.item.kind === "option" || (t.item.kind === "named" && ["Double", "Float", "Unit", "Int64", "UInt64"].includes(t.item.name))
      if (boxed) die(JSON.stringify(t.item.name ?? "T?") + "? is a boxed option in JavaScript and cannot be exported")
      return inner + " | undefined"
    }
    case "named": {
      const args = t.args
      switch (t.name) {
        case "@Effect.Effect":
          return use("Effect", "effect/Effect") + ".Effect<" + ts(args[0]) + ", " + error(args[1]) + ", " + env(args[2]) + ">"
        case "@Effect.Layer":
          return use("Layer", "effect/Layer") + ".Layer<" + env(args[0]) + ", " + error(args[1]) + ", " + env(args[2]) + ">"
        case "@Stream.Stream":
          return use("Stream", "effect/Stream") + ".Stream<" + ts(args[0]) + ", " + error(args[1]) + ", " + env(args[2]) + ">"
        case "@Stream.Sink":
          return use("Sink", "effect/Sink") + ".Sink<" + ts(args[0]) + ", " + ts(args[1]) + ", unknown, " + error(args[2]) + ", " + env(args[3]) + ">"
        case "@Atom.Atom":
          return is(args[1], "@Atom.ReadOnly")
            ? use("Atom", "effect/reactivity/Atom") + ".Atom<" + ts(args[0]) + ">"
            : use("Atom", "effect/reactivity/Atom") + ".Writable<" + ts(args[0]) + ", " + ts(args[1]) + ">"
        case "@Config.Config":
          return use("Config", "effect/Config") + ".Config<" + ts(args[0]) + ">"
        case "@Providers.Redacted":
          return use("Redacted", "effect/Redacted") + ".Redacted<" + ts(args[0]) + ">"
        case "@Schedule.Schedule":
          return use("Schedule", "effect/Schedule") + ".Schedule<" + ts(args[0]) + ", " + ts(args[1]) + ", " + error(args[2]) + ", " + env(args[3]) + ">"
        case "@Schema.Schema":
          return use("Schema", "effect/Schema") + ".Codec<" + ts(args[0]) + ", " + ts(args[1]) + ">"
        case "@Schema.SchemaWith":
          return use("Schema", "effect/Schema") + ".Codec<" + ts(args[0]) + ", " + ts(args[1]) + ", " + env(args[2]) + ", " + env(args[3]) + ">"
        case "@Effect.ManagedRuntime":
          return use("ManagedRuntime", "effect/ManagedRuntime") + ".ManagedRuntime<" + env(args[0]) + ", " + error(args[1]) + ">"
        case "@Effect.Duration":
        case "@Schedule.Duration":
          return use("Duration", "effect/Duration") + ".Duration"
        case "Json":
          return "unknown"
        case "@Interop.Tagged":
        case "@Interop.TaggedPlain":
          return error(t)
        case "@Interop.JsError":
        case "@Effect.Defect":
        case "@Schema.Unknown":
        case "@Schema.Wire":
          return "unknown"
      }
      if (knownServices[t.name]) return knownServices[t.name]()
      const name = short(t.name)
      if (name === "FixedArray") return "Array<" + ts(args[0]) + ">"
      if (name === "Array" && !t.name.startsWith("@")) die("Array[T] is a { buf, len } object in JavaScript: export FixedArray[T]")
      if (primitives[name] && args.length === 0) return primitives[name]
      const fields = t.name.startsWith("@") ? undefined : structs.get(name)
      if (fields && fields.length > 0 && !fields.some((f) => provided(f.type)) && args.length === 0) {
        dataTypes.add(name)
        return name
      }
      // Everything else (also a type of another MoonBit package) is passed around, not read.
      opaque.add(name)
      return args.length ? name + "<" + args.map((x) => ts(x)).join(", ") + ">" : name
    }
  }
}

// ---- exported functions ------------------------------------------------------
const fns = []
for (const name of exported) {
  const m = mbti.match(new RegExp(`^pub (async )?fn(\\[[^\\]]*\\])? ${name}\\((.*)\\) -> (.*)$`, "m"))
  if (!m) die(`export "${name}" is not a pub fn of ${pkgDir}`)
  if (m[1] || m[2]) die(`export "${name}" is async or generic; export a monomorphic function that returns an Effect`)
  const names = paramNames(name)
  const params = splitTop(m[3]).map((p, n) => ({
    name: names[n] ?? /^(\w+)[~?] : /.exec(p)?.[1] ?? `_${n}`,
    type: parseType(p.replace(/^\w+[~?]? : /, "")).type,
  }))
  const parsed = parseType(m[4])
  fns.push({ name, params, ret: parsed.type, raises: /^\s*raise/.test(parsed.rest) })
}

const body = fns.map((f) => {
  const ret = ts(f.ret)
  // A raising MoonBit function returns a tagged result object, not a throw.
  const out = f.raises ? `MoonBitResult<${ret}>` : ret
  return `export declare function ${f.name}(${f.params.map((p) => `${p.name}: ${ts(p.type)}`).join(", ")}): ${out}`
})

// ---- tagged errors: the union, checked against the TaggedError impl -----------
// Names that @Interop.tagged refuses at run time (a getter-only `_0` on the prototype
// breaks the constructor, `then` makes a thenable, ...).
const reservedLabel = /^(_\d+|\$tag|_tag|toJSON|constructor|__proto__|then|toString|valueOf)$/

function taggedMembers(name) {
  const ctors = suberrors.get(name)
  const impl = new RegExp(`impl @Interop\\.TaggedError for ${name} with (?:fn )?error_tag\\([^)]*\\) \\{([\\s\\S]*?)\\n\\}`).exec(sources)
  if (!impl) die(`${name}: cannot find \`impl @Effect.TaggedError for ${name} with error_tag\` in the package sources`)
  return ctors.map((c) => {
    if (c.fields.some((f) => f.label === undefined)) die(`${name}::${c.name}: label the payload (${c.name}(id~ : Int)); the labels are the TypeScript field names`)
    for (const f of c.fields) if (reservedLabel.test(f.label)) die(`${name}::${c.name}: the label "${f.label}" is reserved (it would break the tagged value in JavaScript); rename it`)
    const arm = new RegExp(`\\b${c.name}\\b(?:\\([^)]*\\))?\\s*=>\\s*@Interop\\.ErrorTag::new\\(\\s*"([^"]*)"\\s*(?:,\\s*fields=\\[([^\\]]*)\\]\\s*,?\\s*)?\\)`).exec(impl[1])
    if (!arm) die(`${name}::${c.name}: no \`${c.name}(...) => @Interop.ErrorTag::new("${c.name}", fields=[...])\` arm in its TaggedError impl`)
    const fields = arm[2] ? [...arm[2].matchAll(/"([^"]*)"/g)].map((x) => x[1]) : []
    const labels = c.fields.map((f) => f.label)
    if (arm[1] !== c.name || fields.join(",") !== labels.join(",")) {
      die(`${name}::${c.name}: its TaggedError arm says "${arm[1]}" [${fields}], the declaration is "${c.name}" [${labels}]`)
    }
    return `{ ${[`readonly _tag: "${c.name}"`, ...c.fields.map((f) => `readonly ${f.label}: ${ts(f.type)}`)].join("; ")} }`
  })
}
const plainDecls = [...new Set([...tagged, ...taggedPlain])].sort().map((name) =>
  `/** \`${name}\` as plain data: what \`@Interop.tagged_plain\` fails with and what \`toJSON()\` of a tagged error returns. */\nexport type Plain${name} =\n${taggedMembers(name).map((m) => "  | " + m).join("\n")}`
)
const taggedDecls = [...tagged].sort().map((name) =>
  `/**\n * \`${name}\` after \`@Interop.tagged\`: the same MoonBit value, readable by \`_tag\`.\n * \`_tag\` and the fields live on the prototype: use \`toJSON()\` to spread or compare.\n */\nexport type Tagged${name} =\n${taggedMembers(name).map((m) => `  | (${name} & ${m} & { toJSON(): Extract<Plain${name}, { readonly _tag: ${/_tag: ("[^"]*")/.exec(m)[1]} }> })`).join("\n")}`
)

const dataDecls = []
const emitted = new Set()
for (let grew = true; grew;) {
  grew = false
  for (const name of [...dataTypes].sort()) {
    if (emitted.has(name)) continue
    emitted.add(name)
    grew = true
    dataDecls.push("/** MoonBit struct " + "\x60" + name + "\x60" + ": plain data. */\nexport interface " + name + " { " + structs.get(name).map((f) => "readonly " + f.name + ": " + ts(f.type)).join("; ") + " }")
  }
}

const brands = [...opaque].filter((n) => !dataTypes.has(n)).sort().map((n) =>
  "/** MoonBit " + "\x60" + n + "\x60" + ": opaque in TypeScript, pass it back to the exports. */\nexport interface " + n + " { readonly [brand]: \"" + n + "\" }"
)

const out = [
  "// Generated by scripts/gen-dts.mjs from " + basename(pkgDir) + "/pkg.generated.mbti. Do not edit.",
  [...imports].sort().map(([name, module]) => "import type * as " + name + " from \"" + module + "\"").join("\n"),
  brands.length ? "declare const brand: unique symbol" : "",
  fns.some((f) => f.raises) ? "export type MoonBitResult<T> = { readonly $tag: 1; readonly _0: T } | { readonly $tag: 0; readonly _0: unknown }" : "",
  ...dataDecls,
  ...brands,
  ...plainDecls,
  ...taggedDecls,
  ...body,
].filter(Boolean).join("\n\n") + "\n"
writeFileSync(outFile, out)
console.log("gen-dts: " + outFile + " (" + fns.length + " exports)")
