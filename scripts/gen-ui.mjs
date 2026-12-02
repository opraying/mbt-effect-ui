#!/usr/bin/env node
// Semantic MoonBit binding generator for `@effect/ui*` (`Effect-TS/ui`).
// Effect/Schema/Layer types resolve through `opraying/effect` (`scripts/effect-manifest.mjs`).
// Package layout is `scripts/ui-manifest.mjs`.
//
// Features:
//  - Hand-written overlay precedence: never emits symbols already defined in
//    non-generated `.mbt` files of the package.
//  - Zero `@ffi.Js` in public signatures: unmapped handles become package-local
//    `#external pub type` wrappers.
//  - Sound JS ABI marshaling (Phase 9A–9D):
//    * ArrayView[T] at outermost parameter positions (single-alloc FixedArray materialization)
//    * Array[T] returns converted via Array::from_fixed_array / Array::makei everywhere (sync, Effect, Stream, Sink, Map, Option, Result, Tuple)
//    * Bool?, Double?, #external?, T? and T | null marshaled via nullish checks (never raw in extern "js")
//    * Int64 inputs normalized via ffi_i64_out, UInt via ffi_u32_out, Int32 returns via ffi_to_int32
//    * JS Date <-> @Data.Utc via ffi_date_from_utc / ffi_utc_from_date; URL via ffi_url_from_string / ffi_url_to_string
//    * @effect/* lazy Stream/Sink via ffi_stream_unwrap / ffi_sink_unwrap
//    * Context.Reference -> UpstreamReference + generated defaults / override-or-none; value services -> newtypes with 0 prototype methods
//    * Sound E channel via ERROR_DECODER_REGISTRY, UpstreamError, and Error union decoders
//    * Curated shared enums + named-alias auto enums; symmetric Double default + module-keyed INT32_PARAM_TABLE
//    * Opus 4-rule pickPubSymbol + `self` receiver + deduplicated `ffi_opts_*` builders
//
// Usage:
//   node scripts/gen-ui.mjs [--pkg Name]... [--check] [--dry-run] [--list-disqualified-from-json]
import { spawnSync } from "node:child_process"
import { createHash } from "node:crypto"
import { existsSync, lstatSync, mkdirSync, readdirSync, readFileSync, readlinkSync, symlinkSync, unlinkSync, writeFileSync } from "node:fs"
import { dirname, join, relative, resolve } from "node:path"
import { fileURLToPath } from "node:url"
import {
  isAllowedExternParam,
  isAllowedExternReturn,
  isDirectFfiType as abiIsDirectFfiType,
  marshalArrayViewIn,
  marshalDateFromUtc,
  marshalEffectOptionIn,
  marshalEffectResultIn,
  marshalInt64In,
  marshalMapIn,
  marshalOptIn,
  marshalTuple2In,
  marshalUIntIn,
  marshalUrlFromString,
  unmarshalArrayOut,
  unmarshalBoolOut,
  unmarshalEffectOptionOut,
  unmarshalEffectResultOut,
  unmarshalInt32Out,
  unmarshalMapOut,
  unmarshalOptBoolOut,
  unmarshalOptOut,
  unmarshalTuple2Out,
  unmarshalUInt32Out,
  unmarshalUrlToString,
  unmarshalUtcFromDate,
} from "./abi.mjs"
import {
  ALL_MBT_PACKAGES,
  AT_EFFECT_PACKAGES,
  CURATED_ENUM_ALIASES,
  CURATED_ENUM_UNIONS,
  DRIVER_PROVIDED_SERVICES,
  EFFECT_MODULE_MAP,
  ERROR_DECODER_REGISTRY,
  INT32_PARAM_TABLE,
  INT32_RETURN_FIELD_TABLE,
  INT32_RETURN_INDEX_FNS,
  KNOWN_MBT_SERVICES,
  KNOWN_MBT_TYPES,
  RENAMED_UPSTREAM,
  SUPPRESSED_UPSTREAM,
  resolveExpandedEffectPkg,
  resolveUpstreamTarget,
} from "./effect-manifest.mjs"
import { UI_NPM_PACKAGES, UI_PACKAGE_NAMES, UI_PACKAGES, resolveUiPkg } from "./ui-manifest.mjs"
import { loadTsrsIR } from "./tsrs-ir.mjs"

const { Command: _omitProcessCommand, ...BASE_KNOWN_MBT_TYPES } = KNOWN_MBT_TYPES
const { Path: _omitEffectPath, ...UI_KNOWN_MBT_SERVICES } = KNOWN_MBT_SERVICES
const UI_INT32_PARAM_TABLE = new Set([
  ...INT32_PARAM_TABLE,
  "MessageLog.makeEncoded.maxEntryBytes",
  "MessageLog.makeEncoder.maxEntryBytes",
  "MessageLog.makeMemory.size",
  "MessageLog.memory.size",
  "MessageLog.socket.buffer",
  "MessageLog.socket.maxEntryBytes",
  "Story.check.runs",
  "Story.check.concurrency",
  "Story.check.size",
  "Story.check.maxDiscards",
  "Story.check.maxShrinks",
  "TestHost.layer.budget",
  "TestHost.layer.logSize",
  "HtmlLocator.getByRole.level",
  "HtmlLocator.queryAllByRole.level",
  "HtmlLocator.role.level",
  "Ssr.ssr.logSize",
  "DevTools.layer.size",
  "DevToolsHeadless.layer.size",
  "DevToolsServer.layer.port",
  "DevToolsServer.layer.size",
  "DevToolsServer.layer.keep",
  "DevToolsServer.url.port",
  "Inspector.make.size",
  "Typeahead.waitReset.delay",
])

const UI_KNOWN_MBT_TYPES = {
  ...BASE_KNOWN_MBT_TYPES,
  Document: { pkg: "UiHtml", local: "DomDocument", type: "@UiHtml.DomDocument", excludePkgs: ["Ui", "UiTesting"] },
  HTMLElement: { pkg: "UiHtml", local: "DomElement", type: "@UiHtml.DomElement", excludePkgs: ["Ui", "UiTesting"] },
  HTMLInputElement: { pkg: "UiHtml", local: "DomElement", type: "@UiHtml.DomElement", excludePkgs: ["Ui", "UiTesting"] },
  HTMLTextAreaElement: { pkg: "UiHtml", local: "DomElement", type: "@UiHtml.DomElement", excludePkgs: ["Ui", "UiTesting"] },
  HTMLCanvasElement: { pkg: "UiHtml", local: "DomElement", type: "@UiHtml.DomElement", excludePkgs: ["Ui", "UiTesting"] },
  HTMLImageElement: { pkg: "UiHtml", local: "DomElement", type: "@UiHtml.DomElement", excludePkgs: ["Ui", "UiTesting"] },
  Window: { pkg: "UiHtml", local: "DomWindow", type: "@UiHtml.DomWindow", excludePkgs: ["Ui", "UiTesting"] },
  Blob: { pkg: "UiHtml", local: "WebBlob", type: "@UiHtml.WebBlob", excludePkgs: ["Ui", "UiTesting"] },
  File: { pkg: "UiHtml", local: "WebFile", type: "@UiHtml.WebFile", excludePkgs: ["Ui", "UiTesting"] },
  CanvasRenderingContext2D: { pkg: "UiHtml", local: "Canvas2D", type: "@UiHtml.Canvas2D", excludePkgs: ["Ui", "UiTesting"] },
}

// Non-generic type aliases declared in the upstream `.d.mts` files (`type ThreadError = A | B`).
// Type-only exports are not in the IR, so an error channel naming such an alias would otherwise
// degrade to `UpstreamError`; classifyTsError expands it into its members. Names declared with
// conflicting bodies in different files are dropped (ambiguous).
const DTS_SCHEMA_UNIONS = new Map()
// `Data.TaggedError` classes declared only in `.d.mts` (effect-cf and non-schema upstream errors):
// name -> { tag, encoded: "{ readonly _tag: \"T\"; fields }", spec }.
const DTS_TAGGED_CLASSES = new Map()
const UPSTREAM_TYPE_ALIASES = (() => {
  const found = new Map()
  const visit = (dir) => {
    let entries
    try { entries = readdirSync(dir, { withFileTypes: true }) } catch { return }
    for (const e of entries) {
      const p = join(dir, e.name)
      if (e.isDirectory()) { if (e.name !== "node_modules" && e.name !== "src") visit(p) }
      else if (e.name.endsWith(".d.mts") || e.name.endsWith(".d.ts")) {
        const text = readFileSync(p, "utf8")
        // `declare const HostFailure: Schema.Union<readonly [typeof A, typeof B]>` (often not exported).
        for (const m of text.matchAll(/^(?:export\s+)?declare\s+const\s+([A-Z][A-Za-z0-9_]*)\s*:\s*Schema\.Union<readonly \[([^\]]+)\]>;/gm)) {
          const members = [...m[2].matchAll(/typeof\s+(?:\w+\.)*([A-Z]\w*)/g)].map((x) => x[1])
          if (members.length > 0) DTS_SCHEMA_UNIONS.set(m[1], members)
        }
        for (const m of text.matchAll(/^declare const ([A-Z]\w*)_base: new <A extends Record<string, any> = \{\}>[^\n]*\{\n\s*readonly _tag: "([A-Za-z0-9_]+)";\n\}[^\n]*;(?:\s|\/\*[\s\S]*?\*\/)*(?:export\s+)?declare class \1 extends \1_base(?:<\{([\s\S]*?)\}>)?/gm)) {
          if (DTS_TAGGED_CLASSES.has(m[1])) continue
          const rel = p.split(join("node_modules", ""))[1] ?? p
          const spec = rel.replace(/^[\\/]+/, "").replace(/\/dist\//, "/").replace(/\.d\.mts$|\.d\.ts$/, "").replace(/\\/g, "/")
          DTS_TAGGED_CLASSES.set(m[1], { tag: m[2], encoded: `{ readonly _tag: "${m[2]}"; ${(m[3] ?? "").replace(/\s+/g, " ").trim()} }`, spec })
        }
        for (const m of text.matchAll(/^(?:export\s+)?(?:declare\s+)?type\s+([A-Z][A-Za-z0-9_]*)\s*=\s*([^;]+);/gm)) {
          const body = m[2].replace(/\s+/g, " ").trim()
          if (!found.has(m[1])) found.set(m[1], new Set())
          found.get(m[1]).add(body)
        }
      }
    }
  }
  for (const npmPkg of UI_NPM_PACKAGES) visit(join("node_modules", npmPkg, "dist"))
  const out = new Map()
  for (const [name, bodies] of found) if (bodies.size === 1) out.set(name, [...bodies][0])
  return out
})()

// `_tag`s of exported schema constants whose encoded form is a union of tagged structs
// (`const HostFailure = Schema.Union([A, B])`), so `typeof HostFailure.Type` in an error channel
// expands to `A | B`. Filled from the IR by the driver before packages are generated.
const SCHEMA_UNION_TAGS = new Map()

function indexSchemaUnionTags(ir) {
  for (const mod of Object.values(ir.modules ?? {})) {
    for (const e of mod?.exports ?? []) {
      if (e.kind !== "schema" || typeof e.encoded !== "string" || SCHEMA_UNION_TAGS.has(e.name)) continue
      const tags = [...e.encoded.matchAll(/readonly _tag: "([A-Za-z0-9_]+)"/g)].map((m) => m[1])
      if (tags.length > 1 && /\}\s*\|\s*\{/.test(e.encoded)) SCHEMA_UNION_TAGS.set(e.name, [...new Set(tags)])
    }
  }
}

// One expansion step for an error-channel member: a non-generic alias body, or the tags of a
// `typeof Union.Type` schema union. null when the member is not expandable.
function expandErrorMember(item) {
  const mUnion = /^typeof\s+(?:[A-Za-z_]\w*\.)*([A-Za-z_]\w*)\.Type$/.exec(item)
  if (mUnion) return SCHEMA_UNION_TAGS.get(mUnion[1]) ?? DTS_SCHEMA_UNIONS.get(mUnion[1]) ?? null
  const aliasName = /^(?:[A-Za-z_]\w*\.)*([A-Z]\w*)$/.exec(item)?.[1]
  if (!aliasName || Object.hasOwn(ERROR_DECODER_REGISTRY, aliasName) || !UPSTREAM_TYPE_ALIASES.has(aliasName)) return null
  const body = UPSTREAM_TYPE_ALIASES.get(aliasName)
  if (new RegExp(`\\b${aliasName}\\b`).test(body)) return null
  return splitTop(body, "|").map((s) => s.trim())
}

const argv = process.argv.slice(2)
const checkMode = argv.includes("--check")
const dryRun = argv.includes("--dry-run")
const listDisqualifiedFromJson = argv.includes("--list-disqualified-from-json")
const requestedPkgs = []
for (let i = 0; i < argv.length; i++) {
  if (argv[i] === "--pkg" && argv[i + 1]) requestedPkgs.push(argv[++i])
}

const RESERVED_IDENT = new Set([
  "type", "match", "loop", "fn", "let", "mut", "if", "else", "for", "while",
  "in", "is", "as", "pub", "priv", "enum", "struct", "trait", "impl", "with",
  "raise", "try", "catch", "async", "test", "const", "return", "break",
  "continue", "guard", "defer", "self", "local", "resume", "declare",
  "extern", "module", "method", "open", "sealed", "abstract", "derive",
  "noraise", "using", "include", "namespace",
  // MoonBit future-reserved / JS reserved identifiers ([0035])
  "ref", "use", "where", "import", "export", "default", "class", "interface",
  "void", "null", "undefined", "typeof", "instanceof", "new", "delete",
  "yield", "await", "static", "super", "this", "true", "false", "do",
  "switch", "case", "finally", "throw", "var", "function", "package",
  "implements", "protected", "public", "private", "alias", "typealias",
  "traitalias", "fnalias", "suberror", "view", "bench", "main", "init",
  "isnot", "not", "and", "or", "xor", "lsl", "lsr", "asr", "land", "lor",
  "lxor", "shl", "shr", "final", "unsafe", "mod", "throws", "extends",
  "virtual", "override", "synchronized", "volatile", "transient", "debugger",
  "native", "become", "box", "macro", "dyn", "move", "operator",
  "constructor", "assert",
  // MoonBit prelude builtins and future reserved words used/disallowed in code
  "ignore", "lazy", "opaque", "rec", "inline", "readonly",
])

const RESERVED_TYPE_NAMES = new Set([
  "Option", "Result", "Array", "FixedArray", "ReadonlyArray", "Map", "Set",
  "String", "Bytes", "Bool", "Boolean", "Byte", "Char", "Int", "Int16",
  "Int32", "Int64", "UInt", "UInt16", "UInt64", "Float", "Double", "BigInt",
  "Unit", "Error", "Failure", "Self", "Any", "Never", "Unknown", "Object",
  "Function", "Symbol", "Json", "Ref", "Iter", "Iter2", "StringView",
  "BytesView", "ArrayView", "E", "R", "D", "D2", "D3",
  ...ALL_MBT_PACKAGES,
  ...UI_PACKAGE_NAMES,
])

const RESERVED_ENUM_CTORS = new Set([
  "None", "Some", "Ok", "Err", "True", "False", "Self", "Error",
])

const NON_SPECIALIZABLE_CONSTRAINTS = new Set([
  "any", "unknown", "object", "never", "void",
  "Any", "Top", "Constraint", "Fields", "SuccessConstraint",
  "LiteralValue", "Algorithm", "PathInput", "FailureMode",
  "ValueSchema", "PayloadSchema", "ProtocolAdapter", "Input",
])

// Strict DAG layering across existing core packages so generated cross-package
// service/type references never introduce circular dependencies.
// Phase 9B: Atom moved to layer 3 (above Stream at layer 2; verified nothing <= 3 imports Atom).
const PKG_LAYER = {
  Effect: 0,
  Schedule: 1, State: 1, Socket: 1, Interop: 1,
  Stream: 2,
  Schema: 3, FileSystem: 3, Async: 3, Atom: 3,
  Data: 4, Path: 4, Process: 4, Encoding: 4, Config: 4,
  Persistence: 5, Http: 5, Sql: 5, Workflow: 5, EventLog: 5, Providers: 5,
  Observe: 6, Rpc: 6, HttpApi: 6, Ai: 6, GraphQL: 6,
  Mcp: 7, Cluster: 7, Cli: 7, Crypto: 7, Testing: 7,
  Chat: 8, Net: 8, Workers: 8, Jose: 8, DevTools: 8,
  Ui: 10,
  UiTesting: 11,
  UiHtml: 11,
  UiHtmlTesting: 12,
  UiKit: 12,
  UiOpenTui: 12,
  UiOpenTuiTesting: 13,
  UiDevTools: 13,
  UiNative: 12,
  UiNativeKit: 13,
  UiNativeTesting: 13,
}
const canDependOn = (fromPkg, toPkg) =>
  fromPkg !== toPkg && (PKG_LAYER[toPkg] ?? 0) < (PKG_LAYER[fromPkg] ?? 9)

export const snake = (s) =>
  s
    .replace(/([A-Z]+)([A-Z][a-z])/g, "$1_$2")
    .replace(/([a-z0-9])([A-Z])/g, "$1_$2")
    .replace(/[^A-Za-z0-9_]/g, "_")
    .replace(/_+/g, "_")
    .replace(/^_|_$/g, "")
    .toLowerCase()

export const ident = (s) => {
  let out = snake(s)
  if (!out) out = "arg"
  if (/^\d/.test(out)) out = "p_" + out
  return RESERVED_IDENT.has(out) ? out + "_" : out
}

export const pascal = (s) => {
  const cleaned = s.replace(/[^A-Za-z0-9_]/g, " ")
  const p = cleaned
    .split(/[\s_]+/)
    .filter(Boolean)
    .map((w) => w[0].toUpperCase() + w.slice(1))
    .join("")
  return /^[A-Z]/.test(p) ? p : "T" + p
}

const EXTERNAL_GENERATED_FILES = new Set([
  "schemas.generated.mbt",
  "services.generated.mbt",
])

