#!/usr/bin/env node
// Write the environment requirements of effect functions from compiler
// diagnostics.
//
// MoonBit cannot infer `fn[R : HasDb + HasLog]`: the bounds of a top-level
// function are part of its declared signature. The compiler does say exactly
// what is wrong with them, in both directions:
//
//   error 4018    Type R does not implement trait HasLog: HasLog is missing from its declaration
//   error 4018    Type AppDeps does not implement trait HasLog: no `impl` is defined
//   warning 0053  unused_trait_bound: This trait bound is unused.
//
// This tool applies those diagnostics until `moon check` is quiet about
// them, so requirements propagate from callee to caller the way `R` unions
// do in TypeScript:
//
//   - a type parameter that lacks a bound gets it (functions and methods,
//     `pub` / `async`, one-line or multi-line parameter lists);
//   - `--structs`: an environment struct (all fields `@Effect.Provided[S]`)
//     that lacks a capability gets the field and the `impl`. Every proof
//     that builds the struct then stops compiling until the service is
//     really provided there, which is the point;
//   - `--prune`: bounds the compiler reports as unused are removed.
//
// Usage: infer-env.mjs [--prune] [--structs] [--dry-run] [path ...]
//   path   limit `moon check` to these packages (default: the whole module)
import { spawnSync } from "node:child_process"
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs"
import { dirname, join } from "node:path"

const argv = process.argv.slice(2)
const flags = new Set(argv.filter((a) => a.startsWith("--")))
const paths = argv.filter((a) => !a.startsWith("--"))
const prune = flags.has("--prune")
const extendStructs = flags.has("--structs")
const dryRun = flags.has("--dry-run")

function diagnostics() {
  const r = spawnSync("moon", ["check", ...paths, "--target", "js", "--output-json"], {
    encoding: "utf8",
    maxBuffer: 256 * 1024 * 1024,
  })
  const out = []
  for (const line of r.stdout.split("\n")) {
    if (!line.startsWith("{")) continue
    try {
      const d = JSON.parse(line)
      if (d.$message_type === "diagnostic") out.push(d)
    } catch {}
  }
  return out
}

const pos = (loc) => {
  const [a, b] = loc.split("-")
  const [l1, c1] = a.split(":").map(Number)
  const [l2, c2] = b.split(":").map(Number)
  return { l1, c1, l2, c2 }
}

// `@opraying/effect/Effect.HasScope` (as printed by the compiler) -> `@Effect.HasScope` (as written in source).
const written = (trait) => trait.replace(/^@(?:[\w.-]+\/)*([\w]+)\.(\w+)$/, "@$1.$2")

const FN = /^((?:pub(?:\([a-z]+\))? )?(?:async )?fn)(\[([^\]]*)\])?/

