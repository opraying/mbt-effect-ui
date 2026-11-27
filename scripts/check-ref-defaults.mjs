#!/usr/bin/env node
// Drift checker for generated `UpstreamReference` default literals vs live `effect` runtime values.
// Scans all `*.generated.mbt` files for `pub impl UpstreamReference` + `default_value()`,
// imports the upstream Effect module, invokes `key.defaultValue()`, and fails on any mismatch
// or unresolved core `effect/*` reference.
//
// Optional `@effect/*` peer packages whose native/runtime peers are not installed in the
// current environment are reported clearly as skipped (optional peer unavailable).
//
// Usage:
//   node scripts/check-ref-defaults.mjs [--report] [--json]
//
// Exit codes:
//   0 — zero mismatches and zero unresolved core `effect/*` references (or `--report` mode)
//   1 — one or more default drifts or unresolved core references found

import "./opentui-stub.mjs"
import { readdirSync, readFileSync } from "node:fs"
import { join, relative, sep } from "node:path"

const SKIP_DIRS = new Set(["node_modules", "_build", ".git", "_release", ".mooncakes", "tests", "examples", "internal", "scripts"])

const argv = process.argv.slice(2)
const reportOnly = argv.includes("--report")
const jsonOutput = argv.includes("--json")

const repoRoot = process.cwd()

function toPosix(p) {
  return p.split(sep).join("/")
}

function collectRefSourceFiles(dir, acc = []) {
  for (const ent of readdirSync(dir, { withFileTypes: true })) {
    if (SKIP_DIRS.has(ent.name)) continue
    const full = join(dir, ent.name)
    if (ent.isDirectory()) {
      collectRefSourceFiles(full, acc)
    } else if (ent.name.endsWith(".mbt") && !ent.name.endsWith("_test.mbt")) {
      acc.push(full)
    }
  }
  return acc
}

function normalizeLiteral(str) {
  const s = String(str ?? "").trim()
  if (s === "Map::new()" || s === "Map([])") return "{}"
  // Phase 10 WS-1.4: Normalize enum-typed LogLevel reference defaults to their upstream JS strings
  const lm = /^(?:@Effect\.)?LogLevel::(\w+)$/.exec(s)
  if (lm) {
    const v = lm[1] === "None_" ? "None" : lm[1]
    return JSON.stringify(v)
  }
  // Phase 11B.1: Normalize enum-typed Ai.PreliminaryBuffer defaults (`Unbounded` | `Bounded(n)`)
  if (s === "Unbounded" || s === "PreliminaryBuffer::Unbounded") {
    return JSON.stringify("unbounded")
  }
  const pbm = /^(?:PreliminaryBuffer::)?Bounded\((-?\d+)\)$/.exec(s)
  if (pbm) {
    return pbm[1]
  }
  // Normalize numeric literals like `1.0` <-> `1`, `0.0` <-> `0`, `-1.0` <-> `-1`
  if (/^-?\d+\.0+$/.test(s)) return s.replace(/\.0+$/, "")
  return s.replace(/\s+/g, "")
}

function formatRuntimeValue(val) {
  if (typeof val === "string") return JSON.stringify(val)
  if (typeof val === "number") return String(val)
  if (typeof val === "boolean") return String(val)
  if (Array.isArray(val) && val.length === 0) return "[]"
  if (val !== null && typeof val === "object" && Object.getPrototypeOf(val) === Object.prototype && Object.keys(val).length === 0) {
    return "{}"
  }
  return JSON.stringify(val)
}

function isPeerUnavailableError(err) {
  const code = err?.code ?? ""
  const msg = String(err?.message ?? "")
  return (
    code === "ERR_MODULE_NOT_FOUND" ||
    code === "MODULE_NOT_FOUND" ||
    /Cannot find (package|module)/i.test(msg)
  )
}

const files = collectRefSourceFiles(repoRoot).sort()
const modCache = new Map()

let totalRefs = 0
let checkedDefaults = 0
let opaqueOrOverrideOnly = 0
const mismatches = []
const unresolvedCore = []
const skippedOptionalPeer = []
const warnings = []