export function scanHandWrittenOverlay(pkgDir) {
  const types = new Set()
  const genericTypes = new Set()
  const externalTypes = new Set()
  const nonExternalTypes = new Set()
  const suberrors = new Set()
  const fns = new Set()
  const allTopFns = new Set()
  const traits = new Set()
  const upstreamRefs = new Set()
  const constructedTypes = new Set()
  if (!existsSync(pkgDir)) {
    return { types, genericTypes, externalTypes, nonExternalTypes, suberrors, fns, allTopFns, traits, upstreamRefs, constructedTypes }
  }
  for (const f of readdirSync(pkgDir)) {
    if (!f.endsWith(".mbt") || f.endsWith("_test.mbt")) continue
    if (f.endsWith(".generated.mbt") && !EXTERNAL_GENERATED_FILES.has(f)) continue
    const src = readFileSync(join(pkgDir, f), "utf8")
    for (const m of src.matchAll(/^pub(?:\(all\))?\s+(?:type|struct|enum|suberror|typealias)\s+(\w+)(\s*\[)?/gm)) {
      types.add(m[1])
      if (m[2]) genericTypes.add(m[1])
    }
    for (const m of src.matchAll(/^pub(?:\(all\))?\s+(?:struct|enum|suberror)\s+(\w+)/gm)) {
      nonExternalTypes.add(m[1])
    }
    for (const m of src.matchAll(/^#external\s*\n\s*pub(?:\([^)]*\))?\s+type\s+(\w+)(\s*\[)?/gm)) {
      if (!m[2]) externalTypes.add(m[1])
    }
    for (const m of src.matchAll(/^pub(?:\(all\))?\s+suberror\s+(\w+)/gm)) {
      suberrors.add(m[1])
    }
    for (const m of src.matchAll(/^pub(?:\(open\))?\s+trait\s+(\w+)/gm)) {
      traits.add(m[1])
    }
    for (const m of src.matchAll(/^pub\s+(?:async\s+)?fn(?:\[[^\]]*\])?\s+(?:(\w+)::)?(\w+)\s*\(/gm)) {
      fns.add(m[1] ? `${m[1]}::${m[2]}` : m[2])
    }
    for (const m of src.matchAll(/^pub\s+(?:async\s+)?fn(?:\[[^\]]*\])?\s+(?:(\w+)::)?(\w+)\s*\([\s\S]*?\)\s*->\s*([^\n{=]+)/gm)) {
      const ret = m[3] ?? ""
      for (const id of ret.match(/\b[A-Z][A-Za-z0-9_]*\b/g) ?? []) {
        constructedTypes.add(id)
      }
      if (m[1] && /^(?:from_|make|new|default|of|create|build)/.test(m[2])) {
        constructedTypes.add(m[1])
      }
    }
    for (const m of src.matchAll(/^(?:pub\s+)?(?:async\s+)?(?:extern\s+"js"\s+)?fn(?:\[[^\]]*\])?\s+(\w+)\s*\(/gm)) {
      allTopFns.add(m[1])
    }
    // `curated.mbt` provides higher-level typed wrappers that delegate to generated fns;
    // do not suppress codegen for upstream exports referenced there.
    if (f !== "curated.mbt") {
      for (const m of src.matchAll(/^\/\/\/\s*-\s*\*\*Upstream\*\*:\s*`([^`]+)`/gm)) {
        upstreamRefs.add(m[1].trim())
      }
      for (const m of src.matchAll(/^#module\("([^"]+)"\)\s*\n(?:extern\s+"js"\s+fn\s+\w+\([^)]*\)\s*->\s*[^\n=]+=\s*"([^"]+)")/gm)) {
        upstreamRefs.add(`${m[1]}.${m[2]}`)
      }
    }
  }
  return { types, genericTypes, externalTypes, nonExternalTypes, suberrors, fns, allTopFns, traits, upstreamRefs, constructedTypes }
}

function splitTop(str, sep = ",") {
  const out = []
  let depth = 0
  let inStr = false
  let cur = ""
  for (let i = 0; i < str.length; i++) {
    const ch = str[i]
    if (ch === '"' && str[i - 1] !== "\\") {
      inStr = !inStr
      cur += ch
      continue
    }
    if (!inStr) {
      if ("(<[{".includes(ch)) depth++
      else if (ch === ">" && str[i - 1] === "=") {
        // Skip `>` in arrow `=>` so it never corrupts bracket depth!
      } else if (")>]}".includes(ch)) depth = Math.max(0, depth - 1)
    }
    if (!inStr && ch === sep && depth === 0) {
      out.push(cur.trim())
      cur = ""
    } else cur += ch
  }
  if (cur.trim()) out.push(cur.trim())
  return out
}

function unwrapOuterType(tStr) {
  let s = (tStr ?? "").trim()
  while (s.startsWith("(") && s.endsWith(")")) {
    let d = 0
    let wrapped = true
    for (let i = 0; i < s.length - 1; i++) {
      if (s[i] === "(") d++
      else if (s[i] === ")") d--
      if (d === 0) {
        wrapped = false
        break
      }
    }
    if (!wrapped) break
    s = s.slice(1, -1).trim()
  }
  return s
}

// Phase 9A/9B (B3 + B9): strip `undefined` and `null` from ANY union (`nonNullish.length >= 1`)
function parseNullishUnion(tStr, extraNullable = false) {
  const parts = splitTop(tStr ?? "", "|")
  const hasUndefined = parts.includes("undefined")
  const hasNull = parts.includes("null") || Boolean(extraNullable)
  const nonNullish = parts.filter((p) => p !== "undefined" && p !== "null")
  if (nonNullish.length >= 1 && (hasUndefined || hasNull)) {
    return {
      optional: true,
      hasUndefined,
      hasNull,
      inner: unwrapOuterType(nonNullish.join(" | ")),
    }
  }
  return {
    optional: false,
    hasUndefined: false,
    hasNull: false,
    inner: unwrapOuterType(tStr ?? ""),
  }
}

function cleanTypeName(raw) {
  const noArgs = raw.replace(/<[\s\S]*>$/, "").trim()
  const parts = noArgs.split(".")
  const tail = parts[parts.length - 1]
  if (!/^[A-Za-z_]\w*$/.test(tail) || tail.length <= 1) return undefined
  const p = pascal(tail)
  return p.length > 1 ? p : undefined
}

function canonicalUnionKey(parts) {
  return [...new Set(parts.map((p) => unwrapOuterType(p.trim())))].sort().join("|")
}

function shortHash(str) {
  return createHash("sha256").update(str).digest("hex").slice(0, 8)
}

function literalToEnumCtor(lit) {
  const raw = lit.slice(1, -1)
  if (!raw) return "Empty"
  let ctor = pascal(raw)
  if (!/^[A-Z]/.test(ctor)) ctor = "V" + ctor
  if (RESERVED_ENUM_CTORS.has(ctor)) ctor += "_"
  return ctor
}

function isStringLiteral(s) {
  return s.length >= 2 && s.startsWith('"') && s.endsWith('"')
}

// ---------------------------------------------------------------------------
// Upstream `Schema.TaggedErrorClass` failures as MoonBit `suberror`s.
//
// An error schema whose encoded form is a single `{ readonly _tag: "T"; ... }` record and that
// appears in some error channel becomes `pub(all) suberror T { T(field~ : …, message~, raw~) }`
// with `T::from_raw`, registered in ERROR_DECODER_REGISTRY so effects whose error channel is
// that error (or a union of such errors) decode into it instead of an untyped `UpstreamError`.
// Primitive fields (string / number / boolean, optional or literal-union) are constructor
// fields; anything structured stays reachable through `raw.get(key)`.

function splitTopFields(src) {
  const out = []
  let depth = 0
  let inStr = null
  let cur = ""
  for (const ch of src) {
    if (inStr) {
      cur += ch
      if (ch === inStr) inStr = null
      continue
    }
    if (ch === '"' || ch === "'") inStr = ch
    if ("{[(<".includes(ch)) depth++
    if ("}])>".includes(ch)) depth--
    if (ch === ";" && depth === 0) {
      out.push(cur.trim())
      cur = ""
      continue
    }
    cur += ch
  }
  if (cur.trim()) out.push(cur.trim())
  return out
}

function domainErrorFields(encoded) {
  const inner = encoded.trim().slice(1, -1)
  const fields = []
  for (const f of splitTopFields(inner)) {
    const m = /^readonly\s+(\w+)(\??)\s*:\s*([\s\S]+)$/.exec(f)
    if (!m || m[1] === "_tag") continue
    const optional = m[2] === "?" || /\|\s*undefined$/.test(m[3])
    const ty = m[3].replace(/\s*\|\s*undefined$/, "").trim()
    let kind
    if (ty === "string" || /^"[^"]*"(\s*\|\s*"[^"]*")*$/.test(ty)) kind = "String"
    else if (ty === "number") kind = "Double"
    else if (ty === "boolean") kind = "Bool"
    else continue
    const id = ident(m[1])
    if (id === "raw" || id === "tag") continue
    fields.push({ key: m[1], id, kind, optional: optional && m[1] !== "message" })
  }
  return fields
}

export function collectDomainErrors(ir, byPkg, pkgLayer) {
  const errorChannelNames = new Set()
  const walk = (v, k) => {
    if (typeof v === "string") {
      if (k === "e" || k === "eResolved") for (const n of v.match(/[A-Z][A-Za-z0-9_]*/g) ?? []) errorChannelNames.add(n)
      return
    }
    if (Array.isArray(v)) return v.forEach((x) => walk(x, k))
    if (v && typeof v === "object") for (const [kk, vv] of Object.entries(v)) walk(vv, kk)
  }
  walk(ir.modules, "")
  indexSchemaUnionTags(ir)
  // Members hidden behind aliases / schema unions count as error-channel names too.
  for (let changed = true; changed; ) {
    changed = false
    for (const n of [...errorChannelNames]) {
      const members = SCHEMA_UNION_TAGS.get(n) ?? DTS_SCHEMA_UNIONS.get(n) ?? (UPSTREAM_TYPE_ALIASES.has(n) ? expandErrorMember(n) : null)
      for (const m of members ?? []) for (const id of m.match(/[A-Z][A-Za-z0-9_]*/g) ?? []) {
        if (!errorChannelNames.has(id)) { errorChannelNames.add(id); changed = true }
      }
    }
  }
  const owners = new Map()
  const pkgsByLayer = [...byPkg.keys()].sort((a, b) => (pkgLayer[a] ?? 9) - (pkgLayer[b] ?? 9) || a.localeCompare(b))
  // Error-channel names per package (aliases / schema unions expanded), for owning errors that
  // exist only in `.d.mts` (DTS_TAGGED_CLASSES): the lowest-layer package that mentions them.
  const namesOfPkg = (pkg) => {
    const s = new Set()
    const w = (v, k) => {
      if (typeof v === "string") {
        if (k === "e" || k === "eResolved") for (const n of v.match(/[A-Z][A-Za-z0-9_]*/g) ?? []) s.add(n)
        return
      }
      if (Array.isArray(v)) return v.forEach((x) => w(x, k))
      if (v && typeof v === "object") for (const [kk, vv] of Object.entries(v)) w(vv, kk)
    }
    for (const spec of byPkg.get(pkg).specs) w(ir.modules[spec], "")
    for (let changed = true; changed; ) {
      changed = false
      for (const n of [...s]) {
        const members = SCHEMA_UNION_TAGS.get(n) ?? DTS_SCHEMA_UNIONS.get(n) ?? (UPSTREAM_TYPE_ALIASES.has(n) ? expandErrorMember(n) : null)
        for (const m of members ?? []) for (const id of m.match(/[A-Z][A-Za-z0-9_]*/g) ?? []) if (!s.has(id)) { s.add(id); changed = true }
      }
    }
    return s
  }
  for (const pkg of pkgsByLayer) {
    for (const spec of [...byPkg.get(pkg).specs].sort()) {
      const mod = ir.modules[spec]
      for (const e of mod?.exports ?? []) {
        if (e.kind !== "schema" || typeof e.encoded !== "string") continue
        if (!errorChannelNames.has(e.name) || owners.has(e.name)) continue
        const enc = e.encoded.trim()
        const t = /^\{\s*readonly _tag: "([^"]+)";/.exec(enc)
        if (!t || !enc.endsWith("}") || /\}\s*\|\s*\{/.test(enc)) continue
        if (!/^[A-Z][A-Za-z0-9]+$/.test(e.name)) continue
        owners.set(e.name, { name: e.name, tag: t[1], pkg, spec, doc: e.doc ?? "", fields: domainErrorFields(enc) })
      }
    }
  }
  const pending = [...DTS_TAGGED_CLASSES.keys()].filter((n) => errorChannelNames.has(n) && !owners.has(n))
  if (pending.length > 0) {
    for (const pkg of pkgsByLayer) {
      const names = namesOfPkg(pkg)
      for (const n of pending) {
        if (owners.has(n) || !names.has(n)) continue
        const c = DTS_TAGGED_CLASSES.get(n)
        owners.set(n, { name: n, tag: c.tag, pkg, spec: c.spec, doc: "", fields: domainErrorFields(c.encoded) })
      }
    }
  }
  return [...owners.values()]
}

function emitDomainErrors(pkgName, errors) {
  const getter = (f) => {
    const g = `raw.get(${JSON.stringify(f.key)})`
    if (f.key === "message" && f.kind === "String") return "raw.message()"
    switch (f.kind) {
      case "String":
        return f.optional ? `match ${g} { Some(String(s)) => Some(s); _ => None }` : `match ${g} { Some(String(s)) => s; _ => "" }`
      case "Double":
        return f.optional ? `match ${g} { Some(Number(n, ..)) => Some(n); _ => None }` : `match ${g} { Some(Number(n, ..)) => n; _ => 0.0 }`
      case "Bool":
        return f.optional ? `match ${g} { Some(True) => Some(true); Some(False) => Some(false); _ => None }` : `match ${g} { Some(True) => true; _ => false }`
    }
  }
  const out = [`// Generated by scripts/gen-ui.mjs: upstream TaggedError failures of ${pkgName}. Do not edit.`, ""]
  for (const e of errors) {
    const fields = e.fields.filter((f) => f.key !== "message")
    const ctorFields = [
      ...fields.map((f) => `${f.id}~ : ${f.kind}${f.optional ? "?" : ""}`),
      "message~ : String",
      "raw~ : @Effect.RawError",
    ]
    const firstLine = (e.doc || "").split("\n")[0].trim()
    out.push(
      `///|\n/// ${firstLine ? firstLine + " " : ""}Upstream failure \`_tag: "${e.tag}"\`; \`raw\` keeps the original error.\n///\n/// - **Upstream**: \`${e.spec}.${e.name}\`\npub(all) suberror ${e.name} {\n  ${e.name}(${ctorFields.join(", ")})\n}\n`,
      `///|\n/// Decode a raw upstream \`${e.tag}\` failure into \`${e.name}\`.\n///\n/// - **Extension**: Generated \`suberror\` decoder over \`@Effect.RawError\`.\npub fn ${e.name}::from_raw(raw : @Effect.RawError) -> ${e.name} {\n  ${e.name}(${[...fields.map((f) => `${f.id}=${getter(f)}`), "message=raw.message()", "raw~"].join(", ")})\n}\n`,
      `///|\npub impl Show for ${e.name} with fn output(self, logger) {\n  let ${e.name}(message~, ..) = self\n  if message == "" {\n    logger.write_string(${JSON.stringify(e.tag)})\n  } else {\n    logger.write_string(${JSON.stringify(e.tag + ": ")} + message)\n  }\n}\n`,
    )
  }
  return out.join("\n")
}

export function generatePackageCode({ pkgName, moduleSpecs, ir, handOverlay, isAtEffectPkg, crossServices = new Map(), domainErrors = [] }) {
  const effPfx = pkgName === "Effect" ? "" : "@Effect."
  const streamPfx = pkgName === "Stream" ? "" : "@Stream."
  const schedPfx = pkgName === "Schedule" ? "" : "@Schedule."
  const statePfx = pkgName === "State" ? "" : "@State."
  const dataPfx = pkgName === "Data" ? "" : "@Data."
  const fsPfx = pkgName === "FileSystem" ? "" : "@FileSystem."
  const schemaPfx = pkgName === "Schema" ? "" : "@Schema."
  const atomPfx = pkgName === "Atom" ? "" : "@Atom."
  const workflowPfx = pkgName === "Workflow" ? "" : "@Workflow."
  const httpPfx = pkgName === "Http" ? "" : "@Http."
  const opaqueTypes = new Map()
  const opaqueFirstOwner = new Map()
  const enumFirstOwner = new Map()
  const refFirstOwner = new Map()
  let currentModSpec = null
  let currentModOwnedTypes = new Set()
  const opaqueJsonMeta = new Map() // hName -> { jsonSites, nonJsonSites, rejectReasons, sampleSites }
  const opaqueReturnFields = new Map() // hName -> { fields, declMod, declName, decls, multiOwner, sourceUpstreamRef, modSpec }
  const opaqueInputFields = new Map() // hName -> { fields, declMod, declName, decls, modSpec, paramName, conflict }
  const emittedCallbackOptions = []
  const generatedEnums = new Map() // enumName -> { variants: [{ctor, lit}], doc }

  // Phase 11A.2 + Round 2 (Opus F1): Record IR v8 `returnFields` metadata against emitted package-local `#external pub type` handles.
  // Tracks declaration ownership `(typeDeclModule, typeDeclName)` per handle: if multiple distinct declarations map to
  // the same handle name (e.g. `Jwe.Decrypted` + `Jwt.Decrypted`), marks `multiOwner = true` and retains ONLY the
  // intersection of fields with identical normalized `typeStr`, optionality, and field declaration identity.
  const declIdOf = (mod, name) => (mod && name ? `${mod}.${name}` : null)
  const recordFieldMatches = (a, b) =>
    a.name === b.name &&
    normalizeTsType(a.typeStr) === normalizeTsType(b.typeStr) &&
    Boolean(a.optional) === Boolean(b.optional) &&
    Boolean(a.nullable) === Boolean(b.nullable) &&
    (a.typeDeclModule ?? null) === (b.typeDeclModule ?? null) &&
    (a.typeDeclName ?? null) === (b.typeDeclName ?? null)

  const recordOpaqueReturnFields = (retMapped, returnFields, returnFieldsMeta, { modSpec, upstreamRef }) => {
    if (!retMapped || !Array.isArray(returnFields) || returnFields.length === 0) return
    const wrapper = returnFieldsMeta?.wrapper ?? "none"
    let target = retMapped
    if (wrapper === "option") {
      target = retMapped.isEffectOption ? retMapped.innerMapped : retMapped.baseMapped
    } else if (wrapper === "array") {
      target = retMapped.isArray ? retMapped.innerMapped : null
    }
    const hName = target?.mbt
    if (!hName || !/^[A-Z][A-Za-z0-9_]*$/.test(hName)) return
    if (!opaqueTypes.has(hName)) return
    const newDeclMod = returnFieldsMeta?.typeDeclModule ?? null
    const newDeclName = returnFieldsMeta?.typeDeclName ?? null
    const newDeclKey = declIdOf(newDeclMod, newDeclName)
    const prev = opaqueReturnFields.get(hName)
    if (!prev) {
      opaqueReturnFields.set(hName, {
        fields: [...returnFields],
        declMod: newDeclMod,
        declName: newDeclName,
        decls: new Set(newDeclKey ? [newDeclKey] : []),
        multiOwner: false,
        sourceUpstreamRef: upstreamRef,
        modSpec,
      })
      return
    }
    const exactSameFields =
      prev.fields.length === returnFields.length &&
      prev.fields.every((pf) => returnFields.some((nf) => recordFieldMatches(pf, nf)))
    if (!prev.multiOwner && newDeclKey && prev.decls.size === 1 && prev.decls.has(newDeclKey)) {
      if (returnFields.length > prev.fields.length) {
        prev.fields = [...returnFields]
      }
      return
    }
    if (!prev.multiOwner && !newDeclKey && prev.decls.size === 0 && exactSameFields) {
      return
    }
    if (!prev.multiOwner && newDeclKey && prev.decls.size === 0 && exactSameFields) {
      prev.declMod = newDeclMod
      prev.declName = newDeclName
      prev.decls.add(newDeclKey)
      return
    }
    // Distinct declarations (or non-identical anonymous record shapes) share this handle name:
    // intersect to strictly identical fields and clear single-owner Upstream metadata.
    if (newDeclKey) prev.decls.add(newDeclKey)
    prev.multiOwner = true
    prev.declMod = null
    prev.declName = null
    prev.fields = prev.fields.filter((pf) => returnFields.some((nf) => recordFieldMatches(pf, nf)))
  }

  const recordOpaqueInputFields = (bp, fallbackModSpec) => {
    for (const c of bp?.opaqueInputCandidates ?? []) {
      const hName = c?.hName
      if (!hName || !opaqueTypes.has(hName) || !Array.isArray(c.fields) || c.fields.length === 0) continue
      const newDeclKey = declIdOf(c.declMod, c.declName)
      const prev = opaqueInputFields.get(hName)
      if (!prev) {
        opaqueInputFields.set(hName, {
          fields: [...c.fields],
          declMod: c.declMod ?? null,
          declName: c.declName ?? null,
          decls: new Set(newDeclKey ? [newDeclKey] : []),
          modSpec: c.modSpec || fallbackModSpec,
          paramName: c.paramName,
          conflict: false,
        })
        continue
      }
      if (prev.conflict) continue
      const exactSameFields =
        prev.fields.length === c.fields.length &&
        prev.fields.every((pf) => c.fields.some((nf) => recordFieldMatches(pf, nf)))
      if (newDeclKey && prev.decls.has(newDeclKey)) {
        if (c.fields.length > prev.fields.length) prev.fields = [...c.fields]
        continue
      }
      if (exactSameFields) {
        if (newDeclKey) prev.decls.add(newDeclKey)
        continue
      }
      prev.conflict = true
    }
  }

  const isCleanGetterType = (m) => {
    if (!m || !m.mbt) return false
    if (
      m.isOpaqueFallback ||
      m.isSyntheticFallback ||
      m.isFn ||
      m.isTypeVar ||
      m.isEffectContainer ||
      m.isStreamContainer ||
      m.isSinkContainer ||
      m.isLayerContainer
    ) {
      return false
    }
    if (m.mbt === "Unit" || m.mbt === "Unknown" || m.mbt === "@Schema.Unknown" || m.mbt.includes("@ffi.Js")) {
      return false
    }
    if (m.innerMapped && !isCleanGetterType(m.innerMapped)) return false
    if (m.valMapped && !isCleanGetterType(m.valMapped)) return false
    if (m.okMapped && !isCleanGetterType(m.okMapped)) return false
    if (m.errMapped && !isCleanGetterType(m.errMapped)) return false
    if (m.baseMapped && !isCleanGetterType(m.baseMapped)) return false
    if (m.elem0 && !isCleanGetterType(m.elem0)) return false
    if (m.elem1 && !isCleanGetterType(m.elem1)) return false
    if (m.aMapped && !isCleanGetterType(m.aMapped)) return false
    return true
  }
  const emittedFns = new Set([...handOverlay.fns])
  const emittedTypes = new Set([...handOverlay.types, ...domainErrors.map((d) => d.name)])
  const emittedTraits = new Set([...handOverlay.traits])
  const valueServiceTypes = new Set()

  const localServices = new Map()
  const localServicesByRaw = new Map() // upstream export name -> local service type name
  const localReferences = new Set()
  const localServiceModule = new Map()
  // Multi-service layer outputs. A phantom struct (never constructed) so
  // `provide_layer` / `provide_layer_some` can see each `Has*` proof.
  const layerEnvStructs = new Map()
  const exportPascalNames = new Set()
  for (const modSpec of moduleSpecs) {
    const mod = ir.modules[modSpec]
    if (!mod) continue
    const modShort = pascal(modSpec.split("/").pop())
    for (const exp of mod.exports) {
      exportPascalNames.add(pascal(exp.name))
      if (exp.kind === "reference") {
        let refName = pascal(exp.name === "Reference" ? modShort : exp.name)
        if (RESERVED_TYPE_NAMES.has(refName) && !(refName === pascal(pkgName) && emittedTypes.has(refName))) {
          refName = refName === pascal(pkgName) ? `${pascal(pkgName)}Ref` : `${pascal(pkgName)}${refName}`
        }
        if (!emittedTypes.has(refName) && !Object.hasOwn(UI_KNOWN_MBT_SERVICES, refName)) {
          localReferences.add(refName)
        }
        continue
      }
      if (exp.kind !== "service") continue
      const rawSvcName = pascal(exp.name === "Service" ? modShort : exp.name)
      const isOwnKnownSvc = Object.hasOwn(UI_KNOWN_MBT_SERVICES, rawSvcName) && UI_KNOWN_MBT_SERVICES[rawSvcName].pkg === pkgName
      let svcName = rawSvcName
      if (!isOwnKnownSvc && RESERVED_TYPE_NAMES.has(svcName) && !(svcName === pascal(pkgName) && emittedTypes.has(svcName))) {
        svcName = svcName === pascal(pkgName) ? `${pascal(pkgName)}Service` : `${pascal(pkgName)}${svcName}`
      }
      const knownSvc = Object.hasOwn(UI_KNOWN_MBT_SERVICES, svcName) ? UI_KNOWN_MBT_SERVICES[svcName] : null
      const knownSvcMbtName = knownSvc ? knownSvc.type.replace(/^@[^.]+\./, "") : null
      if (emittedTypes.has(svcName) || (knownSvc && (knownSvc.pkg !== pkgName || emittedTypes.has(knownSvcMbtName)))) continue
      localServices.set(svcName, {
        type: svcName,
        trait: `Has${svcName}`,
        cap: `${snake(svcName)}_cap`,
        isValueService: Boolean(exp.isValueService),
      })
      localServicesByRaw.set(pascal(exp.name), svcName)
      localServiceModule.set(svcName, modSpec)
    }
  }

  // Phase 10 Round 2 (M2): Strict checker-backed `::from_json(Json)` gating via IR v7 `isJsonObject`.
  // An opaque type gets `::from_json(Json)` ONLY if 100% of parameter/option sites referencing
  // that exact MoonBit type name have `isJsonObject === true` from the TypeScript checker.
  const parseInlineOptionFields = (raw) => {
    let cur = unwrapOuterType((raw ?? "").trim())
    const mRo = /^Readonly<([\s\S]+)>$/.exec(cur)
    if (mRo) cur = unwrapOuterType(mRo[1].trim())
    if (!(cur.startsWith("{") && cur.endsWith("}"))) return []
    const inner = cur.slice(1, -1).trim()
    if (!inner) return []
    const rawFields = splitTop(inner, ";")
      .flatMap((f) => splitTop(f, ","))
      .map((f) => f.trim())
      .filter(Boolean)
    if (rawFields.length === 0 || rawFields.length > 8) return []
    const out = []
    for (const f of rawFields) {
      if (f.startsWith("[")) return []
      if (/^(?:readonly\s+)?[A-Za-z_$][\w$]*\s*(?:<[^>]+>)?\s*\([^)]*\)\s*:/.test(f)) return []
      const m = /^(?:readonly\s+)?([A-Za-z_$][\w$]*)(\?)?\s*:\s*([\s\S]+)$/.exec(f)
      if (!m) return []
      out.push({
        name: m[1],
        optional: Boolean(m[2]),
        typeStr: m[3].trim(),
      })
    }
    return out
  }

  const recordOpaqueJsonEvidence = (hName, pos, meta, siteLabel = "") => {
    if (pos !== "in" || !hName) return
    let rec = opaqueJsonMeta.get(hName)
    if (!rec) {
      rec = { jsonSites: 0, nonJsonSites: 0, rejectReasons: new Set(), sampleSites: [] }
      opaqueJsonMeta.set(hName, rec)
    }
    if (meta?.isJsonObject === true) {
      rec.jsonSites++
    } else {
      rec.nonJsonSites++
      const reason = meta?.jsonRejectReason ?? (meta && typeof meta.isJsonObject === "boolean" ? "not-json-object" : "nested-or-unverified")
      rec.rejectReasons.add(reason)
      if (rec.sampleSites.length < 3 && siteLabel) {
        rec.sampleSites.push(`${siteLabel} [${reason}]`)
      }
    }
  }

  const ensureOpaque = (name, doc = "", ctx = undefined, _tsStr = "", pos = "out", meta = undefined) => {
    let clean = pascal(name)
    if (clean.length <= 1) clean = `${pascal(pkgName)}Handle`
    const isGenericHand = handOverlay.genericTypes?.has(clean)
    const isNonExternalHand = handOverlay.nonExternalTypes?.has(clean)
    if (RESERVED_TYPE_NAMES.has(clean) || isGenericHand || isNonExternalHand) {
      if (clean === pascal(pkgName) && emittedTypes.has(clean) && !isGenericHand && !isNonExternalHand) {
        return { mbt: clean, isOpaqueFallback: false }
      }
      clean =
        clean === pascal(pkgName)
          ? `${pascal(pkgName)}Handle`
          : isNonExternalHand
            ? `${clean}Raw`
            : `${pascal(pkgName)}${clean}`
    }
    const activeVals = ctx?.activeTypeVars ? new Set(ctx.activeTypeVars.values()) : null
    if (activeVals?.has(clean)) clean = `${clean}Handle`
    if (
      emittedTypes.has(clean) ||
      localServices.has(clean) ||
      localReferences.has(clean) ||
      Object.hasOwn(UI_KNOWN_MBT_SERVICES, clean) ||
      (ctx?.allowExistingOpaque && opaqueTypes.has(clean))
    ) {
      return { mbt: clean, isOpaqueFallback: false }
    }
    if (ctx?.dryOpaque) {
      ctx.sawDryOpaque = true
      return { mbt: clean, isOpaqueFallback: true }
    }
    if (!opaqueTypes.has(clean)) {
      opaqueTypes.set(clean, doc)
      if (currentModSpec && !opaqueFirstOwner.has(clean)) opaqueFirstOwner.set(clean, currentModSpec)
      currentModOwnedTypes.add(clean)
    }
    recordOpaqueJsonEvidence(clean, pos, meta, ctx?.siteLabel || "")
    return { mbt: clean, isOpaqueFallback: true }
  }

  const refService = (svcName) => {
    if (Object.hasOwn(UI_KNOWN_MBT_SERVICES, svcName)) {
      const info = UI_KNOWN_MBT_SERVICES[svcName]
      if (info.pkg === pkgName) {
        return {
          type: info.type.replace(/^@[^.]+\./, ""),
          trait: info.trait.replace(/^@[^.]+\./, ""),
          cap: info.cap,
        }
      }
      if (canDependOn(pkgName, info.pkg)) {
        return info
      }
    }
    return undefined
  }

  const CHANNEL_UNKNOWN_POOLS = {
    err: ["E", "E2", "E3", "E4", "V", "U", "W", "T1", "T2", "T3", "T4", "T5", "T6"],
    env: ["R", "R2", "R3", "R4", "V", "U", "W", "T1", "T2", "T3", "T4", "T5", "T6"],
    rout: ["A", "ROut", "ROut2", "V", "U", "W", "T1", "T2", "T3", "T4", "T5", "T6"],
    out: ["O", "Out", "V", "U", "W", "T1", "T2", "T3", "T4", "T5", "T6"],
    in: ["I", "In", "V", "U", "W", "T1", "T2", "T3", "T4", "T5", "T6"],
    val: ["A", "B", "C", "V", "U", "W", "T1", "T2", "T3", "T4", "T5", "T6"],
  }

  const mapUnknown = (fallbackHint, ctx = undefined, pos = "out") => {
    if (
      pos === "in" &&
      !ctx?.inFn &&
      !ctx?.inOptionField &&
      !ctx?.dryOpaque &&
      !ctx?.inOptionalParam &&
      ctx?.taken
    ) {
      const unknownPool =
        (ctx?.channelKind && CHANNEL_UNKNOWN_POOLS[ctx.channelKind]) ||
        ["V", "U", "W", "T1", "T2", "T3", "T4", "T5", "T6"]
      const vVar = unknownPool.find((c) => !ctx.taken.has(c) && !opaqueTypes.has(c) && !emittedTypes.has(c))
      if (vVar) {
        ctx.taken.add(vVar)
        ctx.boundInputTypeVars.add(vVar)
        return { mbt: vVar, isTypeVar: true }
      }
    }
    if (pkgName === "Schema") return { mbt: "Unknown" }
    if (canDependOn(pkgName, "Schema")) return { mbt: "@Schema.Unknown" }
    const oq = ensureOpaque(fallbackHint || `${pascal(pkgName)}Value`, "", ctx)
    return { mbt: oq.mbt, isOpaqueFallback: oq.isOpaqueFallback, isSyntheticFallback: oq.isOpaqueFallback }
  }

  const STATE_GENERIC_CONTAINERS = {
    Ref: 1,
    Queue: 1,
    PubSub: 1,
    Subscription: 1,
    SubscriptionRef: 1,
    SynchronizedRef: 1,
    TxRef: 1,
    Deferred: 2,
    Pool: 2,
    FiberSet: 2,
    Cache: 3,
    FiberMap: 3,
  }

  const normalizeTsType = (raw) =>
    (raw ?? "")
      .trim()
      .replace(/\bUint8Array<[^<>]*>/g, "Uint8Array")

  const ffiBlocks = []
  const usedFnNames = new Set([...emittedFns, ...(handOverlay.allTopFns ?? [])])
  const usedFfiNames = new Set([...(handOverlay.allTopFns ?? [])])
  const allocFfiName = (base) => {
    let cand = base
    let n = 2
    while (usedFfiNames.has(cand)) cand = `${base}_${n++}`
    usedFfiNames.add(cand)
    return cand
  }

  // §1.3 Efficiency: Deduplicate `ffi_opts_*` per package by hashing JS body
  const optFfiCache = new Map()
  const optsFieldFfiType = (mf) => {
    const fm = mf?.fm
    if (!fm?.isFn || !mf?.requiredField) return "@ffi.Js"
    if (fm.arity === 0) return "() -> @ffi.Js"
    if (fm.arity === 1 && fm.isPredicate) return "(@ffi.Js) -> Bool"
    if (fm.arity === 1) return "(@ffi.Js) -> @ffi.Js"
    if (fm.arity === 2 && fm.isPredicate) return "(@ffi.Js, @ffi.Js) -> Bool"
    if (fm.arity === 2) return "(@ffi.Js, @ffi.Js) -> @ffi.Js"
    return "@ffi.Js"
  }

  const allocOrReuseOptsFfi = (mappedFields, hintName, { required = false } = {}) => {
    const sigKey = `${required ? "R:" : "O:"}${mappedFields.map((mf) => `${mf.rawKey}:${mf.jsKey}:${optsFieldFfiType(mf)}`).join("|")}`
    if (optFfiCache.has(sigKey)) return optFfiCache.get(sigKey)
    const optFfiName = allocFfiName(hintName)
    const assignLines = mappedFields
      .map((mf) => `#|   if (${mf.jsKey} !== undefined) _o[${JSON.stringify(mf.rawKey)}] = ${mf.jsKey};`)
      .join("\n")
    const retLine = required ? `#|   return _o;` : `#|   return Object.keys(_o).length ? _o : undefined;`
    ffiBlocks.push(
      `extern "js" fn ${optFfiName}(${mappedFields.map((mf) => `${mf.fnName} : ${optsFieldFfiType(mf)}`).join(", ")}) -> @ffi.Js =\n  #| (${mappedFields.map((mf) => mf.jsKey).join(", ")}) => {\n  #|   const _o = {};\n${assignLines}\n${retLine}\n  #| }`,
    )
    optFfiCache.set(sigKey, optFfiName)
    return optFfiName
  }

  // Lazy JS Date <-> Double(epoch ms) FFI helpers for packages at layer <= 4 (e.g. Schema) that cannot import Data
  let dateFromMsFfi = null
  let dateToMsFfi = null
  const ensureDateFromMsFfi = () => {
    if (dateFromMsFfi) return dateFromMsFfi
    dateFromMsFfi = allocFfiName("ffi_gen_date_from_ms")
    ffiBlocks.push(`extern "js" fn ${dateFromMsFfi}(ms : Double) -> @ffi.Js =\n  #| (ms) => new Date(ms)`)
    return dateFromMsFfi
  }
  const ensureDateToMsFfi = () => {
    if (dateToMsFfi) return dateToMsFfi
    dateToMsFfi = allocFfiName("ffi_gen_date_to_ms")
    ffiBlocks.push(`extern "js" fn ${dateToMsFfi}(d : @ffi.Js) -> Double =\n  #| (d) => d.getTime()`)
    return dateToMsFfi
  }
  let ensureArrayFfiName = null
  const ensureArrayFfi = () => {
    if (ensureArrayFfiName) return ensureArrayFfiName
    ensureArrayFfiName = allocFfiName("ffi_gen_ensure_array")
    ffiBlocks.push(`extern "js" fn ${ensureArrayFfiName}(v : @ffi.Js) -> @ffi.Js =\n  #| (v) => Array.isArray(v) ? v : [v]`)
    return ensureArrayFfiName
  }

  // Q4 + Round 2 (#1/#3/#4/#5): Idempotent, full-fidelity raw error decoders (0 `@ffi.Js` leaks)
  const domainErrJsDecoderCache = new Map()
  const unionTryDecoderCache = new Map()
  const unionJsDecoderCache = new Map()
  let upstreamJsDecoderName = null

  const snapshotFfiState = () => ({
    ffiLen: ffiBlocks.length,
    emittedCbLen: emittedCallbackOptions.length,
    optFfiEntries: [...optFfiCache.entries()],
    usedFfiNames: new Set(usedFfiNames),
    opaqueEntries: [...opaqueTypes.entries()],
    opaqueFirstOwnerEntries: [...opaqueFirstOwner.entries()],
    enumEntries: [...generatedEnums.entries()],
    enumFirstOwnerEntries: [...enumFirstOwner.entries()],
    opaqueJsonEntries: [...opaqueJsonMeta.entries()].map(([k, v]) => [
      k,
      {
        jsonSites: v.jsonSites,
        nonJsonSites: v.nonJsonSites,
        rejectReasons: new Set(v.rejectReasons),
        sampleSites: [...v.sampleSites],
      },
    ]),
    dateFromMsFfi,
    dateToMsFfi,
    ensureArrayFfiName,
  })
  const restoreFfiState = (snap) => {
    ffiBlocks.length = snap.ffiLen
    emittedCallbackOptions.length = snap.emittedCbLen
    optFfiCache.clear()
    for (const [k, v] of snap.optFfiEntries) optFfiCache.set(k, v)
    usedFfiNames.clear()
    for (const n of snap.usedFfiNames) usedFfiNames.add(n)
    opaqueTypes.clear()
    for (const [k, v] of snap.opaqueEntries) opaqueTypes.set(k, v)
    opaqueFirstOwner.clear()
    for (const [k, v] of snap.opaqueFirstOwnerEntries) opaqueFirstOwner.set(k, v)
    generatedEnums.clear()
    for (const [k, v] of snap.enumEntries) generatedEnums.set(k, v)
    enumFirstOwner.clear()
    for (const [k, v] of snap.enumFirstOwnerEntries) enumFirstOwner.set(k, v)
    opaqueJsonMeta.clear()
    for (const [k, v] of snap.opaqueJsonEntries) {
      opaqueJsonMeta.set(k, {
        jsonSites: v.jsonSites,
        nonJsonSites: v.nonJsonSites,
        rejectReasons: new Set(v.rejectReasons),
        sampleSites: [...v.sampleSites],
      })
    }
    dateFromMsFfi = snap.dateFromMsFfi
    dateToMsFfi = snap.dateToMsFfi
    ensureArrayFfiName = snap.ensureArrayFfiName
  }

  const ensureDomainErrJsDecoder = (entry) => {
    const key = `${entry.pkg}.${entry.mbtType}`
    if (domainErrJsDecoderCache.has(key)) return domainErrJsDecoderCache.get(key)
    const pfx = entry.pkg === pkgName ? "" : `@${entry.pkg}.`
    const fnName = allocFfiName(`_gen_decode_err_${snake(entry.mbtType)}`)
    ffiBlocks.push(
      `fn ${fnName}(e : @ffi.Js) -> @ffi.Js {\n  if @ffi.ffi_is_mbt_error(e) {\n    e\n  } else {\n    @ffi.js(${pfx}${entry.fromRawFn}(e.cast()))\n  }\n}`,
    )
    domainErrJsDecoderCache.set(key, fnName)
    return fnName
  }

  const ensureUpstreamJsDecoder = () => {
    if (upstreamJsDecoderName) return upstreamJsDecoderName
    const fnName = allocFfiName("_gen_decode_upstream_err")
    ffiBlocks.push(
      `fn ${fnName}(e : @ffi.Js) -> @ffi.Js {\n  if @ffi.ffi_is_mbt_error(e) {\n    e\n  } else {\n    @ffi.js(${effPfx}upstream_error_from_js(e))\n  }\n}`,
    )
    upstreamJsDecoderName = fnName
    return fnName
  }

  const ensureUnionRawTryDecoder = (tsNames) => {
    const byMbt = new Map()
    for (const n of tsNames) {
      const entry = Object.hasOwn(ERROR_DECODER_REGISTRY, n) ? ERROR_DECODER_REGISTRY[n] : null
      if (!entry) continue
      if (entry.pkg !== pkgName && !canDependOn(pkgName, entry.pkg)) continue
      const k = `${entry.pkg}.${entry.mbtType}`
      if (!byMbt.has(k)) {
        byMbt.set(k, { ...entry, tsTags: [...entry.tsTags] })
      } else {
        const existing = byMbt.get(k)
        for (const t of entry.tsTags) {
          if (!existing.tsTags.includes(t)) existing.tsTags.push(t)
        }
      }
    }
    const reachable = [...byMbt.values()]
    const cacheKey = reachable
      .map((e) => `${e.pkg}.${e.mbtType}:${[...e.tsTags].sort().join(",")}`)
      .sort()
      .join("|")
    if (unionTryDecoderCache.has(cacheKey)) return unionTryDecoderCache.get(cacheKey)
    const suffix = reachable.length === 0 ? "none" : shortHash(cacheKey)
    const fnName = allocFfiName(`_gen_try_decode_union_${suffix}`)
    if (reachable.length === 0) {
      ffiBlocks.push(`fn ${fnName}(_raw : ${effPfx}RawError) -> Error? {\n  None\n}`)
    } else {
      const arms = []
      const usedTags = new Set()
      for (const entry of reachable) {
        const pfx = entry.pkg === pkgName ? "" : `@${entry.pkg}.`
        const tags = entry.tsTags.filter((t) => !usedTags.has(t))
        if (tags.length === 0) continue
        for (const t of tags) usedTags.add(t)
        const pat = tags.map((t) => JSON.stringify(t)).join(" | ")
        arms.push(`    ${pat} => {\n      let _e : Error = ${pfx}${entry.fromRawFn}(_raw)\n      Some(_e)\n    }`)
      }
      ffiBlocks.push(
        `fn ${fnName}(_raw : ${effPfx}RawError) -> Error? {\n  match _raw.tag() {\n${arms.join("\n")}\n    _ => None\n  }\n}`,
      )
    }
    unionTryDecoderCache.set(cacheKey, fnName)
    return fnName
  }

  const ensureUnionJsDecoder = (tsNames) => {
    const tryFn = ensureUnionRawTryDecoder(tsNames)
    if (unionJsDecoderCache.has(tryFn)) return unionJsDecoderCache.get(tryFn)
    const fnName = allocFfiName(`${tryFn}_js`)
    ffiBlocks.push(
      `fn ${fnName}(e : @ffi.Js) -> @ffi.Js {\n  if @ffi.ffi_is_mbt_error(e) {\n    e\n  } else {\n    @ffi.js(${effPfx}raw_error_or_upstream(e.cast(), ${tryFn}))\n  }\n}`,
    )
    unionJsDecoderCache.set(tryFn, fnName)
    return fnName
  }

  // Round 2 (#4) + Phase 10 WS-3.1: Non-error wrapper names & conditional/indexed E resolution
  const NON_ERROR_WRAPPER_NAMES = new Set([
    "Cause",
    "Done",
    "Option",
    "Result",
    "Exit",
  ])
  const ERROR_TYPE_VAR_RE = /^(?:E\d*|E[A-Z]\d*|EOut\d*|EIn\d*|[A-Z]E\d*|OutErr(?:\d*|[A-Z])|InErr(?:\d*|[A-Z])|Err(?:\d*|[A-Z]))$/

  const expandErrorUnionParts = (rawStr) => {
    const out = []
    const queue = splitTop(rawStr ?? "", "|")
    let guard = 0
    while (queue.length > 0 && guard++ < 64) {
      const item = unwrapOuterType(queue.shift().trim())
      if (!item || item === "never" || item === "undefined") continue
      const mNoInf = /^NoInfer<([\s\S]+)>$/.exec(item)
      if (mNoInf) {
        queue.push(...splitTop(mNoInf[1], "|"))
        continue
      }
      // Expand top-level conditional `Cond ? TrueBranch : FalseBranch` into union of both branches
      let depth = 0
      let inStr = false
      let qIdx = -1
      let cIdx = -1
      for (let i = 0; i < item.length; i++) {
        const ch = item[i]
        if (ch === '"' && item[i - 1] !== "\\") {
          inStr = !inStr
          continue
        }
        if (inStr) continue
        if ("(<[{".includes(ch)) depth++
        else if (")>]}".includes(ch)) depth--
        else if (depth === 0) {
          if (ch === "?" && qIdx < 0) qIdx = i
          else if (ch === ":" && qIdx >= 0) {
            cIdx = i
            break
          }
        }
      }
      if (qIdx >= 0 && cIdx > qIdx) {
        const trueBr = item.slice(qIdx + 1, cIdx).trim()
        const falseBr = item.slice(cIdx + 1).trim()
        queue.push(...splitTop(trueBr, "|"), ...splitTop(falseBr, "|"))
        continue
      }
      const expanded = expandErrorMember(item)
      if (expanded) {
        queue.push(...expanded)
        continue
      }
      out.push(item)
    }
    return out
  }

  const classifyTsError = (eRaw, ctx, eResolved = null) => {
    const effective = (eResolved ?? eRaw ?? "").trim()
    if (!effective || effective === "never") {
      return { mode: "poly", mbtErr: "E" }
    }
    if (effective === "unknown" || effective === "any") {
      return { mode: "union", mbtErr: "Error", tsNames: [] }
    }
    const parts = expandErrorUnionParts(effective)
    if (parts.length === 0) return { mode: "poly", mbtErr: "E" }

    const typeVars = []
    const concrete = []
    let hasUnresolved = false
    for (const part of parts) {
      if (ctx?.activeTypeVars?.has(part) || ctx?.candidateTypeVars?.has(part) || ERROR_TYPE_VAR_RE.test(part)) {
        if (!typeVars.includes(part)) typeVars.push(part)
        continue
      }
      if (part === "unknown" || part === "any") {
        hasUnresolved = true
        continue
      }
      const mExcl = /^(?:Exclude|Extract)<([\s\S]+)>$/.exec(part)
      if (mExcl) {
        const firstArg = unwrapOuterType(splitTop(mExcl[1], ",")[0] ?? "")
        if (ctx?.activeTypeVars?.has(firstArg) || ctx?.candidateTypeVars?.has(firstArg) || ERROR_TYPE_VAR_RE.test(firstArg)) {
          if (!typeVars.includes(firstArg)) typeVars.push(firstArg)
          continue
        }
      }
      if (
        part.includes("?") ||
        part.includes(" extends ") ||
        part.includes("[") ||
        part.includes("=>") ||
        part.includes("{") ||
        part.includes("...") ||
        /^(?:Exclude|Extract|ReasonOf|Without|Unify|ExtractError|Tags|ExcludeTag|ExtractTag|Error)</.test(part)
      ) {
        hasUnresolved = true
        continue
      }
      const noGen = part.replace(/<[\s\S]*>$/, "").trim()
      const segs = noGen.split(".")
      const clean = segs[segs.length - 1]
      if (NON_ERROR_WRAPPER_NAMES.has(clean)) {
        continue
      }
      if (clean === "Error") {
        // Bare JS Error (not a TS type var, since activeTypeVars was checked above) -> decode as Error
        hasUnresolved = true
        continue
      }
      if (!/^[A-Z][A-Za-z0-9_]*$/.test(clean) || clean.length <= 2) {
        hasUnresolved = true
        continue
      }
      if (!concrete.includes(clean)) concrete.push(clean)
    }

    if (concrete.length === 0 && !hasUnresolved) {
      return { mode: "poly", mbtErr: "E" }
    }
    if (typeVars.length > 0) {
      return {
        mode: "mixed_union",
        mbtErr: "Error",
        tsNames: concrete,
        typeVars,
      }
    }
    if (hasUnresolved) {
      return {
        mode: "union",
        mbtErr: "Error",
        tsNames: concrete,
      }
    }
    if (concrete.length === 1) {
      const n = concrete[0]
      const entry = Object.hasOwn(ERROR_DECODER_REGISTRY, n) ? ERROR_DECODER_REGISTRY[n] : null
      if (entry && (entry.pkg === pkgName || canDependOn(pkgName, entry.pkg))) {
        return {
          mode: "domain",
          mbtErr: entry.pkg === pkgName ? entry.mbtType : `@${entry.pkg}.${entry.mbtType}`,
          entry,
          tsName: n,
        }
      }
      return {
        mode: "upstream",
        mbtErr: `${effPfx}UpstreamError`,
        tsName: n,
      }
    }
    return {
      mode: "union",
      mbtErr: "Error",
      tsNames: concrete,
    }
  }

  const errorConstrainedVarsFor = (errInfo, ctx) => {
    if (errInfo?.mode !== "mixed_union" || !errInfo.typeVars?.length) return null
    const s = new Set()
    for (const tv of errInfo.typeVars) {
      s.add(ctx?.activeTypeVars?.get(tv) ?? tv)
    }
    return s
  }

  const errorUnionDocLines = (errInfo) => {
    if (errInfo?.mode === "union") {
      if (errInfo.tsNames.length > 0) {
        return [`- **Error Union**: \`${errInfo.tsNames.join(" | ")}\` (decoded into MoonBit \`Error\`; match with \`catch\`).`]
      }
      return [`- **Error Decoding**: Decoded into MoonBit \`Error\` (\`UpstreamError\` fallback; user \`Error\` passes through unchanged).`]
    }
    if (errInfo?.mode === "mixed_union") {
      const members = [...errInfo.typeVars, ...errInfo.tsNames]
      return [`- **Error Union**: \`${members.join(" | ")}\` (user \`Error\` passes through unchanged; upstream members decoded into MoonBit \`Error\`).`]
    }
    return []
  }

  const errorWitnessLinesFor = (tparams) => {
    const lines = []
    for (const tp of tparams ?? []) {
      const m = /^([A-Za-z0-9_]+)\s*:\s*Error$/.exec(tp.trim())
      if (!m) continue
      const tv = m[1]
      const vn = `_err_${snake(tv)}`
      lines.push(`  let ${vn} : (${tv}) -> Unit raise = _e => raise _e\n  ignore(${vn})\n`)
    }
    return lines.join("")
  }

  const wrapEffectWithError = (rawEffExpr, errInfo) => {
    if (errInfo.mode === "domain") {
      const pfx = errInfo.entry.pkg === pkgName ? "" : `@${errInfo.entry.pkg}.`
      return `${effPfx}Effect::decode_error_raw(${effPfx}unsafe_from_js(${rawEffExpr}), ${pfx}${errInfo.entry.fromRawFn})`
    }
    if (errInfo.mode === "upstream") {
      return `${effPfx}Effect::decode_upstream(${effPfx}unsafe_from_js(${rawEffExpr}))`
    }
    if (errInfo.mode === "union" || errInfo.mode === "mixed_union") {
      const tryFn = ensureUnionRawTryDecoder(errInfo.tsNames)
      return `${effPfx}Effect::decode_error_or_upstream_raw(${effPfx}unsafe_from_js(${rawEffExpr}), ${tryFn})`
    }
    return `${effPfx}unsafe_from_js(${rawEffExpr})`
  }

  const wrapLayerWithError = (layerExpr, errInfo) => {
    if (errInfo.mode === "domain") {
      const pfx = errInfo.entry.pkg === pkgName ? "" : `@${errInfo.entry.pkg}.`
      return `${effPfx}Layer::decode_error_raw(${layerExpr}, ${pfx}${errInfo.entry.fromRawFn})`
    }
    if (errInfo.mode === "upstream") {
      return `${effPfx}Layer::decode_upstream(${layerExpr})`
    }
    if (errInfo.mode === "union" || errInfo.mode === "mixed_union") {
      const tryFn = ensureUnionRawTryDecoder(errInfo.tsNames)
      return `${effPfx}Layer::decode_error_or_upstream_raw(${layerExpr}, ${tryFn})`
    }
    return layerExpr
  }

  const wrapStreamWithError = (rawStreamExpr, errInfo) => {
    if (errInfo.mode === "domain") {
      const dec = ensureDomainErrJsDecoder(errInfo.entry)
      return `${streamPfx}unsafe_from_js(@ffi.ffi_stream_map_error(${rawStreamExpr}, ${dec}))`
    }
    if (errInfo.mode === "upstream") {
      const dec = ensureUpstreamJsDecoder()
      return `${streamPfx}unsafe_from_js(@ffi.ffi_stream_map_error(${rawStreamExpr}, ${dec}))`
    }
    if (errInfo.mode === "union" || errInfo.mode === "mixed_union") {
      const dec = ensureUnionJsDecoder(errInfo.tsNames)
      return `${streamPfx}unsafe_from_js(@ffi.ffi_stream_map_error(${rawStreamExpr}, ${dec}))`
    }
    return `${streamPfx}unsafe_from_js(${rawStreamExpr})`
  }

  const wrapSinkWithError = (rawSinkExpr, errInfo) => {
    if (errInfo.mode === "domain") {
      const dec = ensureDomainErrJsDecoder(errInfo.entry)
      return `${streamPfx}unsafe_sink_from_js(@ffi.ffi_sink_map_error(${rawSinkExpr}, ${dec}))`
    }
    if (errInfo.mode === "upstream") {
      const dec = ensureUpstreamJsDecoder()
      return `${streamPfx}unsafe_sink_from_js(@ffi.ffi_sink_map_error(${rawSinkExpr}, ${dec}))`
    }
    if (errInfo.mode === "union" || errInfo.mode === "mixed_union") {
      const dec = ensureUnionJsDecoder(errInfo.tsNames)
      return `${streamPfx}unsafe_sink_from_js(@ffi.ffi_sink_map_error(${rawSinkExpr}, ${dec}))`
    }
    return `${streamPfx}unsafe_sink_from_js(${rawSinkExpr})`
  }

  // Q3: Curated shared enums & named-alias auto enums
  const lookupCuratedEnum = (unionParts, aliasName) => {
    let key = unionParts ? canonicalUnionKey(unionParts) : null
    let entry = key && Object.hasOwn(CURATED_ENUM_UNIONS, key) ? CURATED_ENUM_UNIONS[key] : null
    if (!entry && aliasName && Object.hasOwn(CURATED_ENUM_ALIASES, aliasName)) {
      const isOpen = unionParts?.some((p) => p === "string" || p === "(string & {})")
      if (!isOpen) entry = CURATED_ENUM_UNIONS[CURATED_ENUM_ALIASES[aliasName]]
    }
    if (!entry) return null
    if (entry.pkg !== pkgName && !canDependOn(pkgName, entry.pkg)) return null
    const pfx = entry.pkg === pkgName ? "" : `@${entry.pkg}.`
    return {
      mbt: `${pfx}${entry.mbtType}`,
      isCuratedEnum: true,
      enumEntry: entry,
      enumPfx: pfx,
      needsConversion: true,
    }
  }

  const tryAutoNamedEnum = (unionParts, meta, ctx) => {
    const aliasName = meta?.typeAliasName
    const aliasMod = meta?.typeAliasModule
    if (!aliasName || !aliasMod) return null
    if (resolveExpandedEffectPkg(aliasMod) !== pkgName) return null
    if (unionParts.length < 2 || unionParts.length > 12) return null
    if (!unionParts.every(isStringLiteral)) return null
    const enumName = pascal(aliasName)
    if (RESERVED_TYPE_NAMES.has(enumName) || localServices.has(enumName) || opaqueTypes.has(enumName)) return null
    if (emittedTypes.has(enumName) && !generatedEnums.has(enumName)) return null

    // Opus F2: Prefer `Unknown` variant as enum-out fallback when present (e.g. FileSystem.Type)
    const pickDefaultCtor = (vs) => vs.find((v) => v.ctor === "Unknown")?.ctor ?? vs[0].ctor

    if (generatedEnums.has(enumName)) {
      const existing = generatedEnums.get(enumName)
      return {
        mbt: enumName,
        isGeneratedEnum: true,
        enumName,
        defaultCtor: pickDefaultCtor(existing.variants),
        needsConversion: true,
      }
    }

    const variants = []
    const seenCtors = new Set()
    for (const lit of unionParts) {
      const ctor = literalToEnumCtor(lit)
      if (seenCtors.has(ctor)) return null
      seenCtors.add(ctor)
      variants.push({ ctor, lit })
    }
    if (!ctx?.dryOpaque) {
      generatedEnums.set(enumName, {
        variants,
        doc: `String-literal union \`${aliasName}\` from \`${aliasMod}\`.`,
      })
      emittedTypes.add(enumName)
      if (currentModSpec && !enumFirstOwner.has(enumName)) enumFirstOwner.set(enumName, currentModSpec)
    }
    return {
      mbt: enumName,
      isGeneratedEnum: true,
      enumName,
      defaultCtor: pickDefaultCtor(variants),
      needsConversion: true,
    }
  }

  const mapCoreType = (rawS, pos, fallbackHint, ctx = undefined, meta = undefined) => {
    const s = normalizeTsType(rawS)
    if (!s || s === "any" || s === "unknown") {
      return mapUnknown(fallbackHint, ctx, pos)
    }
    // Phase 10 WS-1: Unwrap TS identity `NoInfer<T>`
    const mNoInfer = /^NoInfer<([\s\S]+)>$/.exec(s)
    if (mNoInfer) {
      return mapCoreType(mNoInfer[1].trim(), pos, fallbackHint, ctx, meta)
    }
    // B6: Symbol-accurate Duration.Input / Duration detection from tsrs-ir v4 (NEVER bare `s === "Input"`)
    if (meta?.isDurationInput) {
      return { mbt: `${effPfx}Duration`, isDurationInput: true }
    }
    if (meta?.isDuration) {
      return { mbt: `${effPfx}Duration`, isDurationInput: Boolean(ctx?.allowDurationInput) }
    }
    // Phase 10 WS-1.3: Symbol-accurate DateTime.Input & ByteSize.Input from tsrs-ir v6
    if (meta?.isDateTimeInput || s === "DateTime.Input") {
      if (pkgName === "Data" || canDependOn(pkgName, "Data")) {
        return { mbt: `${dataPfx}DateTimeInput`, isDateTimeInput: true }
      }
    }
    if (meta?.isByteSizeInput || s === "ByteSize.Input") {
      if (pkgName === "FileSystem" || canDependOn(pkgName, "FileSystem")) {
        return { mbt: `${fsPfx}ByteSizeInput`, isByteSizeInput: true }
      }
      // Below FileSystem in DAG (e.g. Stream.limitBytes): accept exact Int64 bytes
      return { mbt: "Int64", needsConversion: pos === "in" }
    }
    // Phase 10 WS-1: Symbol-accurate `SemVer.Input`/`SemVerRange.Input` (`SemVer | string` -> `String`),
    // `effect/net/*` `*Input` (`T | string` -> `String`), `UrlParams.Input` -> `UrlParams`, and `Headers.Input` -> `Headers`.
    if (
      pos === "in" &&
      s === "Input" &&
      (meta?.typeAliasModule === "effect/SemVer" ||
        meta?.typeAliasModule === "effect/SemVerRange" ||
        ctx?.modSpec === "effect/SemVer" ||
        ctx?.modSpec === "effect/SemVerRange")
    ) {
      return { mbt: "String" }
    }
    if (pos === "in" && s === "Input" && ctx?.modSpec === "effect/http/Headers") {
      return { mbt: `${effPfx}Duration`, isDurationInput: true }
    }
    if (pos === "in" && s === "Input" && (meta?.typeAliasModule === "effect/net/SocketAddress" || ctx?.modSpec === "effect/net/SocketAddress")) {
      return { mbt: "String" }
    }
    if (
      pos === "in" &&
      (meta?.typeAliasModule?.startsWith("effect/net/") || ctx?.modSpec?.startsWith("effect/net/")) &&
      (s === "Input" ||
        s === "Target" ||
        /^(?:DomainName|Host|HostPort|IpAddress|Ipv4Address|Ipv6Address|IpInterface|Ipv4Interface|Ipv6Interface|IpNetwork|Ipv4Network|Ipv6Network|MacAddress|ScopedIpv6Literal|InetAddress)Input$/.test(
          s,
        ))
    ) {
      return { mbt: "String" }
    }
    if (s === "Input" && (meta?.typeAliasModule === "effect/http/UrlParams" || ctx?.modSpec === "effect/http/Url") && (pkgName === "Http" || canDependOn(pkgName, "Http"))) {
      return { mbt: `${httpPfx}UrlParams` }
    }
    if (s === "Input" && meta?.typeAliasModule === "effect/http/Headers" && (pkgName === "Http" || canDependOn(pkgName, "Http"))) {
      return { mbt: `${httpPfx}Headers` }
    }
    if (pos === "in" && s === "Input" && ctx?.modSpec === "effect/cluster/Snowflake") {
      return { mbt: "String" }
    }
    if (pos === "in" && s === "PathInput" && (pkgName === "HttpApi" || pkgName === "Http")) {
      return { mbt: "String" }
    }
    if (
      pos === "in" &&
      s === "Word" &&
      (meta?.typeAliasModule?.endsWith("/ChildProcess") ||
        ctx?.modSpec?.endsWith("/ChildProcess") ||
        meta?.typeAliasModule?.endsWith("/CommandLine") ||
        ctx?.modSpec?.endsWith("/CommandLine"))
    ) {
      return { mbt: "String" }
    }
    if (pos === "in" && /^keyof\s+[A-Za-z_$][\w$.<>]*$/.test(s)) {
      return { mbt: "String" }
    }
    if (pos === "in" && /^(?:Buffer|ArrayBufferView|Uint8Array)(?:<[\s\S]+>)?$/.test(s)) {
      return { mbt: "Bytes" }
    }
    if (pos === "in" && (s === "MIMEType" || s === "RequestInfo")) {
      return { mbt: "String" }
    }
    if (
      (s === "Info" || s === "File.Info") &&
      (pkgName === "FileSystem" || (pos === "in" && pkgName === "Http" && canDependOn(pkgName, "FileSystem")))
    ) {
      if (pkgName === "FileSystem") {
        const oq = ensureOpaque("FileInfo", "", ctx, s, pos)
        return { mbt: oq.mbt, isOpaqueFallback: false }
      }
      return { mbt: `${fsPfx}FileInfo` }
    }
    if (pkgName === "Path" && ctx?.modSpec === "effect/Path") {
      if (s === "URL") {
        const oq = ensureOpaque("FileUrl", "", ctx, s, pos)
        return { mbt: oq.mbt, isOpaqueFallback: false }
      }
      if (s === "Parsed" || s === "Path.Parsed") {
        const oq = ensureOpaque("ParsedPath", "", ctx, s, pos)
        return { mbt: oq.mbt, isOpaqueFallback: false }
      }
    }
    if (pkgName === "Process" && (s === "ExitCode" || s === "ChildProcessSpawner.ExitCode")) {
      return { mbt: "Int32", needsConversion: pos === "out" }
    }
    if (pos === "in" && (pkgName === "Crypto" || pkgName === "Jose") && (s === "Algorithm" || s === "Digest.Algorithm")) {
      return { mbt: "String" }
    }
    if (pos === "in" && pkgName === "Ai" && s === "RawInput") {
      return { mbt: "Prompt" }
    }
    if (pos === "in" && (pkgName === "HttpApi" || pkgName === "Cluster" || pkgName === "Workflow") && /^(?:EndpointIdentifier|GroupIdentifier|Identifier)$/.test(s)) {
      return { mbt: "String" }
    }
    if (pos === "in" && pkgName === "HttpApi" && s === "Identifiers") {
      return { mbt: "Array[String]", isArray: true, innerMapped: { mbt: "String" }, needsConversion: true }
    }
    if (pos === "in" && (pkgName === "AiOpenai" || pkgName === "AiAnthropic" || pkgName === "AiOpenrouter") && /^(?:HttpClient\.)?With(?:<[\s\S]+>)?$/.test(s)) {
      return { mbt: "@Http.HttpClient" }
    }
    if (pos === "in" && pkgName === "SqlD1" && s === "Statements") {
      return { mbt: "Array[@Sql.Fragment]", isArray: true, innerMapped: { mbt: "@Sql.Fragment" }, needsConversion: true }
    }
    if ((pos === "in" && s === "TemplateStringsArray") || (s === "Path" && ctx?.modSpec === "effect/ConfigProvider")) {
      return { mbt: "Array[String]", isArray: true, innerMapped: { mbt: "String" }, needsConversion: true }
    }
    if (
      pkgName === "Vitest" &&
      pos === "in" &&
      !ctx?.inFn &&
      !ctx?.inOptionField &&
      /^(?:BeforeAllListener|AfterAllListener|BeforeEachListener|AfterEachListener|AroundAllListener|AroundEachListener|OnTestFailedHandler|OnTestFinishedHandler|SuiteFactory|TestFunction)(?:<[\s\S]+>)?$/.test(s)
    ) {
      return { mbt: "() -> Unit", isFn: true, arity: 0, retMapped: { mbt: "Unit" } }
    }
    // Q3: Closed string-literal unions reported via IR v4 `stringLiteralMembers` (covers named TS aliases whose typeStr is the alias name)
    if (Array.isArray(meta?.stringLiteralMembers) && meta.stringLiteralMembers.length >= 2) {
      const litParts = meta.stringLiteralMembers.map((v) => JSON.stringify(v))
      const curatedMeta = lookupCuratedEnum(litParts, meta.typeAliasName)
      if (curatedMeta) return curatedMeta
      const autoMeta = tryAutoNamedEnum(litParts, meta, ctx)
      if (autoMeta) return autoMeta
      return { mbt: "String", allowedLiterals: litParts }
    }
    if (ctx?.specializedTypeVars?.has(s)) {
      return mapCoreType(ctx.specializedTypeVars.get(s), pos, fallbackHint, ctx)
    }
    if ((s === "E" && ctx?.outerUsesPolyE) || (s === "R" && ctx?.allowOuterR)) {
      return { mbt: s, isTypeVar: true }
    }
    if (ctx?.activeTypeVars?.has(s) || ctx?.candidateTypeVars?.has(s)) {
      const canBind =
        (pos === "in" && !ctx?.inFn && !ctx?.inOptionField) ||
        (ctx?.allowBindInFnRet && pos === "out") ||
        (ctx?.allowBindInFnArg && pos === "in") ||
        (s === "E" && Boolean(ctx?.allowOuterE))
      if (ctx.activeTypeVars.has(s)) {
        const mbtVar = ctx.activeTypeVars.get(s)
        if (canBind) {
          ctx.boundInputTypeVars.add(mbtVar)
          return { mbt: mbtVar, isTypeVar: true }
        }
        if (ctx.boundInputTypeVars.has(mbtVar)) {
          return { mbt: mbtVar, isTypeVar: true }
        }
        return mapUnknown(fallbackHint, ctx)
      }
      if (canBind) {
        const mbtVar = allocateTypeVar(s, ctx)
        if (mbtVar) {
          ctx.activeTypeVars.set(s, mbtVar)
          ctx.boundInputTypeVars.add(mbtVar)
          return { mbt: mbtVar, isTypeVar: true }
        }
      }
      return mapUnknown(fallbackHint, ctx)
    }
    if (/^[A-Z]\d*$/.test(s)) {
      return mapUnknown(fallbackHint, ctx)
    }
    if (s === "string") return { mbt: "String" }
    if (s === "boolean") return { mbt: "Bool" }
    if (s === "void" || s === "undefined" || s === "never" || s === "null") return { mbt: "Unit" }
    // Q2: Default `number` -> `Double` symmetrically; `Int32` only via curated INT32_PARAM_TABLE (or int-literal union)
    if (s === "number") {
      if (ctx?.forceInt32) return { mbt: "Int32", needsConversion: pos === "out" }
      return { mbt: "Double" }
    }
    // 9A: Int64 input MUST normalize via ffi_i64_out (`BigInt.asIntN(64, x)`)
    if (s === "bigint") return { mbt: "Int64", needsConversion: pos === "in" }
    // effect/http/HttpBody exports class subclasses (`Empty`, `Raw`, `Uint8Array`, `FormData`, `Stream`)
    // that are ALL `HttpBody` instances (NOT globalThis.Uint8Array/Bytes!).
    if (
      pos === "out" &&
      ctx?.modSpec === "effect/http/HttpBody" &&
      (s === "Uint8Array" || s === "Raw" || s === "Empty" || s === "FormData" || s === "Stream")
    ) {
      const oq = ensureOpaque("HttpBody", "", ctx, s, "out")
      return { mbt: oq.mbt, isOpaqueFallback: false }
    }
    if (s === "Uint8Array") return { mbt: "Bytes" }
    // B5: JS Date <-> @Data.Utc via ffi_date_from_utc / ffi_utc_from_date
    if (s === "Date") {
      if (pkgName === "Data") return { mbt: "Utc", isJsDate: true, needsConversion: true }
      if (canDependOn(pkgName, "Data")) return { mbt: "@Data.Utc", isJsDate: true, needsConversion: true }
      return { mbt: "Double", isJsDateMillis: true, needsConversion: true }
    }
    // B6: Qualified Duration names only (never bare `"Input"`)
    if (s === "Duration.Input" || s === "DurationInput") {
      return { mbt: `${effPfx}Duration`, isDurationInput: true }
    }
    if (s === "Duration.Duration" || (s === "Duration" && ctx?.modSpec === "effect/Duration")) {
      return { mbt: `${effPfx}Duration`, isDurationInput: Boolean(ctx?.allowDurationInput) }
    }
    // Q3: Curated single-name alias (e.g. Concurrency, LogLevel)
    const curatedSingle = lookupCuratedEnum(null, s.includes(".") ? s.split(".").pop() : s)
    if (curatedSingle) return curatedSingle

    if (isStringLiteral(s)) return { mbt: "String" }

    // B10: URL-only input / output converts via ffi_url_from_string / ffi_url_to_string
    if (s === "URL") return { mbt: "String", isJsUrl: true, needsConversion: true }

    const unionParts = splitTop(s, "|").map((p) => unwrapOuterType(p))
    if (unionParts.length === 1) {
      // Phase 10: Branded primitive intersections (`string & Brand<...>`, `number & Brand<...>`, `B & EnsureSingleBrandKey<B>`)
      const interParts = splitTop(s, "&").map((p) => unwrapOuterType(p))
      if (interParts.length > 1) {
        const head = interParts[0]
        if (head === "string" || ctx?.specializedTypeVars?.get(head) === "string") {
          return { mbt: "String" }
        }
        if (head === "number") {
          return ctx?.forceInt32 ? { mbt: "Int32", needsConversion: pos === "out" } : { mbt: "Double" }
        }
        if (head === "bigint") {
          return { mbt: "Int64", needsConversion: pos === "in" }
        }
      }
    }
    if (unionParts.length > 1) {
      // Q3: Curated shared enums by sorted canonical member set
      const curated = lookupCuratedEnum(unionParts, meta?.typeAliasName)
      if (curated) return curated

      // B10: `string | URL` (or `string | URL | UrlObject`) on input accepts String directly
      if (pos === "in" && unionParts.includes("string") && unionParts.includes("URL")) {
        return { mbt: "String" }
      }

      // Q3: Auto-generate enum ONLY for named TS string-literal union aliases owned by this package
      const autoEnum = tryAutoNamedEnum(unionParts, meta, ctx)
      if (autoEnum) return autoEnum

      // Open unions `Model | (string & {})` or inline string-literal unions -> String (with doc hint for closed inline literals)
      if (unionParts.every((p) => isStringLiteral(p) || p === "string" || p === "string & {}")) {
        const isClosed = unionParts.every(isStringLiteral)
        return isClosed ? { mbt: "String", allowedLiterals: unionParts } : { mbt: "String" }
      }
      if (unionParts.every((p) => /^-?\d+$/.test(p))) {
        return { mbt: "Int32", needsConversion: pos === "out" }
      }
      if (pos === "in" && unionParts.includes("Redacted<string>") && unionParts.includes("string")) {
        if (pkgName === "Providers") return { mbt: "Redacted[String]" }
        if (canDependOn(pkgName, "Providers")) return { mbt: "@Providers.Redacted[String]" }
        const oq = ensureOpaque("RedactedSecret", "", ctx)
        return { mbt: oq.mbt, isOpaqueFallback: oq.isOpaqueFallback }
      }
      if (pos === "in" && unionParts.includes("Uint8Array") && unionParts.includes("string")) return { mbt: "String" }
      if (pos === "in" && unionParts.includes("string") && unionParts.includes("symbol")) return { mbt: "String" }
      if (pos === "in" && unionParts.includes("string") && unionParts.some((u) => u === "TimeZone" || u === "Function" || u === "RegExp" || /^Effect<string\b/.test(u) || /^InetAddressParts</.test(u))) {
        return { mbt: "String" }
      }
      if (pos === "in" && unionParts.includes("number") && (unionParts.includes("TestOptions") || unionParts.some((u) => u.startsWith("{")) || pkgName === "Vitest")) {
        return { mbt: "Double" }
      }
      if (pos === "in" && unionParts.some((u) => /^readonly\s+string\[\]$|^ReadonlyArray<string>$/.test(u)) && unionParts.some((u) => u.startsWith("{"))) {
        return { mbt: "Array[String]", isArray: true, innerMapped: { mbt: "String" }, needsConversion: true }
      }
      if (
        pos === "in" &&
        unionParts.length === 2 &&
        unionParts.includes("string") &&
        unionParts.some((u) => u === "Fragment" || u === "Statement.Fragment") &&
        (pkgName === "Sql" || canDependOn(pkgName, "Sql"))
      ) {
        return { mbt: pkgName === "Sql" ? "Fragment" : "@Sql.Fragment" }
      }
      if (
        pos === "in" &&
        unionParts.length === 2 &&
        unionParts.some((u) => /^readonly\s+unknown\[\]$|^ReadonlyArray<unknown>$/.test(u)) &&
        unionParts.some((u) => /^(?:Readonly)?Record<string,\s*(?:readonly\s+unknown\[\]|ReadonlyArray<unknown>)>$/.test(u))
      ) {
        return { mbt: "Array[String]", isArray: true, innerMapped: { mbt: "String" }, needsConversion: true }
      }
      if (
        pos === "in" &&
        unionParts.length === 2 &&
        unionParts.includes("string") &&
        unionParts.includes("number") &&
        (ctx?.modSpec === "effect/http/Url" || ctx?.modSpec === "effect/SemVer")
      ) {
        return { mbt: "String" }
      }
      if (pos === "in" && ctx?.modSpec === "effect/Effect" && unionParts.length === 2 && unionParts.includes("Input") && unionParts.some((u) => u.includes("=>"))) {
        return { mbt: `${effPfx}Duration`, isDurationInput: true }
      }
      if (pos === "in" && unionParts.includes("Date") && unionParts.includes("number")) return { mbt: "Double" }
      if (pos === "in" && unionParts.length === 2 && unionParts.includes("number") && unionParts.includes("bigint")) {
        return { mbt: "Int64", needsConversion: true }
      }
      if (unionParts.length === 2) {
        // Handle `T | T[]` / `T | readonly T[]` / `T | Array<T>` / `T | ReadonlyArray<T>` / `T | readonly [T, ...T[]]` explicitly:
        // on output (`pos === "out"`), JS may return a bare scalar `T` (e.g. `searchParamsFromURL` returning `string | string[]`),
        // so coerce scalars via `Array.isArray(v) ? v : [v]` before `Array::from_fixed_array`!
        const extractArrElem = (u) => {
          const m1 = /^(?:ReadonlyArray|Array|NonEmptyReadonlyArray|NonEmptyArray)<([\s\S]+)>$/.exec(u)
          if (m1) return unwrapOuterType(m1[1].trim())
          const mNe = /^(?:readonly\s+)?\[([\s\S]+)\]$/.exec(u)
          if (mNe) {
            const parts = splitTop(mNe[1], ",")
            if (parts.length === 2) {
              const p0 = unwrapOuterType(parts[0].trim())
              const p1m = /^\.\.\.\s*([\s\S]+)\[\]$/.exec(parts[1].trim())
              if (p1m && unwrapOuterType(p1m[1].trim()) === p0) return p0
            }
          }
          const m2 = /^(?:readonly\s+)?(.+)\[\]$/.exec(u)
          if (m2 && !m2[1].includes("]") && splitTop(m2[1], "|").length === 1) return unwrapOuterType(m2[1].trim())
          return null
        }
        for (let i = 0; i < 2; i++) {
          const arrElem = extractArrElem(unionParts[i])
          const scalar = unwrapOuterType(unionParts[1 - i])
          if (arrElem && arrElem === scalar) {
            const inner = mapCoreType(arrElem, pos, `${fallbackHint}Item`, ctx)
            if (inner && !inner.isFn) {
              return {
                mbt: `Array[${inner.mbt}]`,
                isArray: true,
                innerMapped: inner,
                coerceScalarToArray: pos === "out",
                needsConversion: true,
              }
            }
          }
        }
      }
      if (pos === "in" && unionParts.length === 2) {
        const schedPart = unionParts.find((u) => /^(?:Schedule\.)?Schedule<[\s\S]+>$/.test(u))
        const fnPart = unionParts.find((u) => u !== schedPart && u.includes("=>"))
        if (schedPart && fnPart && (pkgName === "Schedule" || canDependOn(pkgName, "Schedule"))) {
          const sm = mapCoreType(schedPart, pos, fallbackHint, ctx)
          if (sm && !sm.isFn && !sm.isSyntheticFallback) return sm
        }
        const iterPart = unionParts.find((u) => /^Iterable<([\s\S]+)>$/.test(u))
        const otherPart = unionParts.find((u) => u !== iterPart)
        if (iterPart && otherPart) {
          const iterInner = /^Iterable<([\s\S]+)>$/.exec(iterPart)[1].trim()
          if (iterInner === unwrapOuterType(otherPart)) {
            const inner = mapCoreType(iterInner, pos, `${fallbackHint}Item`, ctx)
            if (inner && !inner.isFn) {
              return { mbt: `Array[${inner.mbt}]`, isArray: true, innerMapped: inner, needsConversion: true }
            }
          }
        }
      }
    }

    // Q5.2 + Phase 10: Mechanical callbacks in input positions (reject synthetic *FRet/*FArg fallbacks, allow real named opaques & type-var binding)
    if (pos === "in" && !ctx?.inFn && !ctx?.inOptionField) {
      const hasSyntheticFallback = (m) => {
        if (!m) return false
        return Boolean(
          m.isSyntheticFallback ||
            hasSyntheticFallback(m.innerMapped) ||
            hasSyntheticFallback(m.valMapped) ||
            hasSyntheticFallback(m.okMapped) ||
            hasSyntheticFallback(m.errMapped) ||
            hasSyntheticFallback(m.baseMapped) ||
            hasSyntheticFallback(m.elem0) ||
            hasSyntheticFallback(m.elem1) ||
            hasSyntheticFallback(m.aMapped),
        )
      }
      const fnCtx = { ...ctx, inFn: true, forceInt32: false, flags: { hasUnusableFallbackER: false } }
      const commitFn = (res) => {
        if (fnCtx.flags.hasUnusableFallbackER && ctx?.flags) {
          ctx.flags.hasUnusableFallbackER = true
        }
        return res
      }
      const mLazy = /^(?:Function\.)?LazyArg<([\s\S]+)>$/.exec(s)
      if (mLazy && !mLazy[1].includes("=>")) {
        const retM = mapCoreType(mLazy[1].trim(), "out", `${fallbackHint}Ret`, { ...fnCtx, allowBindInFnRet: true })
        if (retM && !retM.isFn && !hasSyntheticFallback(retM)) {
          return commitFn({ mbt: `() -> ${retM.mbt}`, isFn: true, arity: 0, retMapped: retM })
        }
      }
      const mPred = /^(?:Predicate\.)?Predicate<([\s\S]+)>$/.exec(s)
      if (mPred && !mPred[1].includes("=>")) {
        const argM = mapCoreType(mPred[1].trim(), "in", `${fallbackHint}Arg`, { ...fnCtx, allowBindInFnArg: true })
        if (argM && !argM.isFn && !hasSyntheticFallback(argM)) {
          return commitFn({ mbt: `(${argM.mbt}) -> Bool`, isFn: true, arity: 1, argMapped: argM, retMapped: { mbt: "Bool" }, isPredicate: true })
        }
      }
      const mRef = /^(?:Predicate\.)?Refinement<([\s\S]+)>$/.exec(s)
      if (mRef && !mRef[1].includes("=>")) {
        const rArgs = splitTop(mRef[1], ",")
        if (rArgs.length >= 1) {
          const argM = mapCoreType(rArgs[0].trim(), "in", `${fallbackHint}Arg`, { ...fnCtx, allowBindInFnArg: true })
          if (argM && !argM.isFn && !hasSyntheticFallback(argM)) {
            return commitFn({ mbt: `(${argM.mbt}) -> Bool`, isFn: true, arity: 1, argMapped: argM, retMapped: { mbt: "Bool" }, isPredicate: true })
          }
        }
      }
      const mArrow0 = /^\(\s*\)\s*=>\s*([\s\S]+)$/.exec(s)
      if (mArrow0 && !mArrow0[1].includes("=>")) {
        const retM = mapCoreType(mArrow0[1].trim(), "out", `${fallbackHint}Ret`, { ...fnCtx, allowBindInFnRet: true })
        if (retM && !retM.isFn && !hasSyntheticFallback(retM)) {
          return commitFn({ mbt: `() -> ${retM.mbt}`, isFn: true, arity: 0, retMapped: retM })
        }
      }
      const mArrowN = /^\(([^()]+)\)\s*=>\s*([\s\S]+)$/.exec(s)
      if (mArrowN && !mArrowN[2].includes("=>")) {
        const pParts = splitTop(mArrowN[1], ",")
        const rawRet = mArrowN[2].trim()
        const isTypePred = /^[A-Za-z_$][\w$]*\s+is\s+[\s\S]+$/.test(rawRet)
        const argFnCtx = { ...fnCtx, allowBindInFnArg: true }
        const retFnCtx = { ...fnCtx, allowBindInFnRet: true }
        if (pParts.length === 1) {
          const pm = /^[A-Za-z_$][\w$]*\s*:\s*([\s\S]+)$/.exec(pParts[0].trim())
          if (pm && !pm[1].includes("=>")) {
            const argM = mapCoreType(pm[1].trim(), "in", `${fallbackHint}Arg`, argFnCtx)
            const retM = isTypePred ? { mbt: "Bool" } : mapCoreType(rawRet, "out", `${fallbackHint}Ret`, retFnCtx)
            if (argM && retM && !argM.isFn && !retM.isFn && !hasSyntheticFallback(argM) && !hasSyntheticFallback(retM)) {
              return commitFn({
                mbt: `(${argM.mbt}) -> ${retM.mbt}`,
                isFn: true,
                arity: 1,
                argMapped: argM,
                retMapped: retM,
                isPredicate: retM.mbt === "Bool",
              })
            }
          }
        } else if (pParts.length === 2) {
          const pm0 = /^([A-Za-z_$][\w$]*)\s*:\s*([\s\S]+)$/.exec(pParts[0].trim())
          const pm1 = /^([A-Za-z_$][\w$]*)\s*:\s*([\s\S]+)$/.exec(pParts[1].trim())
          if (pm0 && pm1 && !pm0[2].includes("=>") && !pm1[2].includes("=>")) {
            const arg0 = mapCoreType(pm0[2].trim(), "in", `${fallbackHint}Arg0`, argFnCtx)
            const isIndexArg = pm1[2].trim() === "number" && /^(?:i|idx|index|n)$/.test(pm1[1])
            const arg1 = isIndexArg
              ? { mbt: "Int32", needsConversion: true }
              : mapCoreType(pm1[2].trim(), "in", `${fallbackHint}Arg1`, argFnCtx)
            const retM = isTypePred ? { mbt: "Bool" } : mapCoreType(rawRet, "out", `${fallbackHint}Ret`, retFnCtx)
            if (
              arg0 &&
              arg1 &&
              retM &&
              !arg0.isFn &&
              !arg1.isFn &&
              !retM.isFn &&
              !hasSyntheticFallback(arg0) &&
              !hasSyntheticFallback(arg1) &&
              !hasSyntheticFallback(retM)
            ) {
              return commitFn({
                mbt: `(${arg0.mbt}, ${arg1.mbt}) -> ${retM.mbt}`,
                isFn: true,
                arity: 2,
                arg0Mapped: arg0,
                arg1Mapped: arg1,
                retMapped: retM,
                isPredicate: retM.mbt === "Bool",
              })
            }
          }
        }
      }
    }

    const mOpt = /^(?:Option\.)?Option<([\s\S]+)>$/.exec(s)
    if (mOpt) {
      const inner = mapCoreType(mOpt[1].trim(), pos, `${fallbackHint}Value`, ctx)
      if (!inner) return undefined
      return {
        mbt: `${inner.mbt}?`,
        isEffectOption: true,
        needsConversion: true,
        innerMapped: inner,
      }
    }
    const mRes = /^(?:Result\.)?Result<([\s\S]+)>$/.exec(s)
    if (mRes) {
      const parts = splitTop(mRes[1], ",")
      if (parts.length === 1 || parts.length === 2) {
        const okMapped = mapCoreType(parts[0].trim(), pos, `${fallbackHint}Ok`, ctx)
        const errRaw = parts.length === 2 ? parts[1].trim() : "never"
        const errMapped = errRaw === "never"
          ? { mbt: `${effPfx}NoError` }
          : mapCoreType(errRaw, pos, `${fallbackHint}Error`, ctx)
        if (okMapped && errMapped) {
          return {
            mbt: `Result[${okMapped.mbt}, ${errMapped.mbt}]`,
            isEffectResult: true,
            needsConversion: true,
            okMapped,
            errMapped,
          }
        }
      }
    }

    const mRec = /^(?:ReadonlyRecord|Record)<string,\s*([\s\S]+)>$/.exec(s)
    if (mRec) {
      const recValRaw = mRec[1].trim()
      if (pos === "in" && /^\([^)]*\)\s*=>/.test(recValRaw)) return undefined
      const valM =
        pos === "in" && recValRaw === "unknown" && (pkgName === "Effect" || pkgName.startsWith("Sql") || pkgName === "Observe")
          ? { mbt: "Json", isJsonValue: true, needsConversion: true }
          : mapCoreType(recValRaw, pos, `${fallbackHint}Val`, ctx)
      if (valM && !valM.isFn) {
        return {
          mbt: `Map[String, ${valM.mbt}]`,
          isRecord: true,
          needsConversion: true,
          valMapped: valM,
        }
      }
    }

    // Q5.2 + Phase 10: Safe 2-element tuples (in & out) + fixed homogeneous numeric tuples (in -> Array[Double])
    {
      const mTup = /^(?:readonly\s+)?\[([^\[\]]+)\]$/.exec(s)
      if (mTup && !mTup[1].includes("...")) {
        const tParts = splitTop(mTup[1], ",")
        const stripLabel = (p) => {
          const lm = /^[A-Za-z_$][\w$]*\??\s*:\s*([\s\S]+)$/.exec(p.trim())
          return lm ? lm[1].trim() : p.trim()
        }
        if (tParts.length === 2) {
          const e0 = mapCoreType(stripLabel(tParts[0]), pos, `${fallbackHint}First`, ctx)
          const raw1 = stripLabel(tParts[1])
          const e1 =
            pos === "out" && ctx?.forceTuple2IndexInt32 && raw1 === "number"
              ? { mbt: "Int32", needsConversion: true }
              : pos === "in" && raw1 === "unknown"
                ? { mbt: "Json", isJsonValue: true, needsConversion: true }
                : mapCoreType(raw1, pos, `${fallbackHint}Second`, ctx)
          if (e0 && e1 && !e0.isFn && !e1.isFn && !e0.isOpaqueFallback && !e1.isOpaqueFallback) {
            return {
              mbt: `(${e0.mbt}, ${e1.mbt})`,
              isTuple2: true,
              elem0: e0,
              elem1: e1,
              needsConversion: true,
            }
          }
        } else if (pos === "in" && tParts.length >= 3 && tParts.every((p) => stripLabel(p) === "number")) {
          return {
            mbt: "Array[Double]",
            isArray: true,
            innerMapped: { mbt: "Double" },
            needsConversion: true,
          }
        }
      }
    }

    const mSet = pos === "in" ? /^(?:ReadonlySet|Set)<([\s\S]+)>$/.exec(s) : null
    if (mSet) {
      const inner = mapCoreType(mSet[1].trim(), pos, `${fallbackHint}Item`, ctx)
      if (inner && !inner.isFn) {
        return {
          mbt: `Array[${inner.mbt}]`,
          isArray: true,
          isJsSet: true,
          innerMapped: inner,
          needsConversion: true,
        }
      }
    }
    const mArr = /^(?:[\w.]+\.)?(?:ReadonlyArray|Array|NonEmptyReadonlyArray|NonEmptyArray)<([\s\S]+)>$/.exec(s)
    const mIter = (pos === "in" || ctx?.inFn) && !mArr ? /^Iterable<([\s\S]+)>$/.exec(s) : null
    const iterElem = mIter ? splitTop(mIter[1], ",")[0]?.trim() : null
    let nonEmptyTupleElem = null
    if (!mArr && !mIter && unionParts.length === 1) {
      const mNe = /^(?:readonly\s+)?\[([\s\S]+)\]$/.exec(s)
      if (mNe) {
        const parts = splitTop(mNe[1], ",")
        if (parts.length === 2) {
          const p0 = unwrapOuterType(parts[0].trim())
          const p1m = /^\.\.\.\s*([\s\S]+)\[\]$/.exec(parts[1].trim())
          if (p1m && unwrapOuterType(p1m[1].trim()) === p0) nonEmptyTupleElem = p0
        }
      }
    }
    let bracketInner = null
    if (!mArr && !mIter && !nonEmptyTupleElem && !s.startsWith("{") && unionParts.length === 1 && s.endsWith("[]")) {
      const rawPrefix = s.replace(/^readonly\s+/, "").slice(0, -2).trim()
      if (rawPrefix && (!rawPrefix.includes("]") || (rawPrefix.startsWith("(") && rawPrefix.endsWith(")")))) {
        bracketInner = unwrapOuterType(rawPrefix)
      }
    }
    const arrInnerRaw = mArr?.[1] ?? iterElem ?? nonEmptyTupleElem ?? bracketInner
    if (arrInnerRaw) {
      const inner = mapCoreType(arrInnerRaw.trim(), pos, `${fallbackHint}Item`, ctx)
      if (!inner || inner.isFn) return undefined
      // B1: ALWAYS `needsConversion: true` because MoonBit Array[T] is `{ buf, len }`, NEVER a raw JS Array!
      return {
        mbt: `Array[${inner.mbt}]`,
        isArray: true,
        innerMapped: inner,
        needsConversion: true,
      }
    }
    const mRed = /^Redacted(?:<|\.)(?:[\w.]*\.)?Redacted<([\s\S]+)>$|^Redacted<([\s\S]+)>$/.exec(s)
    if (mRed) {
      const inner = mapCoreType((mRed[1] ?? mRed[2]).trim(), pos, `${fallbackHint}Secret`, ctx)
      if (pkgName === "Providers") return { mbt: `Redacted[${inner?.mbt ?? "String"}]` }
      if (canDependOn(pkgName, "Providers")) return { mbt: `@Providers.Redacted[${inner?.mbt ?? "String"}]` }
      const oq = ensureOpaque("RedactedSecret", "", ctx)
      return { mbt: oq.mbt, isOpaqueFallback: oq.isOpaqueFallback }
    }

    // Map core Effect generic containers when inside own or higher DAG package
    const mapGenericArgMapped = (argRaw, kind) => {
      const tr = normalizeTsType(argRaw)
      if (tr === "any") return undefined
      if (tr === "never") {
        if (kind === "err") return { mbt: `${effPfx}NoError` }
        if (kind === "env" || kind === "rout") return { mbt: `${effPfx}NoEnv` }
        return { mbt: "Unit" }
      }
      if (tr === "_") {
        if (kind === "val" || kind === "in" || kind === "out") return { mbt: "Unit" }
        if (kind === "err") return { mbt: `${effPfx}NoError` }
        if (kind === "env" || kind === "rout") return { mbt: `${effPfx}NoEnv` }
      }
      // Phase 10: Unify unconstrained callback error/env type vars (`E2`, `EX`, `XE`, `R2`, `RX`, `XR`)
      // into the outer `E` / `R` when the outer return channel cleanly unions them (`E | E2`, `R | R2`).
      if (kind === "err" && ctx?.outerUsesPolyE && ctx?.outerErrVars?.has(tr)) {
        return { mbt: "E", isTypeVar: true }
      }
      if (kind === "env" && ctx?.allowOuterR && ctx?.outerEnvVars?.has(tr)) {
        return { mbt: "R", isTypeVar: true }
      }
      const isErrOrEnv = kind === "err" || kind === "env" || kind === "rout"
      const argCtx = {
        ...ctx,
        channelKind: kind,
        allowBindInFnRet: isErrOrEnv ? false : ctx?.allowBindInFnRet,
        allowBindInFnArg: isErrOrEnv ? false : ctx?.allowBindInFnArg,
      }
      const mapped = mapCoreType(tr, pos, fallbackHint, argCtx)
      if (argCtx.sawDryOpaque && ctx) ctx.sawDryOpaque = true
      if (mapped?.isFn) return undefined
      if (mapped?.isSyntheticFallback && isErrOrEnv) {
        if (ctx?.flags) ctx.flags.hasUnusableFallbackER = true
      }
      return mapped
    }
    const mapGenericArg = (argRaw, kind) => mapGenericArgMapped(argRaw, kind)?.mbt

    const mEff = /^(?:Effect\.)?Effect<([\s\S]+)>$/.exec(s)
    if (mEff && (pkgName === "Effect" || canDependOn(pkgName, "Effect"))) {
      const args = splitTop(mEff[1], ",")
      const aMapped = mapGenericArgMapped(args[0] ?? "void", "val")
      const eMapped = mapGenericArgMapped(args[1] ?? "never", "err")
      const rM = mapGenericArg(args[2] ?? "never", "env")
      if (aMapped && eMapped && rM) {
        const aNeedsConv = Boolean(
          aMapped.needsConversion ||
            aMapped.mbt === "Int64" ||
            aMapped.mbt === "UInt" ||
            aMapped.mbt === "UInt32",
        )
        const eNeedsDecode = Boolean(
          pos === "out" &&
            !ctx?.inFn &&
            (eMapped.isDomainError || eMapped.mbt === "Error" || eMapped.mbt === `${effPfx}UpstreamError`),
        )
        return {
          mbt: `${effPfx}Effect[${aMapped.mbt}, ${eMapped.mbt}, ${rM}]`,
          isEffectContainer: true,
          aMapped,
          eMapped,
          aNeedsConv,
          eNeedsDecode,
          needsConversion: aNeedsConv || eNeedsDecode,
        }
      }
    }
    const mLayer = /^(?:Layer\.)?Layer<([\s\S]+)>$/.exec(s)
    if (mLayer && (pkgName === "Effect" || canDependOn(pkgName, "Effect"))) {
      const args = splitTop(mLayer[1], ",")
      const oM = mapGenericArg(args[0] ?? "never", "rout")
      const eMapped = mapGenericArgMapped(args[1] ?? "never", "err")
      const iM = mapGenericArg(args[2] ?? "never", "env")
      if (oM && eMapped && iM) {
        const eNeedsDecode = Boolean(
          pos === "out" &&
            !ctx?.inFn &&
            (eMapped.isDomainError || eMapped.mbt === "Error" || eMapped.mbt === `${effPfx}UpstreamError`),
        )
        return {
          mbt: `${effPfx}Layer[${oM}, ${eMapped.mbt}, ${iM}]`,
          isLayerContainer: true,
          eMapped,
          eNeedsDecode,
          needsConversion: eNeedsDecode,
        }
      }
    }
    const mFiber = /^(?:Fiber\.)?Fiber<([\s\S]+)>$/.exec(s)
    if (mFiber && (pkgName === "Effect" || canDependOn(pkgName, "Effect"))) {
      const args = splitTop(mFiber[1], ",")
      const aM = mapGenericArg(args[0] ?? "unknown", "val")
      const eM = mapGenericArg(args[1] ?? "never", "err")
      if (aM && eM) return { mbt: `${effPfx}Fiber[${aM}, ${eM}]` }
    }
    const mStream = /^(?:Stream\.)?Stream<([\s\S]+)>$/.exec(s)
    if (mStream && (pkgName === "Stream" || canDependOn(pkgName, "Stream"))) {
      const args = splitTop(mStream[1], ",")
      const aMapped = mapGenericArgMapped(args[0] ?? "unknown", "val")
      const eMapped = mapGenericArgMapped(args[1] ?? "never", "err")
      const rM = mapGenericArg(args[2] ?? "never", "env")
      if (aMapped && eMapped && rM) {
        const aNeedsConv = Boolean(
          aMapped.needsConversion ||
            aMapped.mbt === "Int64" ||
            aMapped.mbt === "UInt" ||
            aMapped.mbt === "UInt32",
        )
        const eNeedsDecode = Boolean(
          pos === "out" &&
            !ctx?.inFn &&
            (eMapped.isDomainError || eMapped.mbt === "Error" || eMapped.mbt === `${effPfx}UpstreamError`),
        )
        return {
          mbt: `${streamPfx}Stream[${aMapped.mbt}, ${eMapped.mbt}, ${rM}]`,
          isStreamContainer: true,
          aMapped,
          eMapped,
          aNeedsConv,
          eNeedsDecode,
          needsConversion: aNeedsConv || eNeedsDecode,
        }
      }
    }
    const mSink = /^(?:Sink\.)?Sink<([\s\S]+)>$/.exec(s)
    if (mSink && (pkgName === "Stream" || canDependOn(pkgName, "Stream"))) {
      const args = splitTop(mSink[1], ",")
      const aMapped = mapGenericArgMapped(args[0] ?? "void", "val")
      const inM = mapGenericArg(args[1] ?? "unknown", "in")
      const eMapped = mapGenericArgMapped(args[3] ?? "never", "err")
      const rM = mapGenericArg(args[4] ?? "never", "env")
      if (aMapped && inM && eMapped && rM) {
        const aNeedsConv = Boolean(
          pos === "out" &&
            !ctx?.inFn &&
            (aMapped.needsConversion ||
              aMapped.mbt === "Int64" ||
              aMapped.mbt === "UInt" ||
              aMapped.mbt === "UInt32"),
        )
        const eNeedsDecode = Boolean(
          pos === "out" &&
            !ctx?.inFn &&
            (eMapped.isDomainError || eMapped.mbt === "Error" || eMapped.mbt === `${effPfx}UpstreamError`),
        )
        return {
          mbt: `${streamPfx}Sink[${aMapped.mbt}, ${inM}, ${eMapped.mbt}, ${rM}]`,
          isSinkContainer: true,
          aMapped,
          eMapped,
          aNeedsConv,
          eNeedsDecode,
          needsConversion: aNeedsConv || eNeedsDecode,
        }
      }
    }
    const mSched = /^(?:Schedule\.)?Schedule<([\s\S]+)>$/.exec(s)
    if (mSched && (pkgName === "Schedule" || canDependOn(pkgName, "Schedule"))) {
      const args = splitTop(mSched[1], ",")
      const oM = mapGenericArg(args[0] ?? "unknown", "out")
      const iM = mapGenericArg(args[1] ?? "unknown", "in")
      const eM = mapGenericArg(args[2] ?? "never", "err")
      const rM = mapGenericArg(args[3] ?? "never", "env")
      if (oM && iM && eM && rM) return { mbt: `${schedPfx}Schedule[${oM}, ${iM}, ${eM}, ${rM}]` }
    }
    const uiPfx = pkgName === "Ui" ? "" : "@Ui."
    const mUiRef = /^(?:(?:Renderer|Html|OpenTui)\.|import\("@effect\/ui\/Renderer"\)\.)?Ref<([\s\S]+)>$/.exec(s)
    if (mUiRef) {
      const elemM = mapGenericArg(splitTop(mUiRef[1], ",")[0] ?? "unknown", "val")
      if (elemM) return { mbt: `${uiPfx}ElemRef[${elemM}]` }
    }
    const mUiSub = /^(?:(?:Subscription|HtmlSubscription|OpenTuiSubscription)\.|import\("@effect\/ui\/Subscription"\)\.)?Subscription<([\s\S]+)>$/.exec(s)
    if (mUiSub) {
      const args = splitTop(mUiSub[1], ",")
      const msgM = mapGenericArg(args[0] ?? "unknown", "val")
      const rRaw = normalizeTsType(args[1] ?? "never")
      let rM = null
      if (!rRaw || rRaw === "never") {
        rM = `${effPfx}NoEnv`
      } else {
        const cleanR = rRaw.replace(/.*\./, "").replace(/<[\s\S]*>$/, "").trim()
        const singleSvc =
          !rRaw.includes("|") && cleanR
            ? (refService(cleanR) ?? localServices.get(localServicesByRaw.get(cleanR) ?? cleanR) ?? crossRef(cleanR))
            : null
        rM = singleSvc ? `${effPfx}Provided[${singleSvc.type}]` : mapGenericArg(rRaw, "env")
      }
      if (msgM && rM) return { mbt: `${uiPfx}SubItem[${msgM}, ${rM}]` }
    }
    const mUiCmd = /^(?:Command\.|import\("@effect\/ui\/Command"\)\.)?Command<([\s\S]+)>$/.exec(s)
    if (mUiCmd) {
      const args = splitTop(mUiCmd[1], ",")
      const msgM = mapGenericArg(args[0] ?? "unknown", "val")
      const rRaw = normalizeTsType(args[1] ?? "never")
      let rM = null
      if (!rRaw || rRaw === "never") {
        rM = `${effPfx}NoEnv`
      } else {
        const cleanR = rRaw.replace(/.*\./, "").replace(/<[\s\S]*>$/, "").trim()
        const singleSvc =
          !rRaw.includes("|") && cleanR
            ? (refService(cleanR) ?? localServices.get(localServicesByRaw.get(cleanR) ?? cleanR) ?? crossRef(cleanR))
            : null
        rM = singleSvc ? `${effPfx}Provided[${singleSvc.type}]` : mapGenericArg(rRaw, "env")
      }
      if (msgM && rM) return { mbt: `${uiPfx}IssuedCmd[${msgM}, ${rM}]` }
    }
    const mState = /^(?:[\w.]+\.)?(Queue|PubSub|SubscriptionRef|SynchronizedRef|TxRef|Deferred|Pool|FiberSet|Cache|FiberMap)<([\s\S]+)>$/.exec(s)
    if (mState && (pkgName === "State" || canDependOn(pkgName, "State"))) {
      const cname = mState[1]
      const arity = STATE_GENERIC_CONTAINERS[cname]
      const args = splitTop(mState[2], ",")
      const mappedArgs = []
      let ok = true
      for (let i = 0; i < arity; i++) {
        const kind = i === arity - 1 && arity >= 2 ? "err" : "val"
        const gm = mapGenericArg(args[i] ?? (kind === "err" ? "never" : "unknown"), kind)
        if (!gm) { ok = false; break }
        mappedArgs.push(gm)
      }
      if (ok) return { mbt: `${statePfx}${cname}[${mappedArgs.join(", ")}]` }
    }
    // Phase 10 WS-1: In `effect/TxQueue`, `TxEnqueue<A>` and `TxDequeue<A>` are super-interfaces of `TxQueue`
    if (pkgName === "State" && ctx?.modSpec === "effect/TxQueue" && /^(?:TxQueue\.)?(?:TxEnqueue|TxDequeue)(?:<[\s\S]+>)?$/.test(s)) {
      const oq = ensureOpaque("TxQueue", "", ctx, "TxQueue", pos)
      return { mbt: oq.mbt, isOpaqueFallback: false }
    }
    const mDurDef = /^(?:DurableDeferred\.)?DurableDeferred<([\s\S]+)>$/.exec(s)
    if (mDurDef && (pkgName === "Workflow" || canDependOn(pkgName, "Workflow"))) {
      const args = splitTop(mDurDef[1], ",")
      const okM = mapGenericArg(args[0] ?? "unknown", "val")
      const errM = mapGenericArg(args[1] ?? "never", "err")
      if (okM && errM) return { mbt: `${workflowPfx}DurableDeferred[${okM}, ${errM}]` }
    }

    // Phase 10 WS-1: Map hand-written generic `#external` containers `Schema.Codec` and `Atom`/`Writable`
    const mSchema = /^(?:Schema\.)?(?:ConstraintCodec|Codec|Schema)<([\s\S]+)>$/.exec(s)
    if (mSchema && (pkgName === "Schema" || canDependOn(pkgName, "Schema"))) {
      const args = splitTop(mSchema[1], ",")
      const tM = mapGenericArg(args[0] ?? "unknown", "val")
      const eM = args[1] ? mapGenericArg(args[1], "val") : `${schemaPfx}Unknown`
      if (tM && eM) return { mbt: `${schemaPfx}Schema[${tM}, ${eM}]` }
    }
    const mDecoder = /^(?:Schema\.)?(?:ConstraintDecoder|Decoder)<([\s\S]+)>$/.exec(s)
    if (mDecoder && (pkgName === "Schema" || canDependOn(pkgName, "Schema"))) {
      const args = splitTop(mDecoder[1], ",")
      const tM = mapGenericArg(args[0] ?? "unknown", "val")
      if (tM) return { mbt: `${schemaPfx}Schema[${tM}, ${schemaPfx}Unknown]` }
    }
    const mWritable = /^(?:Atom\.)?Writable<([\s\S]+)>$/.exec(s)
    if (mWritable && (pkgName === "Atom" || canDependOn(pkgName, "Atom"))) {
      const args = splitTop(mWritable[1], ",")
      const rM = mapGenericArg(args[0] ?? "unknown", "val")
      const wM = mapGenericArg(args[1] ?? args[0] ?? "unknown", "val")
      if (rM && wM) return { mbt: `${atomPfx}Atom[${rM}, ${wM}]` }
    }
    const mAtom = /^(?:Atom\.)?Atom<([\s\S]+)>$/.exec(s)
    if (mAtom && (pkgName === "Atom" || canDependOn(pkgName, "Atom"))) {
      const args = splitTop(mAtom[1], ",")
      const aM = mapGenericArg(args[0] ?? "unknown", "val")
      if (aM) {
        if (pos === "in" && !ctx?.inFn && !ctx?.inOptionField && ctx?.taken) {
          const wVar = ["W", "W2", "W3", "T5", "T6"].find((c) => !ctx.taken.has(c))
          if (wVar) {
            ctx.taken.add(wVar)
            ctx.boundInputTypeVars.add(wVar)
            return { mbt: `${atomPfx}Atom[${aM}, ${wVar}]` }
          }
        }
        return { mbt: `${atomPfx}Atom[${aM}, ${atomPfx}ReadOnly]` }
      }
    }
    const mAsyncRes = /^(?:AsyncResult\.)?AsyncResult<([\s\S]+)>$/.exec(s)
    if (mAsyncRes && (pkgName === "Atom" || canDependOn(pkgName, "Atom"))) {
      const args = splitTop(mAsyncRes[1], ",")
      const aM = mapGenericArg(args[0] ?? "unknown", "val")
      const eM = mapGenericArg(args[1] ?? "never", "err")
      if (aM && eM) return { mbt: `${atomPfx}AsyncResult[${aM}, ${eM}]` }
    }
    const mAtomRef = /^(?:AtomRef\.)?(?:AtomRef|ReadonlyRef)<([\s\S]+)>$/.exec(s)
    if (mAtomRef && (pkgName === "Atom" || canDependOn(pkgName, "Atom"))) {
      const args = splitTop(mAtomRef[1], ",")
      const aM = mapGenericArg(args[0] ?? "unknown", "val")
      if (aM) return { mbt: `${atomPfx}AtomRef[${aM}]` }
    }
    const mCliCmd = /^(?:Command\.)?Command<([\s\S]+)>$/.exec(s)
    if (mCliCmd && pkgName === "Cli") {
      const args = splitTop(mCliCmd[1], ",")
      const eM = mapGenericArg(args[3] ?? "never", "err")
      const rM = mapGenericArg(args[4] ?? "never", "env")
      if (eM && rM) return { mbt: `Command[${eM}, ${rM}]` }
    }

    const named = cleanTypeName(s)
    // Q4: Map registered domain suberrors (e.g. NetAddressError inside Result<InetAddress, NetAddressError>)
    if (named && Object.hasOwn(ERROR_DECODER_REGISTRY, named)) {
      const errEntry = ERROR_DECODER_REGISTRY[named]
      if (errEntry.pkg === pkgName || canDependOn(pkgName, errEntry.pkg)) {
        const pfx = errEntry.pkg === pkgName ? "" : `@${errEntry.pkg}.`
        return {
          mbt: `${pfx}${errEntry.mbtType}`,
          isDomainError: true,
          errorEntry: errEntry,
          errorPfx: pfx,
          needsConversion: pos === "out",
        }
      }
    }
    if (named && Object.hasOwn(UI_KNOWN_MBT_SERVICES, named)) {
      const ref = refService(named)
      if (ref) return { mbt: ref.type, serviceInfo: ref }
    }
    if (s === "globalThis.Element" && (pkgName === "UiHtml" || canDependOn(pkgName, "UiHtml"))) {
      return { mbt: pkgName === "UiHtml" ? "DomElement" : "@UiHtml.DomElement" }
    }
    if (named && Object.hasOwn(UI_KNOWN_MBT_TYPES, named)) {
      const info = UI_KNOWN_MBT_TYPES[named]
      if (!info.excludePkgs?.includes(pkgName)) {
        const localName = info.local ?? named
        if (info.pkg === pkgName && (emittedTypes.has(localName) || handOverlay.types?.has(localName)) && !handOverlay.genericTypes?.has(localName)) {
          return { mbt: localName }
        }
        if (canDependOn(pkgName, info.pkg)) {
          return { mbt: info.type }
        }
      }
    }
    if (named && !["Record", "Omit", "Pick", "Partial", "Readonly", "Exclude", "Extract", "Promise", "Options"].includes(named)) {
      const oq = ensureOpaque(named, "", ctx, s, pos, meta)
      return { mbt: oq.mbt, isOpaqueFallback: oq.isOpaqueFallback }
    }
    const oq = ensureOpaque(fallbackHint || "Options", "", ctx, s, pos, meta)
    return { mbt: oq.mbt, isOpaqueFallback: oq.isOpaqueFallback, isSyntheticFallback: oq.isOpaqueFallback }
  }

  // B3 + B9: Never strip `?` from `Double?` or `Int64?`; always mark nullish options `needsConversion: true`
  const mapType = (rawType, pos, fallbackHandleHint, ctx = undefined, meta = undefined) => {
    const { optional, hasUndefined, hasNull, inner } = parseNullishUnion(rawType, meta?.nullable)
    const base = mapCoreType(inner, pos, fallbackHandleHint, ctx, meta)
    if (!base) return undefined
    if (optional) {
      return {
        ...base,
        mbt: base.isFn ? `(${base.mbt})?` : `${base.mbt}?`,
        optional: true,
        hasUndefined,
        hasNull,
        baseMapped: base,
        needsConversion: true,
      }
    }
    return base
  }

  const toJsExpr = (mbtExpr, mapped, depth = 0) => {
    if (!mapped) return `@ffi.js(${mbtExpr})`
    // B2 + B3: Nullish options (`T | undefined`, `T | null`, `Bool?`, `Double?`, `#external?`)
    if (mapped.optional && !mapped.isEffectOption) {
      const absent = mapped.hasNull && !mapped.hasUndefined ? "null" : "undefined"
      return marshalOptIn(mbtExpr, (v) => toJsExpr(v, mapped.baseMapped, depth + 1), {
        absent,
        varName: `_ov${depth}`,
      })
    }
    // 9A: Int64 input normalization (`BigInt.asIntN(64, x)`) & UInt/UInt32 (`x >>> 0`)
    if (mapped.mbt === "Int64") return marshalInt64In(mbtExpr)
    if (mapped.mbt === "UInt" || mapped.mbt === "UInt32") return marshalUIntIn(mbtExpr)
    // B5: JS Date conversion
    if (mapped.isJsDate) return marshalDateFromUtc(mbtExpr)
    if (mapped.isJsDateMillis) return `${ensureDateFromMsFfi()}(${mbtExpr})`
    // B10: URL-only input conversion
    if (mapped.isJsUrl) return marshalUrlFromString(mbtExpr)
    // Q3: Curated / generated enum -> JS string/number
    if (mapped.isCuratedEnum) return mapped.enumEntry.toJs(mbtExpr, mapped.enumPfx)
    if (mapped.isGeneratedEnum) return `@ffi.js(${mbtExpr}.to_string())`
    if (mapped.isJsonValue) return `@ffi.ffi_json_to_js(${mbtExpr})`
    if (mapped.isRecord) {
      return marshalMapIn(mbtExpr, (v) => toJsExpr(v, mapped.valMapped, depth + 1), {
        varName: `_mv${depth}`,
      })
    }
    if (mapped.isEffectOption) {
      return marshalEffectOptionIn(mbtExpr, (v) => toJsExpr(v, mapped.innerMapped, depth + 1), {
        varName: `_ov${depth}`,
      })
    }
    if (mapped.isEffectResult) {
      return marshalEffectResultIn(
        mbtExpr,
        (v) => toJsExpr(v, mapped.okMapped, depth + 1),
        (e) => toJsExpr(e, mapped.errMapped, depth + 1),
        { okVar: `_rv${depth}`, errVar: `_re${depth}` },
      )
    }
    if (mapped.isTuple2) {
      return marshalTuple2In(
        mbtExpr,
        (a) => toJsExpr(a, mapped.elem0, depth + 1),
        (b) => toJsExpr(b, mapped.elem1, depth + 1),
        { varName: `_tp${depth}` },
      )
    }
    // §1.3 Efficiency + Q1: Single-allocation FixedArray materialization (works for Array[T] & ArrayView[T])
    if (mapped.isArray) {
      if (mapped.isJsSet) {
        const arrExpr = mapped.innerMapped?.needsConversion
          ? `FixedArray::makei(${mbtExpr}.length(), fn(_ai${depth}) { ${toJsExpr(`${mbtExpr}[_ai${depth}]`, mapped.innerMapped, depth + 1)} })`
          : `FixedArray::makei(${mbtExpr}.length(), fn(_ai${depth}) { @ffi.js(${mbtExpr}[_ai${depth}]) })`
        return `@ffi.ffi_set_from_array(${arrExpr})`
      }
      if (mapped.innerMapped?.needsConversion) {
        return marshalArrayViewIn(mbtExpr, {
          elemToJs: (el) => toJsExpr(el, mapped.innerMapped, depth + 1),
          wrapJs: true,
          indexVar: `_ai${depth}`,
        })
      }
      return marshalArrayViewIn(mbtExpr, {
        asJsElem: false,
        wrapJs: true,
      })
    }
    if (mapped.isEffectContainer && mapped.aMapped && mapped.aNeedsConv && mapped.aMapped.mbt !== "Int32") {
      return `@ffi.ffi_map(@ffi.js(${mbtExpr}), fn(_ec${depth}) { let _ev${depth} : ${mapped.aMapped.mbt} = _ec${depth}.cast(); ${toJsExpr(`_ev${depth}`, mapped.aMapped, depth + 1)} })`
    }
    if (mapped.isStreamContainer && mapped.aMapped && mapped.aNeedsConv && mapped.aMapped.mbt !== "Int32") {
      return `@ffi.ffi_stream_map(@ffi.js(${mbtExpr}), fn(_sc${depth}) { let _sv${depth} : ${mapped.aMapped.mbt} = _sc${depth}.cast(); ${toJsExpr(`_sv${depth}`, mapped.aMapped, depth + 1)} })`
    }
    return `@ffi.js(${mbtExpr})`
  }

  const fromJsExpr = (jsExpr, mapped, depth = 0) => {
    if (!mapped || mapped.mbt === "Unit") return `ignore(${jsExpr})`
    // B2 + B3: ALL `T?` outputs (Bool?, Double?, Int64?, #external?, String?, Array?, T | null) go through ffi_is_nullish!
    if (mapped.optional && !mapped.isEffectOption) {
      if (mapped.baseMapped?.mbt === "Bool") {
        return unmarshalOptBoolOut(jsExpr, { varName: `_jb${depth}` })
      }
      return unmarshalOptOut(jsExpr, (v) => fromJsExpr(v, mapped.baseMapped, depth + 1), {
        checkNull: true,
        varName: `_jo${depth}`,
      })
    }
    // B2: Normalize JS boolean via ffi_to_bool
    if (mapped.mbt === "Bool") return unmarshalBoolOut(jsExpr)
    // 9A / Q2: Truncate Int32/UInt32 returns via `| 0`
    if (mapped.mbt === "Int32") return unmarshalInt32Out(jsExpr)
    if (mapped.mbt === "UInt" || mapped.mbt === "UInt32") return unmarshalUInt32Out(jsExpr)
    // B5: JS Date -> @Data.Utc
    if (mapped.isJsDate) return unmarshalUtcFromDate(jsExpr)
    if (mapped.isJsDateMillis) return `${ensureDateToMsFfi()}(${jsExpr})`
    // B10: JS URL -> String
    if (mapped.isJsUrl) return unmarshalUrlToString(jsExpr)
    // Q3: Curated / generated enum from JS
    if (mapped.isCuratedEnum) return mapped.enumEntry.fromJs(jsExpr, mapped.enumPfx)
    if (mapped.isGeneratedEnum) {
      return `${mapped.enumName}::from_string((${jsExpr}).cast()).unwrap_or(${mapped.enumName}::${mapped.defaultCtor})`
    }
    // Q4 + Round 2 (#1/#5): Decode domain suberror in Result / sync return positions via idempotent full-fidelity `from_raw`
    if (mapped.isDomainError) {
      return `${effPfx}decode_raw_error((${jsExpr}).cast(), ${mapped.errorPfx}${mapped.errorEntry.fromRawFn})`
    }
    if (mapped.isRecord) {
      return unmarshalMapOut(jsExpr, (v) => fromJsExpr(v, mapped.valMapped, depth + 1), {
        varName: `_mv${depth}`,
      })
    }
    if (mapped.isEffectOption) {
      return unmarshalEffectOptionOut(jsExpr, (v) => fromJsExpr(v, mapped.innerMapped, depth + 1), {
        varName: `_jo${depth}`,
      })
    }
    if (mapped.isEffectResult) {
      return unmarshalEffectResultOut(
        jsExpr,
        (v) => fromJsExpr(v, mapped.okMapped, depth + 1),
        (e) => fromJsExpr(e, mapped.errMapped, depth + 1),
        { varName: `_jr${depth}` },
      )
    }
    if (mapped.isTuple2) {
      return unmarshalTuple2Out(
        jsExpr,
        (a) => fromJsExpr(a, mapped.elem0, depth + 1),
        (b) => fromJsExpr(b, mapped.elem1, depth + 1),
        { varName: `_jt${depth}` },
      )
    }
    // B1: ALWAYS convert JS Array -> MoonBit Array[T] (NEVER raw `.cast()`!)
    if (mapped.isArray) {
      const arrJs = mapped.coerceScalarToArray ? `${ensureArrayFfi()}(${jsExpr})` : jsExpr
      if (mapped.innerMapped?.needsConversion) {
        return unmarshalArrayOut(arrJs, {
          elemFromJs: (el) => fromJsExpr(el, mapped.innerMapped, depth + 1),
          arrVar: `_ja${depth}`,
          indexVar: `_ji${depth}`,
        })
      }
      return unmarshalArrayOut(arrJs, {
        elemType: mapped.innerMapped.mbt,
        arrVar: `_ja${depth}`,
      })
    }
    // Opus F1: Decode nested Effect/Stream/Sink/Layer error channels (plus A-channel conversions) in return positions
    if (mapped.isEffectContainer && (mapped.aNeedsConv || mapped.eNeedsDecode)) {
      const effJs =
        mapped.aNeedsConv && mapped.aMapped
          ? `@ffi.ffi_map(${jsExpr}, fn(_ec${depth}) { let _ev${depth} : ${mapped.aMapped.mbt} = ${fromJsExpr(`_ec${depth}`, mapped.aMapped, depth + 1)}; @ffi.js(_ev${depth}) })`
          : jsExpr
      if (mapped.eNeedsDecode) {
        const baseEff = `${effPfx}unsafe_from_js(${effJs})`
        if (mapped.eMapped?.isDomainError) {
          return `${effPfx}Effect::decode_error_raw(${baseEff}, ${mapped.eMapped.errorPfx}${mapped.eMapped.errorEntry.fromRawFn})`
        }
        if (mapped.eMapped?.mbt === `${effPfx}UpstreamError`) {
          return `${effPfx}Effect::decode_upstream(${baseEff})`
        }
        return `${effPfx}Effect::decode_error_or_upstream_raw(${baseEff}, ${ensureUnionRawTryDecoder([])})`
      }
      return `(${effJs}).cast()`
    }
    if (mapped.isStreamContainer && (mapped.aNeedsConv || mapped.eNeedsDecode)) {
      const stJs =
        mapped.aNeedsConv && mapped.aMapped
          ? `@ffi.ffi_stream_map(${jsExpr}, fn(_sc${depth}) { let _sv${depth} : ${mapped.aMapped.mbt} = ${fromJsExpr(`_sc${depth}`, mapped.aMapped, depth + 1)}; @ffi.js(_sv${depth}) })`
          : jsExpr
      if (mapped.eNeedsDecode) {
        const dec = mapped.eMapped?.isDomainError
          ? ensureDomainErrJsDecoder(mapped.eMapped.errorEntry)
          : mapped.eMapped?.mbt === `${effPfx}UpstreamError`
            ? ensureUpstreamJsDecoder()
            : ensureUnionJsDecoder([])
        return `${streamPfx}unsafe_from_js(@ffi.ffi_stream_map_error(${stJs}, ${dec}))`
      }
      return `(${stJs}).cast()`
    }
    if (mapped.isSinkContainer && (mapped.aNeedsConv || mapped.eNeedsDecode)) {
      const skJs =
        mapped.aNeedsConv && mapped.aMapped
          ? `@ffi.ffi_sink_map(${jsExpr}, fn(_kc${depth}) { let _kv${depth} : ${mapped.aMapped.mbt} = ${fromJsExpr(`_kc${depth}`, mapped.aMapped, depth + 1)}; @ffi.js(_kv${depth}) })`
          : jsExpr
      if (mapped.eNeedsDecode) {
        const dec = mapped.eMapped?.isDomainError
          ? ensureDomainErrJsDecoder(mapped.eMapped.errorEntry)
          : mapped.eMapped?.mbt === `${effPfx}UpstreamError`
            ? ensureUpstreamJsDecoder()
            : ensureUnionJsDecoder([])
        return `${streamPfx}unsafe_sink_from_js(@ffi.ffi_sink_map_error(${skJs}, ${dec}))`
      }
      return `(${skJs}).cast()`
    }
    if (mapped.isLayerContainer && mapped.eNeedsDecode) {
      const baseLayer = `${effPfx}unsafe_layer_from_js(${jsExpr})`
      if (mapped.eMapped?.isDomainError) {
        return `${effPfx}Layer::decode_error_raw(${baseLayer}, ${mapped.eMapped.errorPfx}${mapped.eMapped.errorEntry.fromRawFn})`
      }
      if (mapped.eMapped?.mbt === `${effPfx}UpstreamError`) {
        return `${effPfx}Layer::decode_upstream(${baseLayer})`
      }
      return `${effPfx}Layer::decode_error_or_upstream_raw(${baseLayer}, ${ensureUnionRawTryDecoder([])})`
    }
    return `(${jsExpr}).cast()`
  }

  // ABI-safe direct extern "js" types via single source of truth (`scripts/abi.mjs`)
  const currentExternalHandles = () => {
    const s = new Set()
    for (const k of opaqueTypes.keys()) s.add(k)
    for (const [k, info] of localServices.entries()) {
      if (!info.isValueService && !valueServiceTypes.has(k)) s.add(k)
    }
    for (const k of handOverlay.externalTypes ?? []) {
      if (!handOverlay.genericTypes?.has(k)) s.add(k)
    }
    return s
  }

  const isDirectFfiParamType = (mbtType) => {
    if (!mbtType) return false
    const ext = currentExternalHandles()
    return abiIsDirectFfiType(mbtType, "in", ext) && isAllowedExternParam(mbtType, { externalTypes: ext })
  }

  const isDirectFfiReturnType = (mbtType) => {
    if (!mbtType) return false
    const ext = currentExternalHandles()
    return abiIsDirectFfiType(mbtType, "out", ext) && isAllowedExternReturn(mbtType, { externalTypes: ext })
  }

  const isPrimitiveOrLiteralConstraint = (c) => {
    if (["string", "boolean", "number", "bigint", "Uint8Array", "URL", "readonly string[]", "string[]"].includes(c)) {
      return true
    }
    const parts = splitTop(c, "|").map((p) => unwrapOuterType(p))
    if (parts.length > 1) {
      if (parts.every((p) => isStringLiteral(p) || p === "string" || p === "string & {}")) return true
      if (parts.every((p) => /^-?\d+$/.test(p))) return true
    }
    return false
  }

  const ERR_TP_NAME_RE = /^(?:E\d*|E[A-Z]\d*|[A-Z]E\d*|OutErr\d*|InErr\d*|Err\d*|Error)$/
  const ENV_TP_NAME_RE = /^(?:R\d*|R[A-Z]\d*|Env\d*|ROut\d*|RIn\d*|SR|RX|ReqR)$/
  const VAL_ALIAS_RE = /^(?:AX|XA|Z|RA|WS|OutElem\d*|OutDone\d*)$/

  const allocateTypeVar = (tsName, ctx) => {
    const isFree = (c) => !ctx.taken.has(c) && !opaqueTypes.has(c) && !emittedTypes.has(c)
    const kind = ctx?.channelKind
    let pool
    if (kind === "err") {
      pool = ["E", "E2", "E3", "E4", "E5"]
    } else if (kind === "env") {
      pool = ["R", "R2", "R3", "R4", "RIn", "ROut"]
    } else if (kind === "rout") {
      if (tsName === "A" && isFree("A")) pool = ["A"]
      else if (/^ROut\d*$/.test(tsName) && ctx?.allowOuterRIn) pool = ["ROut", "ROut2", "ROut3", "A", "B"]
      else pool = ["A", "B", "C", "ROut", "ROut2"]
    } else if (kind === "out") {
      pool = tsName === "Output" ? ["Out", "O", "A", "B", "C"] : ["O", "Out", "A", "B", "C"]
    } else if (kind === "in") {
      pool = tsName === "Input" || tsName === "In" ? ["In", "I", "B", "C"] : ["I", "In", "B", "C"]
    } else if (kind === "val") {
      if (/^[A-C]$/.test(tsName) && isFree(tsName)) pool = [tsName]
      else if (tsName === "Key") pool = ["K", "A", "B", "C"]
      else if (tsName === "Value") pool = ["V", "A", "B", "C"]
      else if (VAL_ALIAS_RE.test(tsName)) pool = ["A", "B", "C", "A2", "T", "U", "W"]
      else if (/^[A-Z]\d?$/.test(tsName) && tsName !== "E" && tsName !== "R" && isFree(tsName)) pool = [tsName]
      else pool = ["A", "B", "C", "A2", "T", "U", "W"]
    } else {
      if (tsName === "Key") pool = ["K", "T", "U", "W"]
      else if (tsName === "Value") pool = ["V", "T", "U", "W"]
      else if (/^[A-Z]\d?$/.test(tsName) && isFree(tsName)) pool = [tsName]
      else if (ERR_TP_NAME_RE.test(tsName)) pool = ["E", "E2", "E3", "E4"]
      else if (ENV_TP_NAME_RE.test(tsName)) pool = ["R", "R2", "R3", "RIn", "ROut"]
      else if (VAL_ALIAS_RE.test(tsName)) pool = ["A", "B", "C", "T", "U", "W"]
      else pool = ["T", "U", "W", "A", "B", "C", "K", "V", "X", "Y", "Z"]
    }
    const fullPool = [...pool, "T", "U", "W", "A", "B", "C", "K", "V", "X", "Y", "Z", "T1", "T2", "T3", "T4", "T5"]
    const picked = fullPool.find(isFree)
    if (picked) ctx.taken.add(picked)
    return picked
  }

  const deriveSelfParamName = (mapped, avoidSet = null) => {
    const eff = mapped?.optional && mapped?.baseMapped ? mapped.baseMapped : mapped
    let base = "value"
    if (eff?.isDurationInput) base = "duration"
    else if (eff?.isDateTimeInput) base = "input"
    else if (eff?.isByteSizeInput) base = "bytes"
    else if (eff?.isFn) base = "f"
    else if (eff?.isArray) base = "items"
    else if (eff?.isRecord) base = "record"
    else if (eff?.isTuple2) base = "pair"
    else if (eff?.isTypeVar) base = "value"
    else if (eff?.mbt) {
      const short = eff.mbt
        .replace(/\?$/, "")
        .replace(/\[[\s\S]*\]$/, "")
        .replace(/^@[^.]+\./, "")
      if (short === "String") base = "str"
      else if (short === "Bytes") base = "bytes"
      else if (short === "Bool") base = "flag"
      else if (short === "Int32" || short === "Int64" || short === "Double" || short === "UInt") base = "n"
      else if (short === "Unknown" || short === "Unit" || !short) base = "value"
      else if (short.endsWith("Self") && short.length > 4) base = ident(short.slice(0, -4))
      else base = ident(short)
    }
    if (!base || base === "self" || base === "self_") base = "value"
    if (!avoidSet?.has(base)) return base
    for (const fb of ["target", "input", "source", "subject", "item"]) {
      if (!avoidSet.has(fb)) return fb
    }
    let i = 1
    while (avoidSet.has(`${base}${i}`)) i++
    return `${base}${i}`
  }

  const makeTypeVarCtx = (
    tsTypeParams,
    {
      allowOuterE = false,
      allowOuterR = false,
      allowOuterRIn = false,
      allowDurationInput = false,
      modSpec = "",
      returnTypeStr = "",
      outerErrStr = "",
      outerErrResolved = "",
      outerEnvStr = "",
    } = {},
  ) => {
    const activeTypeVars = new Map()
    const specializedTypeVars = new Map()
    const allTpNames = new Set(
      (tsTypeParams ?? []).map((rawTp) => rawTp.split(/\s+extends\s+/)[0].trim()),
    )
    const unconstrainedTpNames = new Set()
    const rawCandidates = []
    for (const rawTp of tsTypeParams ?? []) {
      const extIdx = rawTp.indexOf(" extends ")
      const tpName = (extIdx >= 0 ? rawTp.slice(0, extIdx) : rawTp).trim()
      const constraint = extIdx >= 0 ? unwrapOuterType(rawTp.slice(extIdx + 9).trim()) : ""
      if (!constraint) unconstrainedTpNames.add(tpName)
      if (
        !/^[A-Z][A-Za-z0-9]{0,5}$/.test(tpName) &&
        tpName !== "Resource" &&
        !/^(?:OutElem|OutErr|OutDone|InElem|InErr|InDone|Output)\d*$/.test(tpName)
      ) {
        continue
      }

      // B10 + Phase 10 WS-1.3: Specialize `<T extends Concrete>` to `Concrete` when mappable & non-generic
      if (constraint) {
        if (modSpec === "effect/DateTime" && constraint === "Input") {
          specializedTypeVars.set(tpName, "DateTime.Input")
          continue
        }
        if (isPrimitiveOrLiteralConstraint(constraint)) {
          specializedTypeVars.set(tpName, constraint)
          continue
        }
        if (
          /^[A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)?$/.test(constraint) &&
          !allTpNames.has(constraint)
        ) {
          const clean = cleanTypeName(constraint)
          const knownConcrete =
            clean &&
            !NON_SPECIALIZABLE_CONSTRAINTS.has(clean) &&
            !RESERVED_TYPE_NAMES.has(clean) &&
            !handOverlay.genericTypes?.has(clean) &&
            (emittedTypes.has(clean) ||
              localServices.has(clean) ||
              (Object.hasOwn(UI_KNOWN_MBT_SERVICES, clean) && Boolean(refService(clean))) ||
              Object.hasOwn(CURATED_ENUM_ALIASES, clean) ||
              (Object.hasOwn(ERROR_DECODER_REGISTRY, clean) &&
                (ERROR_DECODER_REGISTRY[clean].pkg === pkgName || canDependOn(pkgName, ERROR_DECODER_REGISTRY[clean].pkg))))
          const usedInRet = new RegExp(`\\b${tpName}\\b`).test(returnTypeStr ?? "")
          if (knownConcrete && !usedInRet) {
            specializedTypeVars.set(tpName, constraint)
            continue
          }
        }
      }
      rawCandidates.push(tpName)
    }

    const probeCandidateSet = new Set(rawCandidates)
    const outerUsesPolyE = Boolean(
      allowOuterE &&
        classifyTsError(outerErrStr, { candidateTypeVars: probeCandidateSet }, outerErrResolved || null).mode === "poly",
    )

    const taken = new Set([
      ...RESERVED_TYPE_NAMES,
      ...emittedTypes,
      ...opaqueTypes.keys(),
      ...localServices.keys(),
      ...exportPascalNames,
      "D",
      "D2",
      "D3",
      "DT",
      "DT2",
      "BS",
      "BS2",
      "Self",
    ])
    if (outerUsesPolyE) taken.add("E")
    else if (!emittedTypes.has("E") && !localServices.has("E")) taken.delete("E")
    if (allowOuterR) taken.add("R")
    else if (!emittedTypes.has("R") && !localServices.has("R")) taken.delete("R")
    if (allowOuterRIn) taken.add("RIn")
    else if (!emittedTypes.has("RIn") && !localServices.has("RIn")) taken.delete("RIn")

    const candidateTypeVars = new Set()
    for (const tpName of rawCandidates) {
      if (tpName === "E" && outerUsesPolyE) continue
      if (tpName === "R" && allowOuterR) continue
      candidateTypeVars.add(tpName)
    }

    const outerErrVars = new Set()
    if (outerUsesPolyE && allowOuterR && outerErrStr) {
      const errParts = splitTop(outerErrStr, "|")
        .map((p) => unwrapOuterType(p.trim()))
        .filter((p) => p && p !== "never")
      if (errParts.length > 0 && errParts.every((p) => unconstrainedTpNames.has(p))) {
        for (const p of errParts) outerErrVars.add(p)
      }
    }
    const outerEnvVars = new Set()
    if (allowOuterR && outerEnvStr) {
      const envParts = splitTop(outerEnvStr, "|")
        .map((p) => unwrapOuterType(p.trim()))
        .filter((p) => p && p !== "never")
      for (const p of envParts) {
        if (unconstrainedTpNames.has(p)) outerEnvVars.add(p)
      }
    }
    return {
      activeTypeVars,
      candidateTypeVars,
      specializedTypeVars,
      taken,
      boundInputTypeVars: new Set(),
      allowOuterE,
      outerUsesPolyE,
      allowOuterR,
      allowOuterRIn,
      outerErrVars,
      outerEnvVars,
      allowDurationInput,
      modSpec,
      flags: { hasUnusableFallbackER: false },
    }
  }

  // Q1: Convert outermost parameter Array[T] -> ArrayView[T] ONLY (never nested, never callbacks/returns/externs)
  const outermostParamMbtType = (mapped) =>
    mapped?.isArray ? `ArrayView[${mapped.innerMapped.mbt}]` : mapped.mbt

  const hasOpaqueFallback = (m) => {
    if (!m) return false
    return Boolean(
      m.isOpaqueFallback ||
        hasOpaqueFallback(m.innerMapped) ||
        hasOpaqueFallback(m.valMapped) ||
        hasOpaqueFallback(m.okMapped) ||
        hasOpaqueFallback(m.errMapped) ||
        hasOpaqueFallback(m.baseMapped) ||
        hasOpaqueFallback(m.argMapped) ||
        hasOpaqueFallback(m.arg0Mapped) ||
        hasOpaqueFallback(m.arg1Mapped) ||
        hasOpaqueFallback(m.retMapped),
    )
  }

  const hasCallbackFallback = (m) => {
    if (!m) return false
    return Boolean(
      m.isOpaqueFallback ||
        m.isSyntheticFallback ||
        m.mbt === "Unknown" ||
        m.mbt === "@Schema.Unknown" ||
        hasCallbackFallback(m.innerMapped) ||
        hasCallbackFallback(m.valMapped) ||
        hasCallbackFallback(m.okMapped) ||
        hasCallbackFallback(m.errMapped) ||
        hasCallbackFallback(m.baseMapped) ||
        hasCallbackFallback(m.argMapped) ||
        hasCallbackFallback(m.arg0Mapped) ||
        hasCallbackFallback(m.arg1Mapped) ||
        hasCallbackFallback(m.retMapped),
    )
  }

  const mapCallbackOptionField = (f, cbBaseCtx, modShort) => {
    if (!f?.isCallback || !Array.isArray(f.cbParams) || !f.cbReturn) return undefined
    const arity = f.cbArity ?? f.cbParams.length
    if (arity < 0 || arity > 2) return undefined
    const cbCtx = {
      ...cbBaseCtx,
      inFn: true,
      inOptionField: true,
      forceInt32: false,
      allowExistingOpaque: true,
      sawDryOpaque: false,
      flags: { hasUnusableFallbackER: false },
    }
    const mapLeaf = (rawStr, pos, hint, meta) => {
      const trimmed = (rawStr ?? "").trim()
      if (/^\(\s*\)\s*=>\s*(?:void|undefined)$/.test(trimmed)) {
        return { mbt: "() -> Unit", isVoidThunk: true }
      }
      const m = mapType(trimmed, pos, hint, cbCtx, meta)
      if (!m || cbCtx.sawDryOpaque || cbCtx.flags.hasUnusableFallbackER || hasCallbackFallback(m)) return undefined
      if (m.isFn) return undefined
      if (m.isTypeVar && !cbBaseCtx?.boundInputTypeVars?.has(m.mbt)) return undefined
      return m
    }
    const argMappedList = []
    for (let ci = 0; ci < arity; ci++) {
      const cp = f.cbParams[ci]
      const rawParamStr = cp.optional && !/\bundefined\b/.test(cp.typeStr) ? `${cp.typeStr} | undefined` : cp.typeStr
      const am = mapLeaf(rawParamStr, "out", `${modShort}${pascal(f.name)}Arg${ci}`, {
        nullable: cp.nullable,
        isDurationInput: cp.isDurationInput,
        isDuration: cp.isDuration,
        isDateTimeInput: cp.isDateTimeInput,
        isByteSizeInput: cp.isByteSizeInput,
        typeAliasName: cp.typeAliasName,
        typeAliasModule: cp.typeAliasModule,
        stringLiteralMembers: cp.stringLiteralMembers,
      })
      if (!am || am.mbt === "Unit") return undefined
      argMappedList.push(am)
    }
    const retStr = (f.cbReturn.typeStr ?? "void").trim()
    const retM =
      retStr === "void" || retStr === "undefined"
        ? { mbt: "Unit" }
        : mapLeaf(retStr, "in", `${modShort}${pascal(f.name)}Ret`, {
            nullable: f.cbReturn.nullable,
            isDurationInput: f.cbReturn.isDurationInput,
            isDuration: f.cbReturn.isDuration,
            isDateTimeInput: f.cbReturn.isDateTimeInput,
            isByteSizeInput: f.cbReturn.isByteSizeInput,
            typeAliasName: f.cbReturn.typeAliasName,
            typeAliasModule: f.cbReturn.typeAliasModule,
            stringLiteralMembers: f.cbReturn.stringLiteralMembers,
          })
    if (!retM) return undefined
    const paramSig = argMappedList.map((a) => (a.isVoidThunk ? `(${a.mbt})` : a.mbt)).join(", ")
    const retSig = retM.mbt
    const baseObj = {
      mbt: `(${paramSig}) -> ${retSig}`,
      isFn: true,
      isCallbackOption: true,
      arity,
      retMapped: retM,
      isPredicate: retM.mbt === "Bool",
    }
    if (arity === 1) baseObj.argMapped = argMappedList[0]
    if (arity === 2) {
      baseObj.arg0Mapped = argMappedList[0]
      baseObj.arg1Mapped = argMappedList[1]
    }
    return baseObj
  }

  const mapOptionBagFields = (
    candidateFields,
    baseCtx,
    { modShort, scopeLabel, seenNames, isReqBag = false, requireAllRequiredFields = isReqBag, recordCallbackStats = true, allowExistingOpaque = false },
  ) => {
    const cloneCtxState = (src) => ({
      ...src,
      sawDryOpaque: false,
      taken: new Set(src?.taken ?? []),
      activeTypeVars: new Map(src?.activeTypeVars ?? []),
      boundInputTypeVars: new Set(src?.boundInputTypeVars ?? []),
      flags: { hasUnusableFallbackER: false },
    })
    const commitCtxState = (dst, src) => {
      dst.taken = src.taken
      dst.activeTypeVars = src.activeTypeVars
      dst.boundInputTypeVars = src.boundInputTypeVars
    }
    const isCleanField = (m, c) =>
      Boolean(m) && !c.sawDryOpaque && !c.flags.hasUnusableFallbackER && !hasOpaqueFallback(m)
    const dryCtx = {
      ...baseCtx,
      dryOpaque: true,
      allowExistingOpaque,
      inOptionField: !isReqBag,
      forceInt32: false,
      ...cloneCtxState(baseCtx),
    }
    const mappedFields = []
    const seenOptField = new Set(seenNames)
    let collision = false
    for (const f of candidateFields) {
      if (!isReqBag && f.typeStr.includes("=>") && !f.isCallback) continue
      dryCtx.inOptionField = isReqBag ? false : Boolean(f.optional) || !requireAllRequiredFields
      dryCtx.forceInt32 = UI_INT32_PARAM_TABLE.has(`${modShort}.${scopeLabel}.${f.name}`)
      const parsedF = parseNullishUnion(f.typeStr, f.nullable)
      const mapCoreWith = (targetCtx) => mapCoreType(parsedF.inner, "in", `${modShort}${pascal(f.name)}`, targetCtx, {
        isDurationInput: f.isDurationInput,
        isDuration: f.isDuration,
        isDateTimeInput: f.isDateTimeInput,
        isByteSizeInput: f.isByteSizeInput,
        typeAliasName: f.typeAliasName,
        typeAliasModule: f.typeAliasModule,
        stringLiteralMembers: f.stringLiteralMembers,
      })
      let usedCallbackFallback = false
      let fm
      let activeCtx = cloneCtxState(dryCtx)
      if (isReqBag) {
        fm = mapCoreWith(activeCtx)
        if (!isCleanField(fm, activeCtx) && f.isCallback) {
          const cbDry = cloneCtxState(dryCtx)
          const cbFm = mapCallbackOptionField(f, cbDry, modShort)
          if (isCleanField(cbFm, cbDry)) {
            fm = cbFm
            activeCtx = cbDry
            usedCallbackFallback = true
          }
        }
      } else {
        if (f.isCallback) {
          const cbDry = cloneCtxState(dryCtx)
          const cbFm = mapCallbackOptionField(f, cbDry, modShort)
          if (isCleanField(cbFm, cbDry)) {
            fm = cbFm
            activeCtx = cbDry
            usedCallbackFallback = true
          }
        }
        if (!fm) {
          activeCtx = cloneCtxState(dryCtx)
          fm = mapCoreWith(activeCtx)
        }
      }
      if (isCleanField(fm, activeCtx)) {
        commitCtxState(dryCtx, activeCtx)
      }
      let useJsonFallback = false
      if (!isCleanField(fm, activeCtx) && f.isJsonObject) {
        fm = { mbt: "Json", isJsonValue: true, needsConversion: true }
        useJsonFallback = true
      }
      if (!useJsonFallback && !isCleanField(fm, activeCtx)) continue
      if (fm.isFn && !isReqBag && !f.isCallback) continue
      const fnField = ident(f.name)
      if (seenOptField.has(fnField)) {
        collision = true
        break
      }
      seenOptField.add(fnField)
      const safeJsKey = /^[A-Za-z_$][\w$]*$/.test(f.name) ? (RESERVED_IDENT.has(f.name) ? `opt_${f.name}` : f.name) : fnField
      mappedFields.push({ rawKey: f.name, jsKey: safeJsKey, fnName: fnField, fm, parsedF, fMeta: f, requiredField: !f.optional, useJsonFallback, usedCallbackFallback })
    }
    const reqFieldCount = candidateFields.filter((f) => !f.optional).length
    const mappedReqCount = mappedFields.filter((mf) => mf.requiredField).length
    const reqBagComplete = !requireAllRequiredFields || mappedReqCount === reqFieldCount
    if (collision || mappedFields.length === 0 || !reqBagComplete) return null

    const outMbtParams = []
    const outDocNotes = []
    const commitCtx = {
      ...baseCtx,
      dryOpaque: false,
      sawDryOpaque: false,
      allowExistingOpaque,
      inOptionField: !isReqBag,
      forceInt32: false,
      flags: { hasUnusableFallbackER: false },
    }
    for (const mf of mappedFields) {
      commitCtx.inOptionField = isReqBag ? false : Boolean(mf.fMeta.optional) || !requireAllRequiredFields
      commitCtx.forceInt32 = UI_INT32_PARAM_TABLE.has(`${modShort}.${scopeLabel}.${mf.rawKey}`)
      const mapCommitCore = () =>
        mapCoreType(mf.parsedF.inner, "in", `${modShort}${pascal(mf.rawKey)}`, commitCtx, {
          isDurationInput: mf.fMeta.isDurationInput,
          isDuration: mf.fMeta.isDuration,
          isDateTimeInput: mf.fMeta.isDateTimeInput,
          isByteSizeInput: mf.fMeta.isByteSizeInput,
          typeAliasName: mf.fMeta.typeAliasName,
          typeAliasModule: mf.fMeta.typeAliasModule,
          stringLiteralMembers: mf.fMeta.stringLiteralMembers,
        })
      mf.fm = mf.useJsonFallback
        ? { mbt: "Json", isJsonValue: true, needsConversion: true }
        : isReqBag
          ? (mf.usedCallbackFallback ? mapCallbackOptionField(mf.fMeta, commitCtx, modShort) : mapCommitCore())
          : (mf.fMeta.isCallback ? mapCallbackOptionField(mf.fMeta, commitCtx, modShort) : null) ?? mapCommitCore()
      if (recordCallbackStats && mf.fMeta.isCallback) {
        emittedCallbackOptions.push({ pkg: pkgName, site: `${modShort}.${scopeLabel}`, field: mf.fnName, sig: mf.fm.mbt })
      }
      seenNames?.add(mf.fnName)
      const fieldMbt = mf.fm.isDurationInput
        ? `${effPfx}Duration`
        : mf.fm.isDateTimeInput
          ? `${dataPfx}DateTimeInput`
          : mf.fm.isByteSizeInput
            ? `${fsPfx}ByteSizeInput`
            : outermostParamMbtType(mf.fm)
      outMbtParams.push(mf.requiredField ? `${mf.fnName}~ : ${fieldMbt}` : `${mf.fnName}? : ${fieldMbt}`)
      if (mf.fm.allowedLiterals?.length) {
        outDocNotes.push(`- **Allowed \`${mf.fnName}\`**: ${mf.fm.allowedLiterals.map((l) => `\`${l}\``).join(" | ")}`)
      }
    }
    return {
      mappedFields,
      mbtParams: outMbtParams,
      extraDocNotes: outDocNotes,
      hasAnyRequired: mappedFields.some((mf) => mf.requiredField),
    }
  }

  const emitOptionPackExpr = (mappedFields, optFfiName) => {
    const marshalCbField = (pn, fm, typed = false) => {
      if (fm.arity === 0) {
        const retBody = fm.retMapped.mbt === "Unit"
          ? `{ ${pn}(); @ffi.ffi_undefined() }`
          : toJsExpr(`${pn}()`, fm.retMapped)
        return typed ? `fn() -> @ffi.Js { ${retBody} }` : `fn() { ${retBody} }`
      }
      if (fm.arity === 1 && fm.isPredicate) {
        return typed
          ? `fn(_fx : @ffi.Js) -> Bool { ${pn}(${fromJsExpr("_fx", fm.argMapped)}) }`
          : `fn(_fx) { ${pn}(${fromJsExpr("_fx", fm.argMapped)}) }`
      }
      if (fm.arity === 1) {
        const retBody = fm.retMapped.mbt === "Unit"
          ? `{ ${pn}(${fromJsExpr("_fx", fm.argMapped)}); @ffi.ffi_undefined() }`
          : toJsExpr(`${pn}(${fromJsExpr("_fx", fm.argMapped)})`, fm.retMapped)
        return typed ? `fn(_fx : @ffi.Js) -> @ffi.Js { ${retBody} }` : `fn(_fx) { ${retBody} }`
      }
      if (fm.arity === 2 && fm.isPredicate) {
        return typed
          ? `fn(_fx0 : @ffi.Js, _fx1 : @ffi.Js) -> Bool { ${pn}(${fromJsExpr("_fx0", fm.arg0Mapped)}, ${fromJsExpr("_fx1", fm.arg1Mapped)}) }`
          : `fn(_fx0, _fx1) { ${pn}(${fromJsExpr("_fx0", fm.arg0Mapped)}, ${fromJsExpr("_fx1", fm.arg1Mapped)}) }`
      }
      const retBody = fm.retMapped.mbt === "Unit"
        ? `{ ${pn}(${fromJsExpr("_fx0", fm.arg0Mapped)}, ${fromJsExpr("_fx1", fm.arg1Mapped)}); @ffi.ffi_undefined() }`
        : toJsExpr(`${pn}(${fromJsExpr("_fx0", fm.arg0Mapped)}, ${fromJsExpr("_fx1", fm.arg1Mapped)})`, fm.retMapped)
      return typed ? `fn(_fx0 : @ffi.Js, _fx1 : @ffi.Js) -> @ffi.Js { ${retBody} }` : `fn(_fx0, _fx1) { ${retBody} }`
    }
    return `${optFfiName}(${mappedFields
      .map((mf) => {
        if (mf.fm.isFn) {
          return mf.requiredField
            ? marshalCbField(mf.fnName, mf.fm, false)
            : `match ${mf.fnName} { Some(_cb) => @ffi.js(${marshalCbField("_cb", mf.fm, true)}); None => @ffi.ffi_undefined() }`
        }
        const isDirectHandle = mf.fm.isDurationInput || mf.fm.isDateTimeInput || mf.fm.isByteSizeInput
        if (mf.requiredField) {
          return isDirectHandle ? `@ffi.js(${mf.fnName})` : toJsExpr(mf.fnName, mf.fm)
        }
        return isDirectHandle
          ? `match ${mf.fnName} { Some(_ov) => @ffi.js(_ov); None => @ffi.ffi_undefined() }`
          : `match ${mf.fnName} { Some(_ov) => ${toJsExpr("_ov", mf.fm)}; None => @ffi.ffi_undefined() }`
      })
      .join(", ")})`
  }

  const buildParams = (params, modShort, expName, ctx, { reservedSelf = false, allowRestArray = false } = {}) => {
    const mbtParams = []
    const ffiParams = []
    const jsArgNames = []
    const jsCallArgs = []
    const callExprs = []
    const directCallExprs = []
    const directFfiParams = []
    const durTparams = []
    const extraDocNotes = []
    const seenPn = new Set(reservedSelf ? ["self"] : [])
    const paramMeta = []
    const opaqueInputCandidates = []
    let durIdx = 0
    let dtIdx = 0
    let bsIdx = 0

    for (let idx = 0; idx < (params ?? []).length; idx++) {
      const p = params[idx]
      if (p.isRest && !(allowRestArray && idx === params.length - 1)) return undefined
      const isSelfDuration =
        idx === 0 &&
        p.name === "self" &&
        !p.optional &&
        (p.typeStr?.trim() === "Duration" || p.typeStr?.trim() === "Duration.Duration" || (p.isDuration && !p.isDurationInput))
      const forceInt32 = UI_INT32_PARAM_TABLE.has(`${modShort}.${expName}.${p.name}`)
      const paramCtx = {
        ...ctx,
        allowDurationInput: isSelfDuration ? false : ctx.allowDurationInput,
        forceInt32,
        inOptionalParam: Boolean(p.optional),
        siteLabel: `${modShort}.${expName}(${p.name})`,
      }

      // Phase 10 WS-1.1 + Round 2: Expand optional option bags (up to 32 fields) and required/inline object bags (up to 12 fields)
      const unwrappedForBag = parseNullishUnion(p.typeStr, p.nullable).inner
      const candidateFields =
        Array.isArray(p.optionFields) && p.optionFields.length > 0
          ? p.optionFields
          : parseInlineOptionFields(unwrappedForBag)
      const isOptBag =
        p.optional &&
        candidateFields.length > 0 &&
        candidateFields.length <= 32 &&
        candidateFields.every((f) => f.optional)
      const isReqBag =
        !p.optional &&
        candidateFields.length > 0 &&
        candidateFields.length <= 12
      if (isOptBag || isReqBag) {
        const bagRes = mapOptionBagFields(candidateFields, paramCtx, {
          modShort,
          scopeLabel: expName,
          seenNames: seenPn,
          isReqBag,
          requireAllRequiredFields: isReqBag,
        })
        if (bagRes) {
          mbtParams.push(...bagRes.mbtParams)
          extraDocNotes.push(...bagRes.extraDocNotes)
          const optFfiName = allocOrReuseOptsFfi(bagRes.mappedFields, `ffi_opts_${snake(modShort)}_${ident(p.name)}`, { required: bagRes.hasAnyRequired })
          const packExpr = emitOptionPackExpr(bagRes.mappedFields, optFfiName)
          let pnOpt = ident(p.name)
          while (seenPn.has(pnOpt)) pnOpt += "_"
          seenPn.add(pnOpt)
          const safeRaw = /^[A-Za-z_$][\w$]*$/.test(p.name) ? p.name : pnOpt
          const rawJsName = RESERVED_IDENT.has(safeRaw) ? `arg_${safeRaw}` : safeRaw
          ffiParams.push(`${pnOpt} : @ffi.Js`)
          directFfiParams.push(`${pnOpt} : @ffi.Js`)
          jsArgNames.push(rawJsName)
          jsCallArgs.push(rawJsName)
          callExprs.push(packExpr)
          directCallExprs.push(packExpr)
          paramMeta.push({ name: p.name, optional: p.optional, isOptionsExpanded: true })
          continue
        }
      }

      const pMetaObj = {
        isDurationInput: p.isDurationInput,
        isDuration: p.isDuration,
        isDateTimeInput: p.isDateTimeInput,
        isByteSizeInput: p.isByteSizeInput,
        nullable: p.nullable,
        typeAliasName: p.typeAliasName,
        typeAliasModule: p.typeAliasModule,
        stringLiteralMembers: p.stringLiteralMembers,
        isJsonObject: p.isJsonObject,
        jsonRejectReason: p.jsonRejectReason,
      }
      const unwrappedParamInner = parseNullishUnion(p.typeStr, p.nullable).inner
      const isPureArrowStr = /^\([^)]*\)\s*=>/.test(unwrappedParamInner)
      // M2: Split non-JSON synthetic fallback names (e.g. OpenAiClientGenerated 16 Blob uploads vs 356 pure-JSON endpoints)
      // strictly using IR v7 `p.isJsonObject` so non-JSON endpoints never poison `::from_json` on pure-JSON endpoints.
      const fallbackParamHint =
        isPureArrowStr && p.name === "options"
          ? `${modShort}OptionsFn`
          : p.name === "options" && p.isJsonObject !== true
            ? `${modShort}OptionsHandle`
            : `${modShort}${pascal(p.name)}`
      const mapped = mapType(p.typeStr, "in", fallbackParamHint, paramCtx, pMetaObj)
      if (!mapped) return undefined
      if (p.isRest && !mapped.isArray) return undefined
      const targetHandle = mapped.optional && mapped.baseMapped ? mapped.baseMapped.mbt : mapped.mbt
      if (
        candidateFields.length > 0 &&
        /^[A-Z][A-Za-z0-9_]*$/.test(targetHandle) &&
        opaqueTypes.has(targetHandle)
      ) {
        opaqueInputCandidates.push({
          hName: targetHandle,
          fields: candidateFields,
          declMod: p.typeDeclModule ?? null,
          declName: p.typeDeclName ?? null,
          modSpec: ctx?.modSpec ?? "",
          paramName: p.name,
        })
      }

      // Q5.3 + Stage 10B-2: Use `self` for MoonBit first receiver parameter when TS param is `self`
      // (keep `self_` in extern "js"); for any non-receiver `self` parameter (idx > 0, service method, or optional),
      // derive a clean type-based parameter name instead of `self_`.
      const isSelfParam = !reservedSelf && idx === 0 && p.name === "self" && !p.optional
      let pn
      if (isSelfParam) {
        pn = "self"
      } else if (p.name === "self" || p.name === "self_") {
        const laterNames = (params ?? []).slice(idx + 1).map((q) => ident(q.name))
        pn = deriveSelfParamName(mapped, new Set([...seenPn, ...laterNames]))
      } else {
        pn = ident(p.name)
        while (seenPn.has(pn)) pn += "_"
      }
      seenPn.add(pn)
      const ffiPn = pn === "self" ? "self_" : pn
      const safeRaw = /^[A-Za-z_$][\w$]*$/.test(p.name) ? p.name : ffiPn
      const rawJsName = RESERVED_IDENT.has(safeRaw) ? `arg_${safeRaw}` : safeRaw

      const litSource = mapped.baseMapped ?? mapped
      if (litSource.allowedLiterals?.length) {
        extraDocNotes.push(`- **Allowed \`${pn}\`**: ${litSource.allowedLiterals.map((l) => `\`${l}\``).join(" | ")}`)
      }

      if (mapped.isDurationInput && !isSelfDuration) {
        if (p.optional) {
          mbtParams.push(`${pn}? : ${effPfx}Duration`)
          ffiParams.push(`${ffiPn} : @ffi.Js`)
          directFfiParams.push(`${ffiPn} : @ffi.Js`)
          jsArgNames.push(rawJsName)
          const ex = `match ${pn} { Some(v) => @ffi.js(v); None => @ffi.ffi_undefined() }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        } else {
          const dt = durIdx === 0 ? "D" : `D${durIdx + 1}`
          durIdx++
          durTparams.push(`${dt} : ${effPfx}ToDuration`)
          mbtParams.push(`${pn} : ${dt}`)
          ffiParams.push(`${ffiPn} : @ffi.Js`)
          directFfiParams.push(`${ffiPn} : @ffi.Js`)
          jsArgNames.push(rawJsName)
          const ex = `@ffi.js(${pn}.to_duration())`
          callExprs.push(ex)
          directCallExprs.push(ex)
        }
      } else if (mapped.isDateTimeInput) {
        if (p.optional) {
          mbtParams.push(`${pn}? : ${dataPfx}DateTimeInput`)
          ffiParams.push(`${ffiPn} : @ffi.Js`)
          directFfiParams.push(`${ffiPn} : @ffi.Js`)
          jsArgNames.push(rawJsName)
          const ex = `match ${pn} { Some(_v) => @ffi.js(_v); None => @ffi.ffi_undefined() }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        } else {
          const dt = dtIdx === 0 ? "DT" : `DT${dtIdx + 1}`
          dtIdx++
          durTparams.push(`${dt} : ${dataPfx}ToDateTimeInput`)
          mbtParams.push(`${pn} : ${dt}`)
          ffiParams.push(`${ffiPn} : @ffi.Js`)
          directFfiParams.push(`${ffiPn} : @ffi.Js`)
          jsArgNames.push(rawJsName)
          const ex = `@ffi.js(${pn}.to_date_time_input())`
          callExprs.push(ex)
          directCallExprs.push(ex)
        }
      } else if (mapped.isByteSizeInput) {
        if (p.optional) {
          mbtParams.push(`${pn}? : ${fsPfx}ByteSizeInput`)
          ffiParams.push(`${ffiPn} : @ffi.Js`)
          directFfiParams.push(`${ffiPn} : @ffi.Js`)
          jsArgNames.push(rawJsName)
          const ex = `match ${pn} { Some(_v) => @ffi.js(_v); None => @ffi.ffi_undefined() }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        } else {
          const bs = bsIdx === 0 ? "BS" : `BS${bsIdx + 1}`
          bsIdx++
          durTparams.push(`${bs} : ${fsPfx}ToByteSize`)
          mbtParams.push(`${pn} : ${bs}`)
          ffiParams.push(`${ffiPn} : @ffi.Js`)
          directFfiParams.push(`${ffiPn} : @ffi.Js`)
          jsArgNames.push(rawJsName)
          const ex = `@ffi.js(${pn}.to_byte_size_input())`
          callExprs.push(ex)
          directCallExprs.push(ex)
        }
      } else if (mapped.isFn && p.optional) {
        const fnBase = mapped.baseMapped ?? mapped
        mbtParams.push(`${pn}? : ${fnBase.mbt}`)
        ffiParams.push(`${ffiPn} : @ffi.Js`)
        directFfiParams.push(`${ffiPn} : @ffi.Js`)
        jsArgNames.push(rawJsName)
        let cbExpr
        if (fnBase.arity === 0) {
          cbExpr = `fn() -> @ffi.Js { ${toJsExpr("_cb()", fnBase.retMapped)} }`
        } else if (fnBase.arity === 1 && fnBase.isPredicate) {
          cbExpr = `fn(_fx : @ffi.Js) -> Bool { _cb(${fromJsExpr("_fx", fnBase.argMapped)}) }`
        } else if (fnBase.arity === 1) {
          const retBody = fnBase.retMapped.mbt === "Unit"
            ? `{ _cb(${fromJsExpr("_fx", fnBase.argMapped)}); @ffi.ffi_undefined() }`
            : toJsExpr(`_cb(${fromJsExpr("_fx", fnBase.argMapped)})`, fnBase.retMapped)
          cbExpr = `fn(_fx : @ffi.Js) -> @ffi.Js { ${retBody} }`
        } else if (fnBase.arity === 2 && fnBase.isPredicate) {
          cbExpr = `fn(_fx0 : @ffi.Js, _fx1 : @ffi.Js) -> Bool { _cb(${fromJsExpr("_fx0", fnBase.arg0Mapped)}, ${fromJsExpr("_fx1", fnBase.arg1Mapped)}) }`
        } else {
          const retBody = fnBase.retMapped.mbt === "Unit"
            ? `{ _cb(${fromJsExpr("_fx0", fnBase.arg0Mapped)}, ${fromJsExpr("_fx1", fnBase.arg1Mapped)}); @ffi.ffi_undefined() }`
            : toJsExpr(`_cb(${fromJsExpr("_fx0", fnBase.arg0Mapped)}, ${fromJsExpr("_fx1", fnBase.arg1Mapped)})`, fnBase.retMapped)
          cbExpr = `fn(_fx0 : @ffi.Js, _fx1 : @ffi.Js) -> @ffi.Js { ${retBody} }`
        }
        const ex = `match ${pn} { Some(_cb) => @ffi.js(${cbExpr}); None => @ffi.ffi_undefined() }`
        callExprs.push(ex)
        directCallExprs.push(ex)
      } else if (mapped.isFn) {
        const fnBase = mapped.baseMapped ?? mapped
        mbtParams.push(`${pn} : ${fnBase.mbt}`)
        jsArgNames.push(rawJsName)
        if (fnBase.arity === 0) {
          ffiParams.push(`${ffiPn} : () -> @ffi.Js`)
          directFfiParams.push(`${ffiPn} : () -> @ffi.Js`)
          const ex = `fn() { ${toJsExpr(`${pn}()`, fnBase.retMapped)} }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        } else if (fnBase.arity === 1 && fnBase.isPredicate) {
          ffiParams.push(`${ffiPn} : (@ffi.Js) -> Bool`)
          directFfiParams.push(`${ffiPn} : (@ffi.Js) -> Bool`)
          const ex = `fn(_fx) { ${pn}(${fromJsExpr("_fx", fnBase.argMapped)}) }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        } else if (fnBase.arity === 1) {
          ffiParams.push(`${ffiPn} : (@ffi.Js) -> @ffi.Js`)
          directFfiParams.push(`${ffiPn} : (@ffi.Js) -> @ffi.Js`)
          const retBody = fnBase.retMapped.mbt === "Unit"
            ? `{ ${pn}(${fromJsExpr("_fx", fnBase.argMapped)}); @ffi.ffi_undefined() }`
            : toJsExpr(`${pn}(${fromJsExpr("_fx", fnBase.argMapped)})`, fnBase.retMapped)
          const ex = `fn(_fx) { ${retBody} }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        } else if (fnBase.arity === 2 && fnBase.isPredicate) {
          ffiParams.push(`${ffiPn} : (@ffi.Js, @ffi.Js) -> Bool`)
          directFfiParams.push(`${ffiPn} : (@ffi.Js, @ffi.Js) -> Bool`)
          const ex = `fn(_fx0, _fx1) { ${pn}(${fromJsExpr("_fx0", fnBase.arg0Mapped)}, ${fromJsExpr("_fx1", fnBase.arg1Mapped)}) }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        } else {
          ffiParams.push(`${ffiPn} : (@ffi.Js, @ffi.Js) -> @ffi.Js`)
          directFfiParams.push(`${ffiPn} : (@ffi.Js, @ffi.Js) -> @ffi.Js`)
          const retBody = fnBase.retMapped.mbt === "Unit"
            ? `{ ${pn}(${fromJsExpr("_fx0", fnBase.arg0Mapped)}, ${fromJsExpr("_fx1", fnBase.arg1Mapped)}); @ffi.ffi_undefined() }`
            : toJsExpr(`${pn}(${fromJsExpr("_fx0", fnBase.arg0Mapped)}, ${fromJsExpr("_fx1", fnBase.arg1Mapped)})`, fnBase.retMapped)
          const ex = `fn(_fx0, _fx1) { ${retBody} }`
          callExprs.push(ex)
          directCallExprs.push(ex)
        }
      } else if (p.optional && !candidateFields.some((f) => !f.optional)) {
        const optBase = mapped.baseMapped ?? mapped
        const paramType = outermostParamMbtType(optBase)
        mbtParams.push(`${pn}? : ${paramType}`)
        ffiParams.push(`${ffiPn} : @ffi.Js`)
        directFfiParams.push(`${ffiPn} : @ffi.Js`)
        jsArgNames.push(rawJsName)
        const ex = `match ${pn} { Some(_pv) => ${toJsExpr("_pv", optBase)}; None => @ffi.ffi_undefined() }`
        callExprs.push(ex)
        directCallExprs.push(ex)
      } else if (mapped.isArray) {
        // Q1 + §1.3: Outermost parameter takes ArrayView[T], materialized in single allocation
        mbtParams.push(`${pn} : ArrayView[${mapped.innerMapped.mbt}]`)
        ffiParams.push(`${ffiPn} : @ffi.Js`)
        directFfiParams.push(`${ffiPn} : @ffi.Js`)
        jsArgNames.push(rawJsName)
        jsCallArgs.push(p.isRest ? `...${rawJsName}` : rawJsName)
        const ex = mapped.isJsSet
          ? `@ffi.ffi_set_from_array(${
              mapped.innerMapped?.needsConversion
                ? `FixedArray::makei(${pn}.length(), fn(_ai0) { ${toJsExpr(`${pn}[_ai0]`, mapped.innerMapped, 1)} })`
                : `FixedArray::makei(${pn}.length(), fn(_ai0) { @ffi.js(${pn}[_ai0]) })`
            })`
          : mapped.innerMapped?.needsConversion
            ? `@ffi.js(FixedArray::makei(${pn}.length(), fn(_ai0) { ${toJsExpr(`${pn}[_ai0]`, mapped.innerMapped, 1)} }))`
            : `@ffi.js(FixedArray::from_array(${pn}))`
        callExprs.push(ex)
        directCallExprs.push(ex)
      } else {
        mbtParams.push(`${pn} : ${mapped.mbt}`)
        ffiParams.push(`${ffiPn} : @ffi.Js`)
        const directSafe = !mapped.isTypeVar && !mapped.needsConversion && isDirectFfiParamType(mapped.mbt)
        directFfiParams.push(`${ffiPn} : ${directSafe ? mapped.mbt : "@ffi.Js"}`)
        jsArgNames.push(rawJsName)
        jsCallArgs.push(rawJsName)
        callExprs.push(toJsExpr(pn, mapped))
        directCallExprs.push(directSafe ? pn : toJsExpr(pn, mapped))
      }
      if (jsCallArgs.length < jsArgNames.length) {
        jsCallArgs.push(jsArgNames[jsArgNames.length - 1])
      }
      paramMeta.push({
        name: p.name,
        optional: p.optional,
        pn,
        mapped,
        typeAliasModule: p.typeAliasModule,
        declaringModule: p.typeDeclModule ?? p.declaringModule,
      })
    }
    return { mbtParams, ffiParams, directFfiParams, jsArgNames, jsCallArgs, callExprs, directCallExprs, durTparams, paramMeta, extraDocNotes, seenPn, opaqueInputCandidates }
  }

  // A service declared by another opraying/effect-ui package this one may import (lower PKG_LAYER).
  // Prefer sibling domain packages (e.g. UiOpenTuiTesting -> UiOpenTui over UiHtml for `Host`).
  // Ambiguous names (declared by several packages at the same layer) stay untracked.
  const crossRef = (name) => {
    const cands = (crossServices.get(name) ?? []).filter((c) => canDependOn(pkgName, c.pkg))
    if (cands.length === 0) return undefined
    const fam = cands.find(
      (c) =>
        (pkgName.startsWith("UiOpenTui") && c.pkg === "UiOpenTui") ||
        (pkgName.startsWith("UiHtml") && c.pkg === "UiHtml") ||
        (pkgName.startsWith("UiNative") && c.pkg === "UiNative"),
    )
    const c = fam ?? (() => {
      const low = Math.min(...cands.map((x) => PKG_LAYER[x.pkg] ?? 9))
      const best = cands.filter((x) => (PKG_LAYER[x.pkg] ?? 9) === low)
      return best.length === 1 ? best[0] : undefined
    })()
    if (!c) return undefined
    return { type: `@${c.pkg}.${c.type}`, trait: `@${c.pkg}.${c.trait}`, cap: c.cap }
  }
  // Requirements and layer outputs: effect services, then this package's own services, then
  // services of lower agent packages.
  const resolveServiceRef = (name) => {
    const known = refService(name)
    if (known) return known
    const local = localServices.get(localServicesByRaw.get(name) ?? name)
    if (local) return local
    return crossRef(name)
  }

  const collectReqs = (rawUnion, reqParamName) => {
    const reqs = []
    for (const raw of splitTop(rawUnion ?? "never", "|")) {
      const clean = raw.replace(/.*\./, "").replace(/<[\s\S]*>$/, "").trim()
      if (!clean || clean === "never" || clean === "R" || clean === "Reactivity" || clean.startsWith("Exclude<")) continue
      const ref = resolveServiceRef(clean)
      if (ref && !reqs.some((x) => x.trait === ref.trait)) reqs.push(ref)
    }
    if (/AiOpen|AiAnthropic|AiBedrock|SqlClickhouse/.test(pkgName) && rawUnion?.includes("HttpClient")) {
      const hc = refService("HttpClient")
      if (hc && !reqs.some((r) => r.trait === hc.trait)) reqs.push(hc)
    }
    const reqConstraint = reqs.length ? `${reqParamName} : ${reqs.map((r) => r.trait).join(" + ")}` : reqParamName
    const capLines = reqs
      .map((r) => {
        const cn = snake(r.type.replace(/.*\./, ""))
        return `  let _cap_${cn} : (${reqParamName}) -> ${effPfx}Provided[${r.type}] = ${r.trait}::${r.cap}\n  ignore(_cap_${cn})\n`
      })
      .join("")
    return { reqs, reqConstraint, capLines }
  }

  const lookupProvidedService = (name) => {
    const known = refService(name)
    if (known) return known
    return localServices.get(name)
  }

  const allocLayerEnvStruct = (modSpec, services) => {
    const key = services.map((s) => s.type).sort().join("+")
    for (const [name, info] of layerEnvStructs) {
      if (info.key === key) return name
    }
    const modBase = pascal(modSpec.split("/").pop() || pkgName)
    let name = `${modBase}Provided`
    let n = 2
    while (layerEnvStructs.has(name) || opaqueTypes.has(name) || localServices.has(name) || emittedTypes.has(name)) {
      name = `${modBase}Provided${n++}`
    }
    layerEnvStructs.set(name, { key, services })
    return name
  }

  const resolveLayerMeta = (modSpec, exp, ctx = undefined) => {
    const provServices = []
    // Expand non-generic aliases (`CloudflareBootstrapServices`) and `Exclude<Alias, X>`; a
    // toolkit's `HandlersFor<..>` / `Handler<"name">` output is `@Ai.ToolHandlers` (the proof
    // `Toolkit::to_layer` provides and `HasToolHandlers` consumes).
    const outParts = []
    const outQueue = splitTop(exp.rOut ?? "never", "|").map((s) => s.trim())
    const excluded = new Set()
    for (let guard = 0; outQueue.length > 0 && guard < 128; guard++) {
      const part = outQueue.shift()
      const mEx = /^Exclude<([\s\S]+)>$/.exec(part)
      if (mEx) {
        const [a, b] = splitTop(mEx[1], ",").map((s) => s.trim())
        for (const x of splitTop(b ?? "", "|")) excluded.add(x.trim().replace(/.*\./, ""))
        outQueue.push(...splitTop(a ?? "", "|").map((s) => s.trim()))
        continue
      }
      if (/^(?:[\w.]+\.)?(?:HandlersFor|Handler)</.test(part)) {
        outParts.push("ToolHandlers")
        continue
      }
      const alias = /^(?:[A-Za-z_]\w*\.)*([A-Z]\w*)$/.exec(part)?.[1]
      if (alias && UPSTREAM_TYPE_ALIASES.has(alias) && !lookupProvidedService(alias) && !resolveServiceRef(alias)) {
        const body = UPSTREAM_TYPE_ALIASES.get(alias)
        if (!new RegExp(`\\b${alias}\\b`).test(body)) {
          outQueue.push(...splitTop(body, "|").map((s) => s.trim()))
          continue
        }
      }
      outParts.push(part)
    }
    for (const raw of outParts) {
      const clean = raw.replace(/.*\./, "").replace(/<[\s\S]*>$/, "").trim()
      if (excluded.has(clean)) continue
      if (!clean || clean === "never") continue
      const mapped = DRIVER_PROVIDED_SERVICES[clean] ?? clean
      const ref = lookupProvidedService(mapped) ?? resolveServiceRef(mapped)
      if (ref && !provServices.some((x) => x.type === ref.type)) provServices.push(ref)
    }

    let mbtROut = `${effPfx}NoEnv`
    if (provServices.length === 1) {
      mbtROut = `${effPfx}Provided[${provServices[0].type}]`
    } else if (provServices.length > 1) {
      mbtROut = allocLayerEnvStruct(modSpec, provServices)
    }

    const { reqs, reqConstraint, capLines } = collectReqs(exp.rIn, "RIn")
    const errInfo = classifyTsError(exp.e, ctx, exp.eResolved)
    return {
      mbtROut,
      reqs,
      reqConstraint,
      capLines,
      errInfo,
      mbtErr: errInfo.mbtErr,
      hasFixedErr: errInfo.mode !== "poly",
    }
  }

  const pkgPrefix = snake(pkgName)
  const allocFnName = (modSpec, rawName) => {
    const upstreamRef = `${modSpec}.${rawName}`
    const renamed = Object.hasOwn(RENAMED_UPSTREAM, upstreamRef) ? RENAMED_UPSTREAM[upstreamRef] : null
    if (renamed && renamed.kind === "fn") {
      usedFnNames.add(renamed.name)
      return renamed.name
    }
    const modBase = snake(modSpec.split("/").pop() === "index" ? pkgName : modSpec.split("/").pop())
    let shortMod = modBase
    if (shortMod.startsWith(pkgPrefix + "_")) shortMod = shortMod.slice(pkgPrefix.length + 1)
    if (pkgName.startsWith("Platform") && shortMod.startsWith("node_")) shortMod = shortMod.slice(5)
    if (pkgName.startsWith("Platform") && shortMod.startsWith("bun_")) shortMod = shortMod.slice(4)
    if (pkgName.startsWith("Platform") && shortMod.startsWith("browser_")) shortMod = shortMod.slice(8)

    const expSnake = ident(rawName)
    let cand
    if (moduleSpecs.length === 1 || modBase === pkgPrefix) {
      cand = expSnake
    } else if (expSnake.startsWith(shortMod + "_") || expSnake === shortMod) {
      cand = expSnake
    } else {
      cand = `${shortMod}_${expSnake}`
    }
    if (RESERVED_IDENT.has(cand)) cand += "_"
    let finalName = cand
    let n = 2
    while (usedFnNames.has(finalName)) {
      finalName = `${cand}_${n++}`
    }
    usedFnNames.add(finalName)
    return finalName
  }

  const formatDocLines = ({ docBody, doc, upstream, tsSig, apiUrl, sourceUrl, extraLines = [] }) => {
    const lines = []
    const body = docBody?.length ? docBody : doc ? [doc] : []
    for (const l of body) {
      lines.push(l ? `/// ${l}` : "///")
    }
    if (body.length > 0) lines.push("///")
    lines.push(`/// - **Upstream**: \`${upstream}\``)
    if (tsSig) lines.push(`/// - **TS Signature**: \`${tsSig}\``)
    for (const extra of extraLines) lines.push(`/// ${extra}`)
    if (apiUrl) lines.push(`/// - **API Docs**: ${apiUrl}`)
    if (sourceUrl) lines.push(`/// - **Source**: ${sourceUrl}`)
    return lines.join("\n")
  }

  const assembleTparams = (
    inputVars,
    durTparams,
    { includeE = false, errVar = "E", reqVar = null, reqConstraint = "R", usedText = null, errorConstrainedVars = null } = {},
  ) => {
    const out = []
    const seen = new Set()
    const isUsedVar = (tp) => {
      if (usedText === null) return true
      const base = tp.split(":")[0].trim()
      return new RegExp(`\\b${base}\\b`).test(usedText)
    }
    const pushRaw = (tp) => {
      const base = tp.split(":")[0].trim()
      if (seen.has(base)) {
        if (tp.includes(":")) {
          const idx = out.findIndex((x) => x.split(":")[0].trim() === base)
          if (idx >= 0 && !out[idx].includes(":")) out[idx] = tp
        }
        return
      }
      seen.add(base)
      out.push(tp)
    }
    for (const v of inputVars ?? []) {
      if (isUsedVar(v)) {
        const base = v.split(":")[0].trim()
        const constrained = !v.includes(":") && errorConstrainedVars?.has(base) ? `${base} : Error` : v
        pushRaw(constrained)
      }
    }
    if (includeE || (usedText !== null && /\bE\b/.test(usedText))) {
      const base = errVar.split(":")[0].trim()
      const constrained = !errVar.includes(":") && errorConstrainedVars?.has(base) ? `${base} : Error` : errVar
      pushRaw(constrained)
    }
    if (reqVar) pushRaw(reqConstraint)
    for (const d of durTparams ?? []) pushRaw(d)
    return out
  }

  const unwrapPrimaryReturnBase = (retMapped) => {
    if (!retMapped) return null
    let cur = retMapped
    if (cur.isEffectResult && cur.okMapped) cur = cur.okMapped
    else if (cur.isEffectOption && cur.innerMapped) cur = cur.innerMapped
    else if (cur.optional && cur.baseMapped) cur = cur.baseMapped
    if (!cur?.mbt) return null
    return cur.mbt.replace(/\[[\s\S]*\]$/, "")
  }

  const renameFirstParamFromSelf = (bp, newBaseName, exact = false) => {
    if (!bp || !bp.paramMeta?.[0] || bp.paramMeta[0].pn !== "self") return
    let npn = exact ? newBaseName : ident(newBaseName || "input")
    if (!npn || npn === "self" || npn === "self_") npn = "value"
    if (bp.seenPn?.has(npn)) {
      const fb = ["target", "input", "source", "subject", "item"].find((c) => !bp.seenPn.has(c))
      if (fb) npn = fb
      else {
        let i = 1
        while (bp.seenPn.has(`${npn}${i}`)) i++
        npn = `${npn}${i}`
      }
    }
    bp.seenPn?.add(npn)
    bp.mbtParams[0] = bp.mbtParams[0].replace(/^self\b/, npn)
    bp.callExprs[0] = bp.callExprs[0].replace(/\bself\b/g, npn)
    bp.directCallExprs[0] = bp.directCallExprs[0].replace(/\bself\b/g, npn)
    if (bp.extraDocNotes?.length) {
      bp.extraDocNotes = bp.extraDocNotes.map((line) => line.replace("- **Allowed `self`**:", `- **Allowed \`${npn}\`**:`))
    }
    bp.paramMeta[0].pn = npn
  }

  // Q5.3 + Stage 10B-2 + Phase 11B.1: Upstream-keyed structured rename override + Opus's 4-rule `pickPubSymbol`
  const pickPubSymbol = (modSpec, exp, bp, retMapped = null) => {
    const firstP = bp?.paramMeta?.[0]
    const upstreamRef = `${modSpec}.${exp.name}`
    if (Object.hasOwn(RENAMED_UPSTREAM, upstreamRef)) {
      const entry = RENAMED_UPSTREAM[upstreamRef]
      if (entry.kind === "method") {
        const target = `${entry.type}::${entry.name}`
        usedFnNames.add(target)
        const ffiBase = `ffi_${snake(entry.type)}_${entry.name}`
        return { pubName: target, ffiName: allocFfiName(ffiBase), isMethod: true }
      }
      const target = entry.name
      usedFnNames.add(target)
      if (firstP?.pn === "self") {
        renameFirstParamFromSelf(bp, deriveSelfParamName(firstP.mapped, bp.seenPn), true)
      }
      return { pubName: target, ffiName: allocFfiName(`ffi_${target}`), isMethod: false }
    }
    const modShort = pascal(modSpec.split("/").pop())
    const modTypes = EFFECT_MODULE_MAP[modSpec]?.mbtTypes ?? []
    const primaryType = modTypes[0] ?? modShort
    const mIdent = ident(exp.name)

    const isEligibleFirstSelf =
      !isAtEffectPkg &&
      firstP &&
      firstP.name === "self" &&
      !firstP.optional &&
      !firstP.isOptionsExpanded &&
      firstP.mapped?.mbt

    if (isEligibleFirstSelf) {
      // Rule 3: NEVER attach when receiver is a type variable, ToDuration/ToDateTimeInput/ToByteSize param, builtin, optional, or cross-pkg
      const isTypeVarRecv = Boolean(
        firstP.mapped.isTypeVar ||
          firstP.mapped.isDurationInput ||
          firstP.mapped.isDateTimeInput ||
          firstP.mapped.isByteSizeInput,
      )
      const recvBase = firstP.mapped.mbt.replace(/\[[\s\S]*\]$/, "")
      const isBuiltin =
        !recvBase ||
        recvBase.includes("@") ||
        recvBase.includes("?") ||
        ["String", "Bool", "Int32", "Double", "Int64", "Bytes", "Array", "ArrayView", "Map", "Result", "Unit"].includes(recvBase)
      const isLocalDeclared =
        !isTypeVarRecv &&
        !isBuiltin &&
        (emittedTypes.has(recvBase) || opaqueTypes.has(recvBase) || localServices.has(recvBase))

      // Rule 1: Attach as `T::name` ONLY if first param's type `T` is declared by the same TS module
      const sameTsModule =
        isLocalDeclared &&
        (firstP.declaringModule === modSpec ||
          firstP.typeAliasModule === modSpec ||
          recvBase === modShort ||
          modTypes.includes(recvBase) ||
          localServiceModule.get(recvBase) === modSpec)

      if (sameTsModule) {
        const mKey = `${recvBase}::${mIdent}`
        if (!usedFnNames.has(mKey)) {
          usedFnNames.add(mKey)
          const fName = allocFfiName(`ffi_${snake(recvBase)}_${mIdent}`)
          return { pubName: mKey, ffiName: fName, isMethod: true }
        }
      }

      // Rule 2: Primary-return factory (e.g. IpNetwork.fromInterface(self: IpInterface) -> IpNetwork)
      const retBase = unwrapPrimaryReturnBase(retMapped)
      const primaryDeclared =
        primaryType &&
        !handOverlay.genericTypes?.has(primaryType) &&
        (emittedTypes.has(primaryType) || opaqueTypes.has(primaryType) || localServices.has(primaryType))
      if (primaryDeclared && retBase === primaryType && recvBase !== primaryType) {
        const fKey = `${primaryType}::${mIdent}`
        if (!usedFnNames.has(fKey)) {
          usedFnNames.add(fKey)
          renameFirstParamFromSelf(bp, isBuiltin || isTypeVarRecv ? "input" : recvBase)
          const fName = allocFfiName(`ffi_${snake(primaryType)}_${mIdent}`)
          return { pubName: fKey, ffiName: fName, isMethod: true }
        }
      }
    }

    // Companion `Type::make` promotion (e.g., `Router.make` -> `Router::make`)
    if (exp.kind === "fn" && exp.name === "make") {
      const retBase = unwrapPrimaryReturnBase(retMapped)
      const isDeclaredType = (cand) =>
        Boolean(cand) &&
        !RESERVED_TYPE_NAMES.has(cand) &&
        (emittedTypes.has(cand) || opaqueTypes.has(cand) || localServices.has(cand))
      const isConcreteGenericCompanion = (cand) =>
        handOverlay.genericTypes?.has(cand) &&
        cand === modShort &&
        retBase === cand &&
        Boolean(retMapped?.mbt?.includes(`${cand}[`))
      const isValidCompanion = (cand) =>
        isDeclaredType(cand) &&
        (!handOverlay.genericTypes?.has(cand) || isConcreteGenericCompanion(cand))
      let companion = [modTypes[0], modShort, `${pkgName}${modShort}`].find(isValidCompanion) ?? null
      if (!companion && retBase && isValidCompanion(retBase)) {
        const ownedHere =
          modShort === retBase ||
          currentModOwnedTypes.has(retBase) ||
          opaqueFirstOwner.get(retBase) === modSpec ||
          enumFirstOwner.get(retBase) === modSpec ||
          refFirstOwner.get(retBase) === modSpec ||
          localServiceModule.get(retBase) === modSpec
        const hasNameAffinity =
          modShort === retBase ||
          modShort.endsWith(retBase) ||
          retBase.endsWith(modShort)
        if (
          ownedHere &&
          hasNameAffinity &&
          !retBase.endsWith("MakeResult") &&
          !retBase.endsWith("MakeOut") &&
          !["Constructor", "Factory", "Service"].includes(retBase)
        ) {
          companion = retBase
        }
      }
      if (companion && !usedFnNames.has(`${companion}::make`)) {
        if (firstP?.pn === "self") {
          renameFirstParamFromSelf(bp, deriveSelfParamName(firstP.mapped, bp.seenPn), true)
        }
        const mKey = `${companion}::make`
        usedFnNames.add(mKey)
        return { pubName: mKey, ffiName: allocFfiName(`ffi_${snake(companion)}_make`), isMethod: true }
      }
    }

    // Rule 4: Module-prefixed free function (free functions MUST NOT name param `self`, or moonfmt rewrites them into `T::fn` methods)
    if (firstP?.pn === "self") {
      renameFirstParamFromSelf(bp, deriveSelfParamName(firstP.mapped, bp.seenPn), true)
    }
    const fnName = allocFnName(modSpec, exp.name)
    const ffiName = allocFfiName(`ffi_${fnName}`)
    return { pubName: fnName, ffiName, isMethod: false }
  }

  const extractReturnShapeAMeta = (rs) =>
    rs
      ? {
          nullable: rs.aNullable,
          typeAliasName: rs.aTypeAliasName,
          typeAliasModule: rs.aTypeAliasModule,
          stringLiteralMembers: rs.aStringLiteralMembers,
        }
      : undefined

  const inferValueServiceInner = (serviceType) => {
    const t = normalizeTsType(serviceType)
    if (!t) return null
    if (t === "string") return "String"
    if (t === "boolean") return "Bool"
    if (t === "number") return "Double"
    if (t === "Uint8Array") return "Bytes"
    const parts = splitTop(t, "|").map((p) => unwrapOuterType(p))
    if (parts.length > 1 && parts.every((p) => isStringLiteral(p) || p === "string" || p === "string & {}")) {
      return "String"
    }
    return null
  }

  const moduleFiles = []
  const usedModStems = new Set([
    "ffi",
    "types",
    "schemas",
    "services",
    ...[...EXTERNAL_GENERATED_FILES].map((f) => f.replace(/\.generated\.mbt$/, "")),
  ])
  let totalPubDecls = 0

  for (const modSpec of moduleSpecs) {
    const mod = ir.modules[modSpec]
    if (!mod) continue
    currentModSpec = modSpec
    currentModOwnedTypes = new Set(EFFECT_MODULE_MAP[modSpec]?.mbtTypes ?? [])
    // Phase 10 WS-6: Static `#module` for every module without peer deps in its import graph;
    // keep lazy `import()` ONLY when `mod.importedPeerDeps.length > 0` (plus constant `Layer` exports).
    const isLazyMod = (mod.importedPeerDeps?.length ?? 0) > 0
    const modShort = pascal(modSpec.split("/").pop())
    const pubBlocks = []

    for (const exp of mod.exports) {
      if (exp.name === "TypeId" || exp.name.endsWith("TypeId")) continue
      // Rolldown declaration emit adds `export { Namespace as t }` on many `.d.mts` files.
      if (exp.name === "t") continue
      // Round 2 (#8) + Phase 10: Skip data-last `*OrOptions` overloads and 20-arg variadic TS pipe overloads (e.g. `fnUntraced(options, body, a..t)`)
      if (exp.kind === "fn" && /^(?:self|stream|channel)OrOptions$/.test(exp.params?.[0]?.name ?? "")) continue
      if (
        exp.kind === "fn" &&
        (exp.params?.length ?? 0) >= 12 &&
        exp.params.filter((p) => /^[a-t]$/.test(p.name)).length >= 10
      ) {
        continue
      }
      // Phase 10: Skip curried fn-returning Migrator.make(__0?: ...) stubs and TS type-level helper-typed overloads
      if (exp.kind === "fn" && exp.returnShape?.kind === "fn" && exp.params?.some((p) => p.name === "__0")) {
        continue
      }
      if (
        exp.kind === "fn" &&
        exp.params?.some((p) => /\b(?:EqualsWith|ExcludeReason|OmitReason|ExtractReason|NarrowReason|ExtractTag)</.test(p.typeStr ?? ""))
      ) {
        continue
      }
      const upstreamRef = `${modSpec}.${exp.name}`
      if (handOverlay.upstreamRefs?.has(upstreamRef)) continue
      if (SUPPRESSED_UPSTREAM.has(upstreamRef)) continue

      // B7 + Phase 10 WS-1.4: Handle `Context.Reference` via UpstreamReference + LogLevel enum newtypes + constructor-gated provide
      if (exp.kind === "reference") {
        let refName = pascal(exp.name === "Reference" ? modShort : exp.name)
        if (RESERVED_TYPE_NAMES.has(refName) && !(refName === pascal(pkgName) && emittedTypes.has(refName))) {
          refName = refName === pascal(pkgName) ? `${pascal(pkgName)}Ref` : `${pascal(pkgName)}${refName}`
        }
        if (emittedTypes.has(refName) || Object.hasOwn(UI_KNOWN_MBT_SERVICES, refName)) continue
        const key = exp.serviceKey || `${modSpec}/${exp.name}`
        emittedTypes.add(refName)
        if (!refFirstOwner.has(refName)) refFirstOwner.set(refName, modSpec)
        valueServiceTypes.add(refName)

        const LOG_LEVEL_REFS = new Set([
          "CurrentLogLevel",
          "MinimumLogLevel",
          "UnhandledLogLevel",
          "CurrentTraceLevel",
          "MinimumTraceLevel",
        ])
        const LOG_LEVEL_VARIANT = {
          All: "All",
          Fatal: "Fatal",
          Error: "Error",
          Warn: "Warn",
          Info: "Info",
          Debug: "Debug",
          Trace: "Trace",
          None: "None_",
        }

        let typeDecl = `#external\npub type ${refName}`
        let defaultExpr = null
        let isLogLevelRef = false
        let logLevelDefaultVariant = null
        if (
          LOG_LEVEL_REFS.has(refName) &&
          exp.defaultKind === "string" &&
          typeof exp.defaultLiteral === "string" &&
          Object.hasOwn(LOG_LEVEL_VARIANT, exp.defaultLiteral) &&
          (pkgName === "Effect" || canDependOn(pkgName, "Effect"))
        ) {
          isLogLevelRef = true
          logLevelDefaultVariant = LOG_LEVEL_VARIANT[exp.defaultLiteral]
          typeDecl = `pub(all) struct ${refName}(${effPfx}LogLevel)`
          defaultExpr = `${refName}(${effPfx}LogLevel::${logLevelDefaultVariant})`
        } else if (exp.defaultKind === "string" && typeof exp.defaultLiteral === "string") {
          typeDecl = `pub(all) struct ${refName}(String)`
          defaultExpr = `${refName}(${JSON.stringify(exp.defaultLiteral)})`
        } else if (exp.defaultKind === "boolean" && typeof exp.defaultLiteral === "boolean") {
          typeDecl = `pub(all) struct ${refName}(Bool)`
          defaultExpr = `${refName}(${exp.defaultLiteral ? "true" : "false"})`
        } else if (exp.defaultKind === "number" && typeof exp.defaultLiteral === "number" && Number.isFinite(exp.defaultLiteral)) {
          typeDecl = `pub(all) struct ${refName}(Double)`
          const numLit = Number.isInteger(exp.defaultLiteral) ? `${exp.defaultLiteral}.0` : `${exp.defaultLiteral}`
          defaultExpr = `${refName}(${numLit})`
        } else {
          const inner = inferValueServiceInner(exp.serviceType)
          if (inner) typeDecl = `pub(all) struct ${refName}(${inner})`
        }

        const isOpaqueRef = typeDecl.startsWith("#external")
        const refDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc || `\`${exp.name}\` Context.Reference from \`${modSpec}\`.`,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
        })
        pubBlocks.push(`${refDoc}\n${typeDecl}`)
        pubBlocks.push(`pub impl ${effPfx}UpstreamReference for ${refName} with fn reference_id() {\n  "${key}"\n}`)
        if (isLogLevelRef) {
          pubBlocks.push(
            `pub impl ${effPfx}UpstreamReference for ${refName} with fn to_raw_ref_value(self) {\n  ${effPfx}RawRefValue::from_string(self.0.to_string())\n}`,
          )
          pubBlocks.push(
            `pub impl ${effPfx}UpstreamReference for ${refName} with fn from_raw_ref_value(raw) {\n  raw.to_string().bind(${effPfx}LogLevel::from_string).map(fn(lvl) { ${refName}(lvl) })\n}`,
          )
        }
        pubBlocks.push(
          `pub extend ${refName} with ${effPfx}UpstreamReference::{reference_id, to_raw_ref_value, from_raw_ref_value}`,
        )

        if (defaultExpr) {
          const defKey = `${refName}::default_value`
          if (!usedFnNames.has(defKey)) {
            usedFnNames.add(defKey)
            pubBlocks.push(
              `/// Generated upstream default value for \`${upstreamRef}\`.\n///\n/// - **Extension**: Generated \`Context.Reference\` default literal.\npub fn ${defKey}() -> ${refName} {\n  ${defaultExpr}\n}`,
            )
          }
          const accName = ident(refName)
          if (!usedFnNames.has(accName)) {
            usedFnNames.add(accName)
            const getDoc = formatDocLines({
              docBody: [],
              doc: `Read \`${refName}\` from the current Effect context (or its upstream default when not overridden).`,
              upstream: upstreamRef,
              tsSig: exp.tsSig,
              apiUrl: exp.apiUrl,
              sourceUrl: exp.sourceUrl,
            })
            pubBlocks.push(
              `${getDoc}\npub fn[E, R] ${accName}() -> ${effPfx}Effect[${refName}, E, R] {\n  let _ov : ${effPfx}Effect[${refName}?, E, R] = ${effPfx}upstream_reference_override()\n  _ov.map(fn(_v) { _v.unwrap_or(${refName}::default_value()) })\n}`,
            )
          }
        } else {
          const accName = `${ident(refName)}_override`
          if (!usedFnNames.has(accName)) {
            usedFnNames.add(accName)
            const getDoc = formatDocLines({
              docBody: [],
              doc: `Read the override of \`${refName}\` from the current Effect context (\`None\` when Effect's default applies).`,
              upstream: upstreamRef,
              tsSig: exp.tsSig,
              apiUrl: exp.apiUrl,
              sourceUrl: exp.sourceUrl,
            })
            pubBlocks.push(
              `${getDoc}\npub fn[E, R] ${accName}() -> ${effPfx}Effect[${refName}?, E, R] {\n  ${effPfx}upstream_reference_override()\n}`,
            )
          }
        }

        // Phase 10 WS-1.4 + Round 2 M1: Only emit `provide` (and `layer` for LogLevel refs) when a MoonBit constructor exists!
        const hasRefConstructor = !isOpaqueRef || handOverlay.constructedTypes?.has(refName)
        if (hasRefConstructor) {
          const provKey = `${refName}::provide`
          if (!usedFnNames.has(provKey)) {
            usedFnNames.add(provKey)
            pubBlocks.push(
              `/// Locally override \`${upstreamRef}\` for \`eff\`.\n///\n/// - **Extension**: Generated \`UpstreamReference\` override helper.\npub fn[A, E, R] ${provKey}(eff : ${effPfx}Effect[A, E, R], value : ${refName}) -> ${effPfx}Effect[A, E, R] {\n  eff.provide_upstream_reference(value)\n}`,
            )
            if (isLogLevelRef) {
              const layerKey = `${refName}::layer`
              if (!usedFnNames.has(layerKey)) {
                usedFnNames.add(layerKey)
                pubBlocks.push(
                  `/// Build a \`Layer\` overriding \`${upstreamRef}\` (marshaling \`LogLevel\` to Effect's JS string representation).\n///\n/// - **Extension**: Generated \`UpstreamReference\` layer helper.\npub fn[E, RIn] ${layerKey}(value : ${refName}) -> ${effPfx}Layer[${effPfx}NoEnv, E, RIn] {\n  ${effPfx}Layer::upstream_reference(value)\n}`,
                )
              }
            }
          }
        }
        continue
      }

      if (exp.kind === "service") {
        const rawSvcName = pascal(exp.name === "Service" ? modShort : exp.name)
        const isOwnKnownSvc = Object.hasOwn(UI_KNOWN_MBT_SERVICES, rawSvcName) && UI_KNOWN_MBT_SERVICES[rawSvcName].pkg === pkgName
        let svcName = rawSvcName
        if (!isOwnKnownSvc && RESERVED_TYPE_NAMES.has(svcName) && !(svcName === pascal(pkgName) && emittedTypes.has(svcName))) {
          svcName = svcName === pascal(pkgName) ? `${pascal(pkgName)}Service` : `${pascal(pkgName)}${svcName}`
        }
        const knownSvc = Object.hasOwn(UI_KNOWN_MBT_SERVICES, svcName) ? UI_KNOWN_MBT_SERVICES[svcName] : null
        const knownSvcMbtName = knownSvc ? knownSvc.type.replace(/^@[^.]+\./, "") : null
        if (emittedTypes.has(svcName) || (knownSvc && (knownSvc.pkg !== pkgName || emittedTypes.has(knownSvcMbtName)))) continue
        const key = exp.serviceKey || `${modSpec}/${exp.name}`
        emittedTypes.add(svcName)
        const capName = `${snake(svcName)}_cap`
        const traitName = `Has${svcName}`
        const accName = ident(svcName)

        const svcDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc || `\`${exp.name}\` service from \`${modSpec}\`.`,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
        })

        // B7: Primitive-shaped value services emit zero-cost newtype `pub(all) struct Foo(Inner)` + ZERO prototype methods
        const valInner = exp.isValueService ? inferValueServiceInner(exp.serviceType) : null
        if (exp.isValueService) valueServiceTypes.add(svcName)
        const svcTypeDecl = valInner ? `pub(all) struct ${svcName}(${valInner})` : `#external\npub type ${svcName}`
        pubBlocks.push(`${svcDoc}\n${svcTypeDecl}`)
        pubBlocks.push(`pub impl ${effPfx}ServiceTag for ${svcName} with fn service_id() {\n  "${key}"\n}`)
        pubBlocks.push(`pub extend ${svcName} with ${effPfx}ServiceTag::{service_id}`)
        if (!emittedTraits.has(traitName)) {
          emittedTraits.add(traitName)
          pubBlocks.push(`pub(open) trait ${traitName} {\n  fn ${capName}(Self) -> ${effPfx}Provided[${svcName}]\n}`)
          pubBlocks.push(`pub impl ${traitName} for ${effPfx}Provided[${svcName}] with fn ${capName}(self) {\n  self\n}`)
          if (pkgName === "Effect") {
            pubBlocks.push(`pub extend Provided with ${traitName}::{${capName}}`)
          }
        }
        if (!usedFnNames.has(accName)) {
          usedFnNames.add(accName)
          const getDoc = formatDocLines({
            docBody: [],
            doc: `Retrieve \`${svcName}\` from the Effect environment.`,
            upstream: upstreamRef,
            tsSig: exp.tsSig,
            apiUrl: exp.apiUrl,
            sourceUrl: exp.sourceUrl,
          })
          pubBlocks.push(`${getDoc}\npub fn[E, R : ${traitName}] ${accName}() -> ${effPfx}Effect[${svcName}, E, R] {\n  let _cap : (R) -> ${effPfx}Provided[${svcName}] = ${traitName}::${capName}\n  ignore(_cap)\n  ${effPfx}service(${traitName}::${capName})\n}`)
        }

        // B7 + Phase 10 WS-1: NEVER emit prototype methods for value services or raw Node.js EventEmitter/Socket/Dispatcher handle wrappers!
        const isRawHostHandleService =
          svcName === "IncomingMessage" || svcName === "NetSocket" || svcName === "Dispatcher"
        // Phase 10B-1 (WS-4): Service property getters (e.g. `Path.sep`, `KeyValueStore.{clear,size,keys,isEmpty}`)
        // and rest-array params (`Path.{join,resolve}`) for subsumed `gen-mbt` services.
        const ALLOW_SERVICE_PROPERTIES = new Set(["Path", "KeyValueStore"])
        const ALLOW_SERVICE_REST_ARRAY = new Set(["Path"])
        if (!exp.isValueService && !isRawHostHandleService) {
          for (const m of exp.methods ?? []) {
            if (m.name.startsWith("__@")) continue
            const isProp = m.kind === "property" && ALLOW_SERVICE_PROPERTIES.has(svcName)
            if (m.kind !== "method" && !isProp) continue
            if (!isProp && m.params?.[0]?.name === "selfOrOptions") continue
            const mUpRef = `${upstreamRef}.${m.name}`
            if (handOverlay.upstreamRefs?.has(mUpRef) || SUPPRESSED_UPSTREAM.has(mUpRef)) continue
            const renamedSvc = Object.hasOwn(RENAMED_UPSTREAM, mUpRef) ? RENAMED_UPSTREAM[mUpRef] : null
            const mName = renamedSvc?.name ?? ident(m.name)
            const methodKey = `${renamedSvc?.type ?? svcName}::${mName}`
            if (usedFnNames.has(methodKey)) continue
            const mRetShape = isProp ? m.retShape : m.returnShape
            const mRetType = isProp ? m.typeStr : m.returnType
            const retKind = mRetShape?.kind
            const hasER = retKind === "effect" || ((retKind === "stream" || retKind === "sink") && (pkgName === "Stream" || canDependOn(pkgName, "Stream")))
            const ffiSnap = snapshotFfiState()
            const ctx = makeTypeVarCtx(isProp ? [] : m.typeParams, {
              allowOuterE: hasER,
              allowOuterR: hasER,
              allowDurationInput: true,
              modSpec,
              returnTypeStr: mRetShape?.a ?? mRetType ?? "",
              outerErrStr: hasER ? (mRetShape?.e ?? "") : "",
              outerErrResolved: hasER ? (mRetShape?.eResolved ?? "") : "",
              outerEnvStr: hasER ? (mRetShape?.r ?? "") : "",
            })
            const bp = buildParams(isProp ? [] : m.params, svcName, m.name, ctx, {
              reservedSelf: true,
              allowRestArray: ALLOW_SERVICE_REST_ARRAY.has(svcName),
            })
            if (!bp || ctx.flags.hasUnusableFallbackER) {
              restoreFfiState(ffiSnap)
              continue
            }
            const { mbtParams, directFfiParams, jsArgNames, jsCallArgs, directCallExprs, durTparams, extraDocNotes } = bp
            const allMbtParams = [`self : ${svcName}`, ...mbtParams]
            const hasSelfFfiCollision = directFfiParams.some((fp) => fp.startsWith("self_ "))
            const recvFfiName = hasSelfFfiCollision ? "recv_" : "self_"
            const allFfiParams = [`${recvFfiName} : ${svcName}`, ...directFfiParams]
            const allJsArgs = [recvFfiName, ...jsArgNames]
            const allCalls = ["self", ...directCallExprs]
            const jsMemberExpr = isProp ? `${recvFfiName}.${m.name}` : `${recvFfiName}.${m.name}(${jsCallArgs.join(", ")})`
            const retCtx = INT32_RETURN_INDEX_FNS.has(`${svcName}.${m.name}`)
              ? { ...ctx, forceTuple2IndexInt32: true }
              : ctx

            if (retKind === "effect") {
              const retAMapped = mapType(mRetShape.a ?? "unknown", "out", `${svcName}${pascal(m.name)}Result`, retCtx, extractReturnShapeAMeta(mRetShape)) ?? mapUnknown(`${svcName}Result`, retCtx)
              if (ctx.flags.hasUnusableFallbackER) {
                restoreFfiState(ffiSnap)
                continue
              }
              const ffiName = allocFfiName(`ffi_svc_${snake(svcName)}_${mName}`)
              usedFnNames.add(methodKey)
              ffiBlocks.push(`extern "js" fn ${ffiName}(${allFfiParams.join(", ")}) -> @ffi.Js =\n  #| (${allJsArgs.join(", ")}) => ${jsMemberExpr}`)
              const errInfo = classifyTsError(mRetShape.e, ctx, mRetShape.eResolved)
              const { reqConstraint, capLines } = collectReqs(mRetShape.r, "R")
              const effRetSig = `${effPfx}Effect[${retAMapped.mbt}, ${errInfo.mbtErr}, R]`
              const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, {
                includeE: errInfo.mode === "poly",
                reqVar: "R",
                reqConstraint,
                usedText: `${allMbtParams.join(", ")} -> ${effRetSig}`,
                errorConstrainedVars: errorConstrainedVarsFor(errInfo, ctx),
              })
              const rawEff = `${ffiName}(${allCalls.join(", ")})`
              const mappedEff = retAMapped.needsConversion
                ? `@ffi.ffi_map(${rawEff}, fn(_ev) { let _ec : ${retAMapped.mbt} = ${fromJsExpr("_ev", retAMapped)}; @ffi.js(_ec) })`
                : rawEff
              const finalEff = wrapEffectWithError(mappedEff, errInfo)
              const extraLines = [...extraDocNotes, ...errorUnionDocLines(errInfo)]
              const mDoc = formatDocLines({
                docBody: m.docBody,
                doc: m.doc,
                upstream: mUpRef,
                tsSig: m.tsSig,
                apiUrl: exp.apiUrl,
                sourceUrl: mod.sourceBaseUrl && m.sourceLine ? `${mod.sourceBaseUrl}#L${m.sourceLine}` : exp.sourceUrl,
                extraLines,
              })
              const errWitness = errorWitnessLinesFor(tparams)
              recordOpaqueReturnFields(retAMapped, mRetShape.aReturnFields, mRetShape.aReturnFieldsMeta, { modSpec, upstreamRef: mUpRef })
              pubBlocks.push(`${mDoc}\npub fn[${tparams.join(", ")}] ${methodKey}(${allMbtParams.join(", ")}) -> ${effRetSig} {\n${capLines}${errWitness}  ${finalEff}\n}`)
            } else if (retKind === "stream" && (pkgName === "Stream" || canDependOn(pkgName, "Stream"))) {
              const retAMapped = mapType(mRetShape.a ?? "unknown", "out", `${svcName}${pascal(m.name)}Elem`, retCtx, extractReturnShapeAMeta(mRetShape)) ?? mapUnknown(`${svcName}Elem`, retCtx)
              if (ctx.flags.hasUnusableFallbackER) {
                restoreFfiState(ffiSnap)
                continue
              }
              const ffiName = allocFfiName(`ffi_svc_${snake(svcName)}_${mName}`)
              usedFnNames.add(methodKey)
              ffiBlocks.push(`extern "js" fn ${ffiName}(${allFfiParams.join(", ")}) -> @ffi.Js =\n  #| (${allJsArgs.join(", ")}) => ${jsMemberExpr}`)
              const errInfo = classifyTsError(mRetShape.e, ctx, mRetShape.eResolved)
              const { reqConstraint, capLines } = collectReqs(mRetShape.r, "R")
              const streamRetSig = `${streamPfx}Stream[${retAMapped.mbt}, ${errInfo.mbtErr}, R]`
              const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, {
                includeE: errInfo.mode === "poly",
                reqVar: "R",
                reqConstraint,
                usedText: `${allMbtParams.join(", ")} -> ${streamRetSig}`,
                errorConstrainedVars: errorConstrainedVarsFor(errInfo, ctx),
              })
              const rawStream = `${ffiName}(${allCalls.join(", ")})`
              const mappedStream = retAMapped.needsConversion
                ? `@ffi.ffi_stream_map(${rawStream}, fn(_sv) { let _sc : ${retAMapped.mbt} = ${fromJsExpr("_sv", retAMapped)}; @ffi.js(_sc) })`
                : rawStream
              const finalStream = wrapStreamWithError(mappedStream, errInfo)
              const extraLines = [...extraDocNotes, ...errorUnionDocLines(errInfo)]
              const mDoc = formatDocLines({
                docBody: m.docBody,
                doc: m.doc,
                upstream: mUpRef,
                tsSig: m.tsSig,
                apiUrl: exp.apiUrl,
                sourceUrl: mod.sourceBaseUrl && m.sourceLine ? `${mod.sourceBaseUrl}#L${m.sourceLine}` : exp.sourceUrl,
                extraLines,
              })
              const errWitness = errorWitnessLinesFor(tparams)
              recordOpaqueReturnFields(retAMapped, mRetShape.aReturnFields, mRetShape.aReturnFieldsMeta, { modSpec, upstreamRef: mUpRef })
              pubBlocks.push(`${mDoc}\npub fn[${tparams.join(", ")}] ${methodKey}(${allMbtParams.join(", ")}) -> ${streamRetSig} {\n${capLines}${errWitness}  ${finalStream}\n}`)
            } else if (retKind === "sink" && (pkgName === "Stream" || canDependOn(pkgName, "Stream"))) {
              const retAMapped = mapType(mRetShape.a ?? "void", "out", `${svcName}${pascal(m.name)}Done`, retCtx, extractReturnShapeAMeta(mRetShape)) ?? { mbt: "Unit" }
              const inMapped = mapType(mRetShape.in ?? "unknown", "in", `${svcName}${pascal(m.name)}In`, ctx) ?? mapUnknown(`${svcName}In`, ctx)
              if (ctx.flags.hasUnusableFallbackER) {
                restoreFfiState(ffiSnap)
                continue
              }
              const ffiName = allocFfiName(`ffi_svc_${snake(svcName)}_${mName}`)
              usedFnNames.add(methodKey)
              ffiBlocks.push(`extern "js" fn ${ffiName}(${allFfiParams.join(", ")}) -> @ffi.Js =\n  #| (${allJsArgs.join(", ")}) => ${jsMemberExpr}`)
              const errInfo = classifyTsError(mRetShape.e, ctx, mRetShape.eResolved)
              const { reqConstraint, capLines } = collectReqs(mRetShape.r, "R")
              const sinkRetSig = `${streamPfx}Sink[${retAMapped.mbt}, ${inMapped.mbt}, ${errInfo.mbtErr}, R]`
              const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, {
                includeE: errInfo.mode === "poly",
                reqVar: "R",
                reqConstraint,
                usedText: `${allMbtParams.join(", ")} -> ${sinkRetSig}`,
                errorConstrainedVars: errorConstrainedVarsFor(errInfo, ctx),
              })
              const rawSink = `${ffiName}(${allCalls.join(", ")})`
              const mappedSink = retAMapped.needsConversion
                ? `@ffi.ffi_sink_map(${rawSink}, fn(_kv) { let _kc : ${retAMapped.mbt} = ${fromJsExpr("_kv", retAMapped)}; @ffi.js(_kc) })`
                : rawSink
              const finalSink = wrapSinkWithError(mappedSink, errInfo)
              const extraLines = [...extraDocNotes, ...errorUnionDocLines(errInfo)]
              const mDoc = formatDocLines({
                docBody: m.docBody,
                doc: m.doc,
                upstream: mUpRef,
                tsSig: m.tsSig,
                apiUrl: exp.apiUrl,
                sourceUrl: mod.sourceBaseUrl && m.sourceLine ? `${mod.sourceBaseUrl}#L${m.sourceLine}` : exp.sourceUrl,
                extraLines,
              })
              const errWitness = errorWitnessLinesFor(tparams)
              recordOpaqueReturnFields(retAMapped, mRetShape.aReturnFields, mRetShape.aReturnFieldsMeta, { modSpec, upstreamRef: mUpRef })
              pubBlocks.push(`${mDoc}\npub fn[${tparams.join(", ")}] ${methodKey}(${allMbtParams.join(", ")}) -> ${sinkRetSig} {\n${capLines}${errWitness}  ${finalSink}\n}`)
            } else {
              const retMapped = mapType(mRetType ?? "void", "out", `${svcName}${pascal(m.name)}Out`, retCtx, { nullable: isProp ? m.nullable : m.returnNullable, typeAliasName: m.returnTypeAliasName, typeAliasModule: m.returnTypeAliasModule, stringLiteralMembers: m.returnStringLiteralMembers }) ?? mapUnknown(`${svcName}Out`, retCtx)
              if (ctx.flags.hasUnusableFallbackER) {
                restoreFfiState(ffiSnap)
                continue
              }
              const ffiName = allocFfiName(`ffi_svc_${snake(svcName)}_${mName}`)
              usedFnNames.add(methodKey)
              ffiBlocks.push(`extern "js" fn ${ffiName}(${allFfiParams.join(", ")}) -> @ffi.Js =\n  #| (${allJsArgs.join(", ")}) => ${jsMemberExpr}`)
              const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, { usedText: `${allMbtParams.join(", ")} -> ${retMapped.mbt}` })
              const tp = tparams.length ? `[${tparams.join(", ")}]` : ""
              const bodyCall = fromJsExpr(`${ffiName}(${allCalls.join(", ")})`, retMapped)
              const mDoc = formatDocLines({
                docBody: m.docBody,
                doc: m.doc,
                upstream: mUpRef,
                tsSig: m.tsSig,
                apiUrl: exp.apiUrl,
                sourceUrl: mod.sourceBaseUrl && m.sourceLine ? `${mod.sourceBaseUrl}#L${m.sourceLine}` : exp.sourceUrl,
                extraLines: extraDocNotes,
              })
              recordOpaqueReturnFields(retMapped, m.returnFields, m.returnFieldsMeta, { modSpec, upstreamRef: mUpRef })
              pubBlocks.push(`${mDoc}\npub fn${tp} ${methodKey}(${allMbtParams.join(", ")}) -> ${retMapped.mbt} {\n  ${bodyCall}\n}`)
            }
          }
        }
        continue
      }

      if (exp.kind === "value") continue

      if (exp.kind === "layer") {
        const fnName = allocFnName(modSpec, exp.name)
        const meta = resolveLayerMeta(modSpec, exp)
        const ffiName = allocFfiName(`ffi_${fnName}`)
        const tparams = [
          ...(meta.hasFixedErr ? [] : ["E"]),
          meta.reqConstraint,
        ]
        ffiBlocks.push(`extern "js" fn ${ffiName}() -> @ffi.Js =\n  #| () => import("${modSpec}").then((m) => m.${exp.name})`)
        const layerRetSig = `${effPfx}Layer[${meta.mbtROut}, ${meta.mbtErr}, RIn]`
        const baseLayer = `${effPfx}Layer::unsafe_from_promise(${ffiName})`
        const finalLayer = wrapLayerWithError(baseLayer, meta.errInfo)
        const extraLines = errorUnionDocLines(meta.errInfo)
        const expDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
          extraLines,
        })
        pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${fnName}() -> ${layerRetSig} {\n${meta.capLines}  ${finalLayer}\n}`)
        continue
      }

      if (exp.kind === "fn" && exp.returnShape?.kind === "layer") {
        const ffiSnap = snapshotFfiState()
        const ctx = makeTypeVarCtx(exp.typeParams, {
          allowOuterE: true,
          allowOuterR: false,
          allowOuterRIn: true,
          allowDurationInput: true,
          modSpec,
          outerErrStr: exp.returnShape.e ?? "",
          outerErrResolved: exp.returnShape.eResolved ?? "",
        })
        const bp = buildParams(exp.params, modShort, exp.name, ctx)
        if (!bp || ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        if (bp.paramMeta?.[0]?.pn === "self") {
          const recvBase = bp.paramMeta[0].mapped?.mbt?.replace(/\[[\s\S]*\]$/, "") ?? ""
          const isLocalRecv =
            recvBase &&
            !recvBase.includes("@") &&
            (emittedTypes.has(recvBase) || opaqueTypes.has(recvBase) || localServices.has(recvBase))
          if (!isLocalRecv) {
            renameFirstParamFromSelf(bp, deriveSelfParamName(bp.paramMeta[0].mapped, bp.seenPn), true)
          }
        }
        const meta = resolveLayerMeta(modSpec, exp.returnShape, ctx)
        const { pubName: fnName, ffiName } = pickPubSymbol(modSpec, exp, bp, {
          mbt: meta.mbtROut.replace(/^@(?:Effect\.)?Provided\[(.*)\]$/, "$1"),
        })
        recordOpaqueInputFields(bp, modSpec)
        const { mbtParams, ffiParams, directFfiParams, jsArgNames, callExprs, directCallExprs, durTparams, extraDocNotes } = bp
        const layerRetSig = `${effPfx}Layer[${meta.mbtROut}, ${meta.mbtErr}, RIn]`
        const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, {
          includeE: !meta.hasFixedErr,
          reqVar: "RIn",
          reqConstraint: meta.reqConstraint,
          usedText: `${mbtParams.join(", ")} -> ${layerRetSig}`,
          errorConstrainedVars: errorConstrainedVarsFor(meta.errInfo, ctx),
        })
        const extraLines = [...extraDocNotes, ...errorUnionDocLines(meta.errInfo)]
        const expDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
          extraLines,
        })

        const errWitness = errorWitnessLinesFor(tparams)
        if (isLazyMod) {
          const loaderFfi = `${ffiName}_load`
          ffiBlocks.push(`extern "js" fn ${loaderFfi}(${ffiParams.join(", ")}) -> @ffi.Js =\n  #| (${jsArgNames.join(", ")}) => import("${modSpec}").then((m) => m.${exp.name}(${jsArgNames.join(", ")}))`)
          const baseLayer = `${effPfx}Layer::unsafe_from_promise(fn() { ${loaderFfi}(${callExprs.join(", ")}) })`
          const finalLayer = wrapLayerWithError(baseLayer, meta.errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${fnName}(${mbtParams.join(", ")}) -> ${layerRetSig} {\n${meta.capLines}${errWitness}  ${finalLayer}\n}`)
        } else {
          ffiBlocks.push(`#module("${modSpec}")\nextern "js" fn ${ffiName}(${directFfiParams.join(", ")}) -> @ffi.Js = "${exp.name}"`)
          const baseLayer = `${effPfx}unsafe_layer_from_js(${ffiName}(${directCallExprs.join(", ")}))`
          const finalLayer = wrapLayerWithError(baseLayer, meta.errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${fnName}(${mbtParams.join(", ")}) -> ${layerRetSig} {\n${meta.capLines}${errWitness}  ${finalLayer}\n}`)
        }
      } else if (exp.kind === "fn" && exp.returnShape?.kind === "effect") {
        const ffiSnap = snapshotFfiState()
        const ctx = makeTypeVarCtx(exp.typeParams, {
          allowOuterE: true,
          allowOuterR: true,
          allowDurationInput: true,
          modSpec,
          returnTypeStr: exp.returnShape.a ?? "",
          outerErrStr: exp.returnShape.e ?? "",
          outerErrResolved: exp.returnShape.eResolved ?? "",
          outerEnvStr: exp.returnShape.r ?? "",
        })
        const bp = buildParams(exp.params, modShort, exp.name, ctx)
        if (!bp || ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { mbtParams, ffiParams, directFfiParams, jsArgNames, callExprs, directCallExprs, durTparams, extraDocNotes } = bp
        const retCtx = INT32_RETURN_INDEX_FNS.has(`${modShort}.${exp.name}`)
          ? { ...ctx, forceTuple2IndexInt32: true }
          : ctx
        const retAMapped = mapType(exp.returnShape.a ?? "unknown", "out", `${modShort}${pascal(exp.name)}Result`, retCtx, extractReturnShapeAMeta(exp.returnShape)) ?? mapUnknown(`${modShort}Result`, retCtx)
        if (ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { pubName, ffiName } = pickPubSymbol(modSpec, exp, bp, retAMapped)
        recordOpaqueInputFields(bp, modSpec)
        recordOpaqueReturnFields(retAMapped, exp.returnShape.aReturnFields, exp.returnShape.aReturnFieldsMeta, { modSpec, upstreamRef })
        const errInfo = classifyTsError(exp.returnShape.e, ctx, exp.returnShape.eResolved)
        const { reqConstraint, capLines } = collectReqs(exp.returnShape.r, "R")
        const effRetSig = `${effPfx}Effect[${retAMapped.mbt}, ${errInfo.mbtErr}, R]`
        const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, {
          includeE: errInfo.mode === "poly",
          reqVar: "R",
          reqConstraint,
          usedText: `${mbtParams.join(", ")} -> ${effRetSig}`,
          errorConstrainedVars: errorConstrainedVarsFor(errInfo, ctx),
        })
        const extraLines = [...extraDocNotes, ...errorUnionDocLines(errInfo)]
        const expDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
          extraLines,
        })

        const errWitness = errorWitnessLinesFor(tparams)
        if (isLazyMod) {
          ffiBlocks.push(`extern "js" fn ${ffiName}_run(${ffiParams.join(", ")}) -> @ffi.Js =\n  #| (${jsArgNames.join(", ")}) => import("${modSpec}").then((m) => m.${exp.name}(${jsArgNames.join(", ")}))`)
          const rawEff = `@ffi.ffi_flat_map(@ffi.ffi_promise(fn() { ${ffiName}_run(${callExprs.join(", ")}) }), fn(eff) { eff })`
          const mappedEff = retAMapped.needsConversion
            ? `@ffi.ffi_map(${rawEff}, fn(_ev) { let _ec : ${retAMapped.mbt} = ${fromJsExpr("_ev", retAMapped)}; @ffi.js(_ec) })`
            : rawEff
          const finalEff = wrapEffectWithError(mappedEff, errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${pubName}(${mbtParams.join(", ")}) -> ${effRetSig} {\n${capLines}${errWitness}  ${finalEff}\n}`)
        } else {
          ffiBlocks.push(`#module("${modSpec}")\nextern "js" fn ${ffiName}(${directFfiParams.join(", ")}) -> @ffi.Js = "${exp.name}"`)
          const rawEff = `${ffiName}(${directCallExprs.join(", ")})`
          const mappedEff = retAMapped.needsConversion
            ? `@ffi.ffi_map(${rawEff}, fn(_ev) { let _ec : ${retAMapped.mbt} = ${fromJsExpr("_ev", retAMapped)}; @ffi.js(_ec) })`
            : rawEff
          const finalEff = wrapEffectWithError(mappedEff, errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${pubName}(${mbtParams.join(", ")}) -> ${effRetSig} {\n${capLines}${errWitness}  ${finalEff}\n}`)
        }
      } else if (exp.kind === "fn" && exp.returnShape?.kind === "stream" && (pkgName === "Stream" || canDependOn(pkgName, "Stream"))) {
        const ffiSnap = snapshotFfiState()
        const ctx = makeTypeVarCtx(exp.typeParams, {
          allowOuterE: true,
          allowOuterR: true,
          allowDurationInput: true,
          modSpec,
          returnTypeStr: exp.returnShape.a ?? "",
          outerErrStr: exp.returnShape.e ?? "",
          outerErrResolved: exp.returnShape.eResolved ?? "",
          outerEnvStr: exp.returnShape.r ?? "",
        })
        const bp = buildParams(exp.params, modShort, exp.name, ctx)
        if (!bp || ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { mbtParams, ffiParams, directFfiParams, jsArgNames, callExprs, directCallExprs, durTparams, extraDocNotes } = bp
        const retCtx = INT32_RETURN_INDEX_FNS.has(`${modShort}.${exp.name}`)
          ? { ...ctx, forceTuple2IndexInt32: true }
          : ctx
        const retAMapped = mapType(exp.returnShape.a ?? "unknown", "out", `${modShort}${pascal(exp.name)}Elem`, retCtx, extractReturnShapeAMeta(exp.returnShape)) ?? mapUnknown(`${modShort}Elem`, retCtx)
        if (ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { pubName, ffiName } = pickPubSymbol(modSpec, exp, bp, retAMapped)
        recordOpaqueInputFields(bp, modSpec)
        recordOpaqueReturnFields(retAMapped, exp.returnShape.aReturnFields, exp.returnShape.aReturnFieldsMeta, { modSpec, upstreamRef })
        const errInfo = classifyTsError(exp.returnShape.e, ctx, exp.returnShape.eResolved)
        const { reqConstraint, capLines } = collectReqs(exp.returnShape.r, "R")
        const streamRetSig = `${streamPfx}Stream[${retAMapped.mbt}, ${errInfo.mbtErr}, R]`
        const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, {
          includeE: errInfo.mode === "poly",
          reqVar: "R",
          reqConstraint,
          usedText: `${mbtParams.join(", ")} -> ${streamRetSig}`,
          errorConstrainedVars: errorConstrainedVarsFor(errInfo, ctx),
        })
        const extraLines = [...extraDocNotes, ...errorUnionDocLines(errInfo)]
        const expDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
          extraLines,
        })

        const errWitness = errorWitnessLinesFor(tparams)
        if (isLazyMod) {
          // B4: Lazy peer-dep Stream MUST use ffi_stream_unwrap(ffi_promise(...)) — NEVER ffi_flat_map!
          ffiBlocks.push(`extern "js" fn ${ffiName}_run(${ffiParams.join(", ")}) -> @ffi.Js =\n  #| (${jsArgNames.join(", ")}) => import("${modSpec}").then((m) => m.${exp.name}(${jsArgNames.join(", ")}))`)
          const rawStream = `@ffi.ffi_stream_unwrap(@ffi.ffi_promise(fn() { ${ffiName}_run(${callExprs.join(", ")}) }))`
          const mappedStream = retAMapped.needsConversion
            ? `@ffi.ffi_stream_map(${rawStream}, fn(_sv) { let _sc : ${retAMapped.mbt} = ${fromJsExpr("_sv", retAMapped)}; @ffi.js(_sc) })`
            : rawStream
          const finalStream = wrapStreamWithError(mappedStream, errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${pubName}(${mbtParams.join(", ")}) -> ${streamRetSig} {\n${capLines}${errWitness}  ${finalStream}\n}`)
        } else {
          ffiBlocks.push(`#module("${modSpec}")\nextern "js" fn ${ffiName}(${directFfiParams.join(", ")}) -> @ffi.Js = "${exp.name}"`)
          const rawStream = `${ffiName}(${directCallExprs.join(", ")})`
          const mappedStream = retAMapped.needsConversion
            ? `@ffi.ffi_stream_map(${rawStream}, fn(_sv) { let _sc : ${retAMapped.mbt} = ${fromJsExpr("_sv", retAMapped)}; @ffi.js(_sc) })`
            : rawStream
          const finalStream = wrapStreamWithError(mappedStream, errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${pubName}(${mbtParams.join(", ")}) -> ${streamRetSig} {\n${capLines}${errWitness}  ${finalStream}\n}`)
        }
      } else if (exp.kind === "fn" && exp.returnShape?.kind === "sink" && (pkgName === "Stream" || canDependOn(pkgName, "Stream"))) {
        const ffiSnap = snapshotFfiState()
        const ctx = makeTypeVarCtx(exp.typeParams, {
          allowOuterE: true,
          allowOuterR: true,
          allowDurationInput: true,
          modSpec,
          returnTypeStr: exp.returnShape.a ?? "",
          outerErrStr: exp.returnShape.e ?? "",
          outerErrResolved: exp.returnShape.eResolved ?? "",
          outerEnvStr: exp.returnShape.r ?? "",
        })
        const bp = buildParams(exp.params, modShort, exp.name, ctx)
        if (!bp || ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { mbtParams, ffiParams, directFfiParams, jsArgNames, callExprs, directCallExprs, durTparams, extraDocNotes } = bp
        const retAMapped = mapType(exp.returnShape.a ?? "void", "out", `${modShort}${pascal(exp.name)}Done`, ctx, extractReturnShapeAMeta(exp.returnShape)) ?? { mbt: "Unit" }
        const inMapped = mapType(exp.returnShape.in ?? "unknown", "in", `${modShort}${pascal(exp.name)}In`, ctx) ?? mapUnknown(`${modShort}In`, ctx)
        if (ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { pubName, ffiName } = pickPubSymbol(modSpec, exp, bp, retAMapped)
        recordOpaqueInputFields(bp, modSpec)
        recordOpaqueReturnFields(retAMapped, exp.returnShape.aReturnFields, exp.returnShape.aReturnFieldsMeta, { modSpec, upstreamRef })
        const errInfo = classifyTsError(exp.returnShape.e, ctx, exp.returnShape.eResolved)
        const { reqConstraint, capLines } = collectReqs(exp.returnShape.r, "R")
        const sinkRetSig = `${streamPfx}Sink[${retAMapped.mbt}, ${inMapped.mbt}, ${errInfo.mbtErr}, R]`
        const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, {
          includeE: errInfo.mode === "poly",
          reqVar: "R",
          reqConstraint,
          usedText: `${mbtParams.join(", ")} -> ${sinkRetSig}`,
          errorConstrainedVars: errorConstrainedVarsFor(errInfo, ctx),
        })
        const extraLines = [...extraDocNotes, ...errorUnionDocLines(errInfo)]
        const expDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
          extraLines,
        })

        const errWitness = errorWitnessLinesFor(tparams)
        if (isLazyMod) {
          // B4: Lazy peer-dep Sink MUST use ffi_sink_unwrap(ffi_promise(...)) — NEVER raw ffi_promise!
          ffiBlocks.push(`extern "js" fn ${ffiName}_run(${ffiParams.join(", ")}) -> @ffi.Js =\n  #| (${jsArgNames.join(", ")}) => import("${modSpec}").then((m) => m.${exp.name}(${jsArgNames.join(", ")}))`)
          const rawSink = `@ffi.ffi_sink_unwrap(@ffi.ffi_promise(fn() { ${ffiName}_run(${callExprs.join(", ")}) }))`
          const mappedSink = retAMapped.needsConversion
            ? `@ffi.ffi_sink_map(${rawSink}, fn(_kv) { let _kc : ${retAMapped.mbt} = ${fromJsExpr("_kv", retAMapped)}; @ffi.js(_kc) })`
            : rawSink
          const finalSink = wrapSinkWithError(mappedSink, errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${pubName}(${mbtParams.join(", ")}) -> ${sinkRetSig} {\n${capLines}${errWitness}  ${finalSink}\n}`)
        } else {
          ffiBlocks.push(`#module("${modSpec}")\nextern "js" fn ${ffiName}(${directFfiParams.join(", ")}) -> @ffi.Js = "${exp.name}"`)
          const rawSink = `${ffiName}(${directCallExprs.join(", ")})`
          const mappedSink = retAMapped.needsConversion
            ? `@ffi.ffi_sink_map(${rawSink}, fn(_kv) { let _kc : ${retAMapped.mbt} = ${fromJsExpr("_kv", retAMapped)}; @ffi.js(_kc) })`
            : rawSink
          const finalSink = wrapSinkWithError(mappedSink, errInfo)
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${pubName}(${mbtParams.join(", ")}) -> ${sinkRetSig} {\n${capLines}${errWitness}  ${finalSink}\n}`)
        }
      } else if (exp.kind === "fn") {
        // B10: For `u: unknown` type guards (`is*`), emit `pub fn[A] is_foo(u : A) -> Bool`
        const isUnknownTypeGuard =
          !isLazyMod &&
          /^is[A-Z]/.test(exp.name) &&
          exp.params?.length === 1 &&
          !exp.params[0].optional &&
          !exp.params[0].isRest &&
          (exp.params[0].typeStr ?? "").trim() === "unknown" &&
          (exp.returnType === "boolean" || /\bis\b/.test(exp.returnType ?? ""))

        if (isUnknownTypeGuard) {
          const ctx = makeTypeVarCtx([], { modSpec })
          const tv = ["A", "T", "U", "V"].find((c) => !ctx.taken.has(c)) ?? "T1"
          const p0 = exp.params[0]
          const pn = p0.name === "self" || p0.name === "self_" ? "value" : ident(p0.name)
          const fnName = allocFnName(modSpec, exp.name)
          const ffiName = allocFfiName(`ffi_${fnName}`)
          const expDoc = formatDocLines({
            docBody: exp.docBody,
            doc: exp.doc,
            upstream: upstreamRef,
            tsSig: exp.tsSig,
            apiUrl: exp.apiUrl,
            sourceUrl: exp.sourceUrl,
          })
          ffiBlocks.push(`#module("${modSpec}")\nextern "js" fn ${ffiName}(${pn} : @ffi.Js) -> Bool = "${exp.name}"`)
          pubBlocks.push(`${expDoc}\npub fn[${tv}] ${fnName}(${pn} : ${tv}) -> Bool {\n  ${ffiName}(@ffi.js(${pn}))\n}`)
          continue
        }

        const ffiSnap = snapshotFfiState()
        const ctx = makeTypeVarCtx(exp.typeParams, {
          allowOuterE: isLazyMod,
          allowOuterR: isLazyMod,
          allowDurationInput: true,
          modSpec,
          returnTypeStr: exp.returnType ?? "",
        })
        const bp = buildParams(exp.params, modShort, exp.name, ctx)
        if (!bp || ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { mbtParams, ffiParams, directFfiParams, jsArgNames, callExprs, directCallExprs, durTparams, extraDocNotes } = bp
        const retCtx = INT32_RETURN_INDEX_FNS.has(`${modShort}.${exp.name}`)
          ? { ...ctx, forceTuple2IndexInt32: true }
          : ctx
        const retMapped = mapType(exp.returnType ?? "void", "out", `${modShort}${pascal(exp.name)}Out`, retCtx, {
          nullable: exp.returnNullable,
          typeAliasName: exp.returnTypeAliasName,
          typeAliasModule: exp.returnTypeAliasModule,
          stringLiteralMembers: exp.returnStringLiteralMembers,
        })
        if (!retMapped || ctx.flags.hasUnusableFallbackER) {
          restoreFfiState(ffiSnap)
          continue
        }
        const { pubName, ffiName } = pickPubSymbol(modSpec, exp, bp, retMapped)
        recordOpaqueInputFields(bp, modSpec)
        recordOpaqueReturnFields(retMapped, exp.returnFields, exp.returnFieldsMeta, { modSpec, upstreamRef })
        const expDoc = formatDocLines({
          docBody: exp.docBody,
          doc: exp.doc,
          upstream: upstreamRef,
          tsSig: exp.tsSig,
          apiUrl: exp.apiUrl,
          sourceUrl: exp.sourceUrl,
          extraLines: extraDocNotes,
        })

        if (isLazyMod) {
          const effRetSig = `${effPfx}Effect[${retMapped.mbt}, E, R]`
          const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, { includeE: true, reqVar: "R", usedText: `${mbtParams.join(", ")} -> ${effRetSig}` })
          ffiBlocks.push(`extern "js" fn ${ffiName}_run(${ffiParams.join(", ")}) -> @ffi.Js =\n  #| (${jsArgNames.join(", ")}) => import("${modSpec}").then((m) => m.${exp.name}(${jsArgNames.join(", ")}))`)
          const rawEff = `@ffi.ffi_promise(fn() { ${ffiName}_run(${callExprs.join(", ")}) })`
          const wrappedEff = retMapped.needsConversion
            ? `@ffi.ffi_map(${rawEff}, fn(_ev) { let _ec : ${retMapped.mbt} = ${fromJsExpr("_ev", retMapped)}; @ffi.js(_ec) })`
            : rawEff
          pubBlocks.push(`${expDoc}\npub fn[${tparams.join(", ")}] ${pubName}(${mbtParams.join(", ")}) -> ${effRetSig} {\n  ${effPfx}unsafe_from_js(${wrappedEff})\n}`)
        } else if (
          retMapped.isEffectResult &&
          handOverlay.suberrors?.has(retMapped.errMapped?.mbt) &&
          handOverlay.allTopFns?.has("decode_effect_result") &&
          !retMapped.okMapped?.needsConversion
        ) {
          const raiseRetSig = `${retMapped.okMapped.mbt} raise ${retMapped.errMapped.mbt}`
          const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, { usedText: `${mbtParams.join(", ")} -> ${raiseRetSig}` })
          const tp = tparams.length ? `[${tparams.join(", ")}]` : ""
          ffiBlocks.push(`#module("${modSpec}")\nextern "js" fn ${ffiName}(${directFfiParams.join(", ")}) -> @ffi.Js = "${exp.name}"`)
          pubBlocks.push(`${expDoc}\npub fn${tp} ${pubName}(${mbtParams.join(", ")}) -> ${raiseRetSig} {\n  decode_effect_result(${ffiName}(${directCallExprs.join(", ")}))\n}`)
        } else {
          const tparams = assembleTparams([...ctx.boundInputTypeVars], durTparams, { usedText: `${mbtParams.join(", ")} -> ${retMapped.mbt}` })
          const tp = tparams.length ? `[${tparams.join(", ")}]` : ""
          const canDirectRet =
            !retMapped.isTypeVar &&
            !retMapped.needsConversion &&
            !retMapped.optional &&
            isDirectFfiReturnType(retMapped.mbt)
          const ffiRet = canDirectRet ? retMapped.mbt : "@ffi.Js"
          ffiBlocks.push(`#module("${modSpec}")\nextern "js" fn ${ffiName}(${directFfiParams.join(", ")}) -> ${ffiRet} = "${exp.name}"`)
          const bodyCall = canDirectRet
            ? `${ffiName}(${directCallExprs.join(", ")})`
            : fromJsExpr(`${ffiName}(${directCallExprs.join(", ")})`, retMapped)
          const warnAttr =
            retMapped.isEffectResult &&
            (retMapped.errMapped?.isDomainError || handOverlay.suberrors?.has(retMapped.errMapped?.mbt))
              ? '#warnings("-result_error_return")\n'
              : ""
          pubBlocks.push(`${expDoc}\n${warnAttr}pub fn${tp} ${pubName}(${mbtParams.join(", ")}) -> ${retMapped.mbt} {\n  ${bodyCall}\n}`)
        }
      }
    }

    if (pubBlocks.length > 0) {
      const segs = modSpec === mod.pkgName ? ["index"] : modSpec.split("/").slice(mod.pkgName === "effect" ? 1 : 2)
      let stem = snake(segs[segs.length - 1] || "index")
      if (usedModStems.has(stem)) {
        stem = segs.length > 1 ? `${snake(segs[segs.length - 2])}_${stem}` : `${stem}_module`
      }
      let finalStem = stem
      let n = 2
      while (usedModStems.has(finalStem)) finalStem = `${stem}_${n++}`
      usedModStems.add(finalStem)

      const modLines = [
        `// Generated by scripts/gen-ui.mjs from tsrs semantic IR (\`${modSpec}\`) for ${pkgName}. Do not edit.`,
        "",
      ]
      for (const b of pubBlocks) modLines.push(`///|\n${b}\n`)
      moduleFiles.push({
        fileName: `${finalStem}.generated.mbt`,
        modSpec,
        text: modLines.join("\n"),
        fnCount: pubBlocks.length,
      })
      totalPubDecls += pubBlocks.length
    }
  }

  // Round 2 (#8): Prune unreferenced opaque handles & enums before writing types.generated.mbt
  const usedCodeText = [...moduleFiles.map((mf) => mf.text), ...ffiBlocks].join("\n")
  for (const hName of [...opaqueTypes.keys()]) {
    if (!new RegExp(`\\b${hName}\\b`).test(usedCodeText)) {
      opaqueTypes.delete(hName)
    }
  }
  for (const eName of [...generatedEnums.keys()]) {
    if (!new RegExp(`\\b${eName}\\b`).test(usedCodeText)) {
      generatedEnums.delete(eName)
    }
  }

  // Phase 10 WS-1.2: Identify opaque handles already returned by any pub fn in this package.
  // Use greedy `[^\n]*` so callback params `() -> ...` inside the param list do NOT match as the return type!
  const returnedOpaqueTypes = new Set([...(handOverlay.constructedTypes ?? [])])
  const allModText = moduleFiles.map((mf) => mf.text).join("\n")
  for (const m of allModText.matchAll(/^pub\s+(?:async\s+)?fn(?:\[[^\]]*\])?\s+[\w:]+\s*\([^\n]*\)\s*->\s*([^\n{=]+)/gm)) {
    for (const id of (m[1] ?? "").match(/\b[A-Z][A-Za-z0-9_]*\b/g) ?? []) {
      returnedOpaqueTypes.add(id)
    }
  }

  const emittedFromJson = []
  const disqualifiedFromJson = []
  const emittedRecordGetters = []
  const opaqueMakeBlocks = new Map()
  for (const hName of [...opaqueTypes.keys()].sort()) {
    const inInfo = opaqueInputFields.get(hName)
    const makeKey = `${hName}::make`
    if (
      !returnedOpaqueTypes.has(hName) &&
      !handOverlay.genericTypes?.has(hName) &&
      !usedFnNames.has(makeKey) &&
      inInfo &&
      !inInfo.conflict &&
      inInfo.fields.length > 0
    ) {
      const makeRes = mapOptionBagFields(
        inInfo.fields,
        {
          activeTypeVars: new Map(),
          candidateTypeVars: new Set(),
          unconstrainedTpNames: new Set(),
          specializedTypeVars: new Map(),
          taken: new Set(),
          boundInputTypeVars: new Set(),
          allowDurationInput: true,
          modSpec: inInfo.declMod || inInfo.modSpec,
          flags: { hasUnusableFallbackER: false },
        },
        {
          modShort: hName,
          scopeLabel: "make",
          seenNames: new Set(),
          isReqBag: false,
          requireAllRequiredFields: true,
          recordCallbackStats: false,
          allowExistingOpaque: true,
        },
      )
      if (makeRes) {
        usedFnNames.add(makeKey)
        const makeFfiName = allocOrReuseOptsFfi(makeRes.mappedFields, `ffi_make_${snake(hName)}`, { required: true })
        const makePackExpr = emitOptionPackExpr(makeRes.mappedFields, makeFfiName)
        const extraMakeDocs = makeRes.extraDocNotes.length ? `\n///\n${makeRes.extraDocNotes.map((l) => `/// ${l}`).join("\n")}` : ""
        opaqueMakeBlocks.set(
          hName,
          `///|\n/// Construct a \`${hName}\` option/configuration handle.${extraMakeDocs}\n///\n/// - **Extension**: Generated typed constructor for opaque handle \`${hName}\`.\npub fn ${makeKey}(${makeRes.mbtParams.join(", ")}) -> ${hName} {\n  ${makePackExpr}.cast()\n}\n`,
        )
      }
    }
  }
  const files = {}
  if (layerEnvStructs.size > 0) {
    const envLines = [
      `// Generated layer environments by scripts/gen-ui.mjs for ${pkgName}. Do not edit.`,
      "",
    ]
    for (const [name, info] of [...layerEnvStructs.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
      const fields = info.services
        .map((s) => `  ${snake(s.type.replace(/^@[^.]+\./, ""))} : ${effPfx}Provided[${s.type}]`)
        .join("\n")
      const impls = info.services
        .map((s) => {
          const field = snake(s.type.replace(/^@[^.]+\./, ""))
          return `///|\npub impl ${s.trait} for ${name} with fn ${s.cap}(self) {\n  self.${field}\n}\n`
        })
        .join("\n")
      envLines.push(
        `///|\n/// Services provided together by one upstream layer.\n///\n/// - **Extension**: Generated phantom environment for \`${info.services.map((s) => s.type).join("`, `")}\`.\n#warnings("-struct_never_constructed")\npub struct ${name} {\n${fields}\n}\n\n${impls}`,
      )
    }
    files["layer_env.generated.mbt"] = envLines.join("\n")
  }
  if (opaqueTypes.size > 0 || generatedEnums.size > 0) {
    const typeLines = [
      `// Generated auxiliary types and named string-union enums by scripts/gen-ui.mjs for ${pkgName}. Do not edit.`,
      "",
    ]
    for (const [hName, doc] of [...opaqueTypes.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
      const tDoc = doc ? `/// ${doc}\n///\n/// - **Extension**: Generated opaque handle for \`${pkgName}\`.\n` : `/// - **Extension**: Generated opaque handle for \`${pkgName}\`.\n`
      typeLines.push(`///|\n${tDoc}#external\npub type ${hName}\n`)

      // Phase 11A.2 + Round 2 (Opus F1/F3): Emit clean typed property getters for plain-data-record `#external` handles
      const rfInfo = opaqueReturnFields.get(hName)
      if (rfInfo?.fields?.length) {
        // Only unwrap `T | undefined` / `T | null` (NOT `Array[T]`, `Map[String, T]`, `Option<T>`),
        // because IR `f.typeDeclModule`/`f.typeDeclName` identifies the outermost field type.
        const unwrapDirectLocalHandle = (m) => {
          if (!m) return null
          if (m.optional && !m.isEffectOption && m.baseMapped) return unwrapDirectLocalHandle(m.baseMapped)
          return opaqueTypes.has(m.mbt) ? m.mbt : null
        }
        for (const f of rfInfo.fields) {
          const memUpRef =
            !rfInfo.multiOwner && rfInfo.declMod && rfInfo.declName
              ? `${rfInfo.declMod}.${rfInfo.declName}.${f.name}`
              : null
          if (memUpRef && (handOverlay.upstreamRefs?.has(memUpRef) || SUPPRESSED_UPSTREAM.has(memUpRef))) continue
          const renamedField = memUpRef && Object.hasOwn(RENAMED_UPSTREAM, memUpRef) ? RENAMED_UPSTREAM[memUpRef] : null
          const mName = renamedField?.name ?? ident(f.name)
          const getterKey = `${hName}::${mName}`
          if (usedFnNames.has(getterKey)) continue

          const rawFieldType = f.optional && !/\bundefined\b/.test(f.typeStr) ? `${f.typeStr} | undefined` : f.typeStr
          const fMeta = {
            nullable: f.nullable,
            isDurationInput: f.isDurationInput,
            isDuration: f.isDuration,
            isDateTimeInput: f.isDateTimeInput,
            isByteSizeInput: f.isByteSizeInput,
            typeAliasName: f.typeAliasName,
            typeAliasModule: f.typeAliasModule,
            stringLiteralMembers: f.stringLiteralMembers,
          }
          const forceInt32 = INT32_RETURN_FIELD_TABLE.has(`${pkgName}.${hName}.${f.name}`)
          const dryFieldCtx = {
            dryOpaque: true,
            sawDryOpaque: false,
            allowExistingOpaque: true,
            forceInt32,
            modSpec: rfInfo.declMod || rfInfo.modSpec,
            flags: { hasUnusableFallbackER: false },
          }
          const dryMapped = mapType(rawFieldType, "out", `${hName}${pascal(f.name)}`, dryFieldCtx, fMeta)
          if (
            !dryMapped ||
            dryFieldCtx.sawDryOpaque ||
            dryFieldCtx.flags.hasUnusableFallbackER ||
            !isCleanGetterType(dryMapped)
          ) {
            continue
          }
          // Opus F1: Reject getters whose field declaration disagrees with the recorded owner of the
          // package-local handle it maps to (e.g. `Jwk.PrivateKey.key: Signature.PrivateKey` -> `Jose.PrivateKey`).
          const targetHandle = unwrapDirectLocalHandle(dryMapped)
          if (targetHandle) {
            const targetOwner = opaqueReturnFields.get(targetHandle)
            const fDeclKey = declIdOf(f.typeDeclModule, f.typeDeclName)
            if (targetOwner) {
              const allSameModAsField =
                Boolean(f.typeDeclModule) &&
                f.typeDeclName === targetHandle &&
                [...targetOwner.decls].every((dk) => dk.startsWith(`${f.typeDeclModule}.`))
              if (!allSameModAsField) {
                if (targetOwner.multiOwner) {
                  if (!fDeclKey || !targetOwner.decls.has(fDeclKey)) continue
                } else if (targetOwner.declMod && targetOwner.declName) {
                  const ownerKey = `${targetOwner.declMod}.${targetOwner.declName}`
                  if (fDeclKey && fDeclKey !== ownerKey) continue
                  if (!fDeclKey && f.typeDeclModule && f.typeDeclModule !== targetOwner.declMod) continue
                }
              }
            }
          }
          const commitFieldCtx = {
            dryOpaque: false,
            allowExistingOpaque: true,
            forceInt32,
            modSpec: rfInfo.declMod || rfInfo.modSpec,
            flags: { hasUnusableFallbackER: false },
          }
          const fm = mapType(rawFieldType, "out", `${hName}${pascal(f.name)}`, commitFieldCtx, fMeta)
          if (!fm || !isCleanGetterType(fm)) continue

          usedFnNames.add(getterKey)
          const ffiName = allocFfiName(`ffi_get_${snake(hName)}_${mName}`)
          // Force Bool getters through @ffi.ffi_to_bool for strict JS property ABI hygiene
          const canDirectRet =
            !fm.isTypeVar &&
            !fm.needsConversion &&
            !fm.optional &&
            fm.mbt !== "Bool" &&
            isDirectFfiReturnType(fm.mbt)
          const ffiRet = canDirectRet ? fm.mbt : "@ffi.Js"
          const propAccess = /^[A-Za-z_$][\w$]*$/.test(f.name)
            ? `self_.${f.name}`
            : `self_[${JSON.stringify(f.name)}]`
          ffiBlocks.push(
            `extern "js" fn ${ffiName}(self_ : ${hName}) -> ${ffiRet} =\n  #| (self_) => ${propAccess}`,
          )
          const bodyCall = canDirectRet ? `${ffiName}(self)` : fromJsExpr(`${ffiName}(self)`, fm)
          const resolvedMem = memUpRef ? resolveUpstreamTarget(ir, memUpRef) : undefined
          const tsFieldSig = `${f.name}${f.optional ? "?" : ""}: ${f.typeStr}`
          let docBlock
          if (resolvedMem && (!resolvedMem.exp || resolvedMem.exp.kind === "property")) {
            docBlock = formatDocLines({
              docBody: [],
              doc: `Read the \`${f.name}\` field of \`${hName}\`.`,
              upstream: memUpRef,
              tsSig: tsFieldSig,
              apiUrl: resolvedMem.apiUrl,
              sourceUrl: resolvedMem.sourceUrl,
            })
          } else if (rfInfo.multiOwner) {
            const ownerList = [...rfInfo.decls].sort().join(", ")
            docBlock = `/// Read the \`${f.name}\` field of \`${hName}\`.\n///\n/// - **Extension**: Generated shared data-record field getter for multi-owner handle \`${hName}\` (${ownerList ? `\`${ownerList}\`` : `\`${rfInfo.sourceUpstreamRef}\``}; \`${tsFieldSig}\`).`
          } else {
            docBlock = `/// Read the \`${f.name}\` field of \`${hName}\`.\n///\n/// - **Extension**: Generated data-record field getter for \`${rfInfo.sourceUpstreamRef}\` (\`${tsFieldSig}\`).`
          }
          const warnAttr =
            fm.isEffectResult && (fm.errMapped?.isDomainError || handOverlay.suberrors?.has(fm.errMapped?.mbt))
              ? '#warnings("-result_error_return")\n'
              : ""
          typeLines.push(`///|\n${docBlock}\n${warnAttr}pub fn ${getterKey}(self : ${hName}) -> ${fm.mbt} {\n  ${bodyCall}\n}\n`)
          emittedRecordGetters.push({ pkg: pkgName, type: hName, field: mName, mbt: fm.mbt })
        }
      }

      const makeBlock = opaqueMakeBlocks.get(hName)
      if (makeBlock) {
        typeLines.push(makeBlock)
      }

      const jMeta = opaqueJsonMeta.get(hName)
      const fromJsonKey = `${hName}::from_json`
      if (
        !handOverlay.constructedTypes?.has(hName) &&
        jMeta &&
        jMeta.jsonSites > 0 &&
        jMeta.nonJsonSites === 0 &&
        !usedFnNames.has(fromJsonKey)
      ) {
        usedFnNames.add(fromJsonKey)
        emittedFromJson.push({ pkg: pkgName, type: hName, jsonSites: jMeta.jsonSites })
        typeLines.push(
          `///|\n/// Construct a \`${hName}\` handle from a MoonBit \`Json\` object/value.\n///\n/// - **Extension**: Generated JSON constructor for plain-object opaque handle.\npub fn ${fromJsonKey}(json : Json) -> ${hName} {\n  @ffi.ffi_json_to_js(json).cast()\n}\n`,
        )
      } else if (!handOverlay.constructedTypes?.has(hName) && jMeta && jMeta.nonJsonSites > 0) {
        disqualifiedFromJson.push({
          pkg: pkgName,
          type: hName,
          jsonSites: jMeta.jsonSites,
          nonJsonSites: jMeta.nonJsonSites,
          reasons: [...jMeta.rejectReasons].sort(),
          samples: jMeta.sampleSites,
        })
      }
    }
    for (const [eName, info] of [...generatedEnums.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
      const ctors = info.variants.map((v) => `  ${v.ctor}`).join("\n")
      const toStrArms = info.variants.map((v) => `    ${v.ctor} => ${v.lit}`).join("\n")
      const fromStrArms = info.variants.map((v) => `    ${v.lit} => Some(${v.ctor})`).join("\n")
      typeLines.push(
        `///|\n/// ${info.doc}\n///\n/// - **Extension**: Generated named string-union enum for \`${pkgName}\`.\n#derive(Eq)\npub(all) enum ${eName} {\n${ctors}\n}\n`,
      )
      typeLines.push(`///|\npub extend ${eName} with Eq::{equal, not_equal}\n`)
      typeLines.push(
        `///|\npub impl Show for ${eName} with fn output(self, logger) {\n  let s = match self {\n${toStrArms}\n  }\n  logger.write_string(s)\n}\n`,
      )
      typeLines.push(`///|\npub extend ${eName} with Show::{to_string, output}\n`)
      typeLines.push(
        `///|\n/// Parse an upstream string literal into \`${eName}\`.\n///\n/// - **Extension**: Generated enum string parser.\npub fn ${eName}::from_string(s : String) -> ${eName}? {\n  match s {\n${fromStrArms}\n    _ => None\n  }\n}\n`,
      )
    }
    files["types.generated.mbt"] = typeLines.join("\n")
  }
  if (ffiBlocks.length > 0) {
    const ffiLines = [
      `// Generated FFI declarations by scripts/gen-ui.mjs for ${pkgName}. Do not edit.`,
      "",
    ]
    for (const b of ffiBlocks) ffiLines.push(`///|\n${b}\n`)
    files["ffi.generated.mbt"] = ffiLines.join("\n")
  }
  for (const mf of moduleFiles) {
    files[mf.fileName] = mf.text
  }

  if (domainErrors.length > 0) files["errors.generated.mbt"] = emitDomainErrors(pkgName, domainErrors)

  const allText = Object.values(files).join("\n")
  const neededImports = new Set()
  if (/@ffi\./.test(allText)) neededImports.add("opraying/effect-ui/internal/ffi")
  for (const m of allText.matchAll(/@([A-Z][A-Za-z0-9]*)\./g)) {
    const name = m[1]
    if (name === pkgName) continue
    if (ALL_MBT_PACKAGES.includes(name)) neededImports.add(`opraying/effect/${name}`)
    else if (UI_PACKAGE_NAMES.includes(name)) neededImports.add(`opraying/effect-ui/${name}`)
  }

  return {
    files,
    typeNames: [...emittedTypes, ...opaqueTypes, ...localServices.keys(), ...localReferences, ...layerEnvStructs.keys()],
    services: [...localServicesByRaw.entries()].map(([raw, svcName]) => ({ raw, ...localServices.get(svcName) })),
    extraImports: [...neededImports].sort(),
    opaqueCount: opaqueTypes.size,
    enumCount: generatedEnums.size,
    fnCount: totalPubDecls,
    moduleFileCount: moduleFiles.length,
    emittedFromJson,
    disqualifiedFromJson,
    emittedRecordGetters,
    emittedCallbackOptions,
  }
}

function formatWithMoonfmt(filesMap) {
  const out = {}
  for (const [key, content] of Object.entries(filesMap)) {
    const r = spawnSync("moonfmt", ["-"], { input: content, encoding: "utf8", maxBuffer: 64 * 1024 * 1024 })
    if (r.status !== 0) {
      console.error(`gen-ui: moonfmt failed for ${key}:\n` + r.stdout + r.stderr)
      process.exit(1)
    }
    out[key] = r.stdout
  }
  return out
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const ir = await loadTsrsIR()
  const byPkg = new Map()
  const addMod = (pkg, spec, isAt) => {
    if (!byPkg.has(pkg)) byPkg.set(pkg, { isAtEffectPkg: isAt, specs: [] })
    const entry = byPkg.get(pkg)
    if (!entry.specs.includes(spec)) entry.specs.push(spec)
    if (isAt) entry.isAtEffectPkg = true
  }

  for (const mod of Object.values(ir.modules)) {
    const pkg = resolveUiPkg(mod.spec)
    if (pkg) addMod(pkg, mod.spec, true)
  }

  const targets = requestedPkgs.length > 0 ? requestedPkgs : [...byPkg.keys()].sort()
  // Pass 1: the services every package declares, so layers and requirements in higher packages
  // (`AgentStorageSqlite` providing `@Agent.ThreadStore`) are typed instead of `NoEnv` / free.
  const crossServices = new Map()
  const typeNamesByPkg = new Map()
  for (const [pkgName, info] of byPkg) {
    const res = generatePackageCode({
      pkgName,
      moduleSpecs: [...info.specs].sort(),
      ir,
      handOverlay: scanHandWrittenOverlay(pkgName),
      isAtEffectPkg: info.isAtEffectPkg,
    })
    typeNamesByPkg.set(pkgName, new Set(res.typeNames))
    for (const s of res.services) {
      if (!crossServices.has(s.raw)) crossServices.set(s.raw, [])
      crossServices.get(s.raw).push({ pkg: pkgName, type: s.type, trait: s.trait, cap: s.cap })
    }
  }
  // Upstream TaggedError schemas -> suberrors (skipping names the owner package already uses).
  const domainErrorsByPkg = new Map()
  for (const d of collectDomainErrors(ir, byPkg, PKG_LAYER)) {
    if (typeNamesByPkg.get(d.pkg)?.has(d.name) || Object.hasOwn(ERROR_DECODER_REGISTRY, d.name)) continue
    ERROR_DECODER_REGISTRY[d.name] = { pkg: d.pkg, mbtType: d.name, fromRawFn: `${d.name}::from_raw`, tsTags: [d.tag] }
    if (!domainErrorsByPkg.has(d.pkg)) domainErrorsByPkg.set(d.pkg, [])
    domainErrorsByPkg.get(d.pkg).push(d)
  }
  const pendingFiles = {}
  const targetMeta = {}
  const expectedByPkg = {}

  for (const pkgName of targets) {
    const info = byPkg.get(pkgName)
    if (!info) continue
    const hand = scanHandWrittenOverlay(pkgName)
    const res = generatePackageCode({
      pkgName,
      moduleSpecs: info.specs.sort(),
      ir,
      handOverlay: hand,
      isAtEffectPkg: info.isAtEffectPkg,
      crossServices,
      domainErrors: domainErrorsByPkg.get(pkgName) ?? [],
    })
    expectedByPkg[pkgName] = new Set()
    for (const [fileName, fileText] of Object.entries(res.files)) {
      const outPath = join(pkgName, fileName)
      pendingFiles[outPath] = fileText
      expectedByPkg[pkgName].add(fileName)
      targetMeta[outPath] = { pkgName, fileName, extraImports: res.extraImports, res }
    }
    targetMeta[pkgName] = { pkgName, extraImports: res.extraImports, res }
  }

  if (Object.keys(pendingFiles).length === 0) {
    console.log("gen-ui: no matching packages")
    process.exit(0)
  }

  const formatted = formatWithMoonfmt(pendingFiles)
  let stale = 0
  let written = 0
  const pkgMoonUpdated = new Set()

  for (const [outPath, content] of Object.entries(formatted)) {
    const { pkgName, extraImports } = targetMeta[outPath]
    if (checkMode) {
      const cur = existsSync(outPath) ? readFileSync(outPath, "utf8") : ""
      if (cur !== content) {
        console.error(`gen-ui: ${outPath} is out of date`)
        stale++
      }
    } else if (!dryRun) {
      mkdirSync(pkgName, { recursive: true })
      if (!pkgMoonUpdated.has(pkgName)) {
        pkgMoonUpdated.add(pkgName)
        const moonPkgPath = join(pkgName, "moon.pkg")
        if (!existsSync(moonPkgPath)) {
          const imps = new Set([...extraImports])
          const sorted = [...imps].sort()
          writeFileSync(
            moonPkgPath,
            `// Binding package ${pkgName} generated from tsrs semantic IR.\n\nimport {\n${sorted.map((i) => `  "${i}",`).join("\n")}\n}\n\nsupported_targets = "js"\n`,
          )
        } else if (extraImports.length > 0) {
          const curPkg = readFileSync(moonPkgPath, "utf8")
          const mImp = /^([\s\S]*?\bimport\s*\{)([\s\S]*?)(\n\})([\s\S]*)$/m.exec(curPkg)
          if (mImp && !mImp[1].includes('for "test"') && !/^\s*for\s+"test"/.test(mImp[4])) {
            const existing = new Set([...mImp[2].matchAll(/"([^"]+)"/g)].map((m) => m[1]))
            const missing = extraImports.filter((imp) => !existing.has(imp) && imp !== `opraying/effect-ui/${pkgName}` && imp !== `opraying/effect/${pkgName}`)
            if (missing.length > 0) {
              const added = missing.map((imp) => `  "${imp}",`).join("\n")
              const body = mImp[2].endsWith("\n") ? `${mImp[2]}${added}` : `${mImp[2]}\n${added}`
              writeFileSync(moonPkgPath, `${mImp[1]}${body}${mImp[3]}${mImp[4]}`)
            }
          }
        }
      }
      const prev = existsSync(outPath) ? readFileSync(outPath, "utf8") : undefined
      if (prev !== content) {
        const genPath = join("generated", outPath)
        mkdirSync(dirname(genPath), { recursive: true })
        writeFileSync(genPath, content)
        const relTarget = relative(dirname(outPath), genPath)
        let okLink = false
        try {
          const st = lstatSync(outPath)
          if (st.isSymbolicLink() && readlinkSync(outPath) === relTarget) okLink = true
          else unlinkSync(outPath)
        } catch {}
        if (!okLink) symlinkSync(relTarget, outPath)
        written++
      }
    }
  }

  for (const pkgName of Object.keys(expectedByPkg)) {
    if (!existsSync(pkgName)) continue
    const expectedSet = expectedByPkg[pkgName]
    for (const f of readdirSync(pkgName)) {
      if (!f.endsWith(".generated.mbt") || EXTERNAL_GENERATED_FILES.has(f)) continue
      if (!expectedSet.has(f)) {
        const stalePath = join(pkgName, f)
        if (checkMode) {
          console.error(`gen-ui: stale generated file ${stalePath}`)
          stale++
        } else if (!dryRun) {
          try { unlinkSync(stalePath) } catch {}
          try { unlinkSync(join("generated", stalePath)) } catch {}
          written++
        }
      }
    }
    const { res } = targetMeta[pkgName]
    if (!checkMode && !dryRun) {
      console.log(`gen-ui: ${pkgName} (${res.moduleFileCount} module file(s), ${res.opaqueCount} opaque types, ${res.enumCount} enums, ${res.fnCount} decls)`)
    }
  }

  const allEmittedFromJson = []
  const allDisqualifiedFromJson = []
  const allRecordGetters = []
  const allCallbackOptions = []
  for (const pkgName of Object.keys(expectedByPkg)) {
    const { res } = targetMeta[pkgName]
    allEmittedFromJson.push(...(res.emittedFromJson ?? []))
    allDisqualifiedFromJson.push(...(res.disqualifiedFromJson ?? []))
    allRecordGetters.push(...(res.emittedRecordGetters ?? []))
    allCallbackOptions.push(...(res.emittedCallbackOptions ?? []))
  }
  const recordGetterTypes = new Set(allRecordGetters.map((g) => `${g.pkg}.${g.type}`)).size

  if (listDisqualifiedFromJson) {
    const mixed = allDisqualifiedFromJson.filter((d) => d.jsonSites > 0)
    console.log(
      `gen-ui: from_json summary: ${allEmittedFromJson.length} admitted (100% IR v7 isJsonObject=true), ${allDisqualifiedFromJson.length} disqualified (${mixed.length} mixed json+nonJson)`,
    )
    if (mixed.length > 0) {
      console.log("\n=== Mixed jsonSites>0 & nonJsonSites>0 (potential split candidates) ===")
      for (const d of mixed.sort((a, b) => b.jsonSites - a.jsonSites || a.pkg.localeCompare(b.pkg))) {
        console.log(
          `  - ${d.pkg}.${d.type}: json=${d.jsonSites}, nonJson=${d.nonJsonSites}, reasons=[${d.reasons.join(", ")}]${d.samples.length ? ` samples=${d.samples.join("; ")}` : ""}`,
        )
      }
    }
    console.log("\n=== Disqualified opaque types (sorted by nonJsonSites desc) ===")
    for (const d of allDisqualifiedFromJson.sort((a, b) => b.nonJsonSites - a.nonJsonSites || a.pkg.localeCompare(b.pkg))) {
      console.log(
        `  - ${d.pkg}.${d.type}: json=${d.jsonSites}, nonJson=${d.nonJsonSites}, reasons=[${d.reasons.join(", ")}]`,
      )
    }
  }

  if (checkMode) {
    if (stale > 0) process.exit(1)
    console.log(`gen-ui: all ${Object.keys(formatted).length} generated file(s) up to date (${allEmittedFromJson.length} from_json, ${allDisqualifiedFromJson.length} disqualified, ${allRecordGetters.length} getters across ${recordGetterTypes} types, ${allCallbackOptions.length} callback opt fields)`)
  } else {
    console.log(`gen-ui: processed ${Object.keys(formatted).length} file(s) (${written} written/cleaned, ${allEmittedFromJson.length} from_json, ${allDisqualifiedFromJson.length} disqualified, ${allRecordGetters.length} getters across ${recordGetterTypes} types, ${allCallbackOptions.length} callback opt fields)`)
  }
}