// The signature of the top-level function that contains `line` (1-based), or
// undefined when the line belongs to another kind of item (test, impl, let).
function signatureOf(lines, line) {
  for (let i = line - 1; i >= 0; i--) {
    // A top-level item starts in column 0 with a keyword or an attribute.
    if (!/^[A-Za-z#]/.test(lines[i])) continue
    if (lines[i].startsWith("#")) continue
    const text = lines.slice(i).join("\n")
    const m = FN.exec(text)
    if (!m) return undefined
    return { start: lines.slice(0, i).join("\n").length + (i > 0 ? 1 : 0), head: m[1], list: m[3], whole: m[0] }
  }
  return undefined
}

function addBound(src, line, typeVar, trait) {
  const sig = signatureOf(src.split("\n"), line)
  if (!sig || sig.list === undefined) return undefined
  const multiline = sig.list.includes("\n")
  const params = sig.list.split(",").map((p) => p.trim()).filter(Boolean)
  const at = params.findIndex((p) => p === typeVar || p.startsWith(typeVar + " :") || p.startsWith(typeVar + ":"))
  if (at < 0) return undefined
  const [name, bounds = ""] = params[at].split(":").map((s) => s.trim())
  const set = bounds ? bounds.split("+").map((s) => s.trim()) : []
  if (set.includes(trait)) return undefined
  set.push(trait)
  params[at] = `${name} : ${set.join(" + ")}`
  const list = multiline ? `\n  ${params.join(",\n  ")},\n` : params.join(", ")
  return src.slice(0, sig.start) + `${sig.head}[${list}]` + src.slice(sig.start + sig.whole.length)
}

function removeBound(src, loc) {
  const { l1, c1, c2 } = pos(loc)
  const lines = src.split("\n")
  const line = lines[l1 - 1]
  const before = line.slice(0, c1 - 1)
  const after = line.slice(c2 - 1)
  let next
  if (/\+\s*$/.test(before)) next = before.replace(/\s*\+\s*$/, "") + after
  else if (/^\s*\+/.test(after)) next = before + after.replace(/^\s*\+\s*/, "")
  else next = before.replace(/\s*:\s*$/, "") + after
  lines[l1 - 1] = next
  return lines.join("\n")
}

// What a capability trait proves: `trait HasLog { log_cap(Self) -> @Effect.Provided[Log] }`.
function capability(trait, nearFile) {
  const short = written(trait)
  if (short === "@Effect.HasScope") return { method: "scope_cap", proof: "@Effect.Provided[@Effect.Scope]" }
  if (short.startsWith("@")) {
    const [, pkg, traitName] = /^@(\w+)\.(\w+)$/.exec(short) ?? []
    if (!pkg || !existsSync(pkg)) return undefined
    for (const f of readdirSync(pkg).filter((n) => n.endsWith(".mbt"))) {
      const m = new RegExp(`trait ${traitName} \\{\\s*(?:fn )?(\\w+)\\(Self\\) -> @Effect\\.Provided\\[(\\w+)\\]\\s*\\}`).exec(readFileSync(join(pkg, f), "utf8"))
      if (m) return { method: m[1], proof: `@Effect.Provided[@${pkg}.${m[2]}]` }
    }
    return undefined
  }
  const dir = dirname(nearFile)
  for (const f of readdirSync(dir).filter((n) => n.endsWith(".mbt"))) {
    const m = new RegExp(`trait ${trait} \\{\\s*(?:fn )?(\\w+)\\(Self\\) -> (@?[\\w.]*Provided\\[.*\\])\\s*\\}`).exec(readFileSync(join(dir, f), "utf8"))
    if (m) return { method: m[1], proof: m[2] }
  }
  return undefined
}

// Add `field : Provided[S]` and `impl Trait for Struct` to an environment struct.
function extendStruct(src, struct, trait, cap) {
  const m = new RegExp(`((?:pub(?:\\(all\\))? |priv )?struct ${struct} \\{\\n)([\\s\\S]*?)(\\n\\})`).exec(src)
  if (!m) return undefined
  const fields = m[2].split("\n").map((l) => l.trim()).filter((l) => l && !l.startsWith("//"))
  if (fields.length === 0 || !fields.every((l) => /Provided\[/.test(l))) return undefined
  const field = cap.method.replace(/_cap$/, "")
  if (fields.some((l) => l.startsWith(field + " :"))) return undefined
  const end = m.index + m[0].length
  const impl = `\n\n///|\nimpl ${written(trait)} for ${struct} with ${cap.method}(self) {\n  self.${field}\n}`
  return src.slice(0, m.index) + m[1] + m[2] + `\n  ${field} : ${cap.proof}` + m[3] + impl + src.slice(end)
}

let changed = 0
const allTouched = new Set()
const unfixable = new Set()
for (let round = 1; round <= 100; round++) {
  const ds = diagnostics()
  const missing = ds
    .filter((d) => d.error_code === 4018)
    .map((d) => ({
      d,
      bound: /^Type (\w+) does not implement trait (\S+): \S+ is missing from its declaration/.exec(d.message),
      impl: /^Type (\w+) does not implement trait (\S+): no `impl` is defined/.exec(d.message),
    }))
    .filter((x) => x.bound || (extendStructs && x.impl))
    .filter((x) => !unfixable.has(`${x.d.path}:${x.d.loc}`))
  const unused = prune ? ds.filter((d) => d.error_code === 53) : []
  if (missing.length === 0 && unused.length === 0) break

  const files = new Map()
  const read = (p) => files.get(p) ?? (files.set(p, readFileSync(p, "utf8")), files.get(p))
  let edits = 0
  // One edit per file and round keeps every diagnostic location valid.
  const touched = new Set()
  for (const { d, bound, impl } of missing) {
    if (touched.has(d.path)) continue
    let next
    let what
    if (bound) {
      next = addBound(read(d.path), pos(d.loc).l1, bound[1], written(bound[2]))
      what = `+ ${written(bound[2])}`
    } else {
      const cap = capability(impl[2], d.path)
      next = cap && extendStruct(read(d.path), impl[1], impl[2], cap)
      what = `+ ${impl[1]}.${cap?.method.replace(/_cap$/, "")} (${written(impl[2])})`
    }
    if (next === undefined) {
      unfixable.add(`${d.path}:${d.loc}`)
      continue
    }
    files.set(d.path, next)
    touched.add(d.path)
    edits++
    console.log(`${what}  ${d.path}:${d.loc.split("-")[0]}`)
  }
  for (const d of unused) {
    if (touched.has(d.path)) continue
    files.set(d.path, removeBound(read(d.path), d.loc))
    touched.add(d.path)
    edits++
    console.log(`- unused bound  ${d.path}:${d.loc.split("-")[0]}`)
  }
  if (edits === 0) break
  changed += edits
  if (dryRun) {
    console.log("infer-env: --dry-run, stopping after the first round")
    process.exit(0)
  }
  for (const p of touched) {
    writeFileSync(p, files.get(p))
    allTouched.add(p)
  }
}
if (!dryRun && allTouched.size > 0) {
  const env = { ...process.env, PATH: `${process.env.HOME ?? ""}/.moon/bin:${process.env.PATH ?? ""}` }
  // `moonfmt -w a b c` only rewrites the last file: one file per moonfmt call.
  spawnSync("xargs", ["-0", "-n", "1", "moonfmt", "-w"], { input: [...allTouched].join("\0"), encoding: "utf8", env })
}
console.log(changed === 0 ? "infer-env: nothing to change" : `infer-env: ${changed} edit(s)`)
if (unfixable.size > 0) {
  console.error("infer-env: left alone (not a type parameter of a top-level function, or not an environment struct):")
  for (const u of unfixable) console.error(`  ${u}`)
  process.exit(1)
}