for (const file of files) {
  const src = readFileSync(file, "utf8")
  if (!src.includes("UpstreamReference for")) continue
  const rel = toPosix(relative(repoRoot, file))
  const hdr = /from tsrs semantic IR \(`([^`]+)`\)/.exec(src)
  const re = /pub impl (?:@Effect\.)?UpstreamReference for (\w+) with fn reference_id\(\) \{\s*"([^"]+)"/g
  let m
  while ((m = re.exec(src))) {
    totalRefs++
    const [, ty, id] = m
    const dmNewtype = new RegExp(
      `pub fn ${ty}::default_value\\(\\) -> ${ty} \\{\\s*${ty}\\(([\\s\\S]*?)\\)\\s*\\}`,
    ).exec(src)
    const dmBare = dmNewtype
      ? null
      : new RegExp(`pub fn ${ty}::default_value\\(\\) -> ${ty} \\{\\s*([\\s\\S]*?)\\s*\\}`).exec(src)
    const dm = dmNewtype ?? dmBare

    const before = src.slice(0, m.index)
    const um = [...before.matchAll(/\*\*Upstream\*\*: `([^`]+)`/g)].pop()
    const cands = new Set()
    if (um) cands.add(um[1].replace(/\.[^./]+$/, ""))
    if (hdr) cands.add(hdr[1])

    let key = null
    let lastErr = null
    let allAtEffect = cands.size > 0 && [...cands].every((c) => c.startsWith("@effect/"))

    for (const c of cands) {
      try {
        let mod = modCache.get(c)
        if (!mod) {
          mod = await import(c)
          modCache.set(c, mod)
        }
        for (const v of Object.values(mod)) {
          if (v && (typeof v === "function" || typeof v === "object") && v.key === id) {
            key = v
            break
          }
        }
      } catch (e) {
        lastErr = e
      }
      if (key) break
    }

    if (!key) {
      const entry = {
        file: rel,
        type: ty,
        id,
        candidates: [...cands],
        error: lastErr ? String(lastErr.message ?? lastErr) : "key not found in module exports",
      }
      if (allAtEffect && lastErr && isPeerUnavailableError(lastErr)) {
        skippedOptionalPeer.push(entry)
      } else {
        unresolvedCore.push(entry)
      }
      continue
    }

    const isRef = typeof key.defaultValue === "function"
    if (!isRef) {
      mismatches.push({
        file: rel,
        type: ty,
        id,
        kind: "not_a_reference",
        expected: "Context.Reference with defaultValue()",
        actual: "Context.Service (no defaultValue function)",
      })
      continue
    }

    let real
    try {
      real = key.defaultValue()
    } catch (e) {
      mismatches.push({
        file: rel,
        type: ty,
        id,
        kind: "default_value_threw",
        expected: dm ? dm[1].trim() : "<opaque>",
        actual: `<throws: ${e.message}>`,
      })
      continue
    }

    if (!dm) {
      opaqueOrOverrideOnly++
      if (real !== undefined && real !== null && ["string", "number", "boolean"].includes(typeof real)) {
        warnings.push({
          file: rel,
          type: ty,
          id,
          kind: "missing_primitive_default",
          actual: JSON.stringify(real),
        })
      }
      continue
    }

    checkedDefaults++
    const mbtLit = dm[1].trim()
    const realStr = formatRuntimeValue(real)
    if (normalizeLiteral(mbtLit) !== normalizeLiteral(realStr)) {
      mismatches.push({
        file: rel,
        type: ty,
        id,
        kind: "default_mismatch",
        expected: realStr,
        actual: mbtLit,
      })
    }
  }
}

const failedCount = mismatches.length + unresolvedCore.length

if (jsonOutput) {
  console.log(
    JSON.stringify(
      {
        totalRefs,
        checkedDefaults,
        opaqueOrOverrideOnly,
        skippedOptionalPeerCount: skippedOptionalPeer.length,
        mismatchCount: mismatches.length,
        unresolvedCoreCount: unresolvedCore.length,
        warningCount: warnings.length,
        mismatches,
        unresolvedCore,
        skippedOptionalPeer,
        warnings,
      },
      null,
      2,
    ),
  )
} else {
  console.log(
    `check-ref-defaults: ${checkedDefaults}/${checkedDefaults} default(s) checked across ${totalRefs} UpstreamReference(s) (${opaqueOrOverrideOnly} override-only/opaque, ${skippedOptionalPeer.length} optional-peer skipped, ${mismatches.length} mismatch(es), ${unresolvedCore.length} unresolved core)`,
  )
  for (const s of skippedOptionalPeer) {
    console.log(`  [skip optional peer] ${s.file} ${s.type} (${s.id}) — ${s.candidates.join(", ")}`)
  }
  for (const w of warnings) {
    console.log(`  [warn] ${w.file} ${w.type} (${w.id}): runtime default is primitive ${w.actual} but no default_value() generated`)
  }
  for (const u of unresolvedCore) {
    console.log(`  [FAIL unresolved] ${u.file} ${u.type} (${u.id}) — ${u.candidates.join(", ")}: ${u.error}`)
  }
  for (const mm of mismatches) {
    console.log(`  [FAIL ${mm.kind}] ${mm.file} ${mm.type} (${mm.id}): generated=${mm.actual}, runtime=${mm.expected}`)
  }
}

if (!reportOnly && failedCount > 0) {
  process.exit(1)
}
