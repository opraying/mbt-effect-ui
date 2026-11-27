#!/usr/bin/env node
// Idempotent provenance stamper for hand-written public functions across all 61 packages.
//
// For every non-test, non-*.generated.mbt file in ALL_MBT_PACKAGES, checks each
// `pub fn` / `pub async fn` / `pub fn Type::method` declaration. If its preceding
// doc comment does not already contain `- **Upstream**:` or `- **Extension**:`,
// traces FFI imports, SEMANTIC_EQUIV mappings, and tsrs IR exports to stamp either:
//   - `- **Upstream**: `<spec>.<export>`` (+ API Docs + Source) if verified in IR, or
//   - `- **Extension**: <concise description>` for MoonBit-native combinators/bridges.
//
// Usage:
//   node scripts/stamp-handwritten-docs.mjs [--check] [--pkg Name]
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs"
import { join } from "node:path"
import {
  ALL_MBT_PACKAGES,
  AT_EFFECT_PACKAGES,
  EFFECT_MODULE_MAP,
  SEMANTIC_EQUIV,
  resolveUpstreamTarget,
} from "./effect-manifest.mjs"
import { loadTsrsIR } from "./tsrs-ir.mjs"

const argv = process.argv.slice(2)
const checkMode = argv.includes("--check")
const pkgFlagIdx = argv.indexOf("--pkg")
const onlyPkg = pkgFlagIdx >= 0 ? argv[pkgFlagIdx + 1] : undefined

const snake = (s) =>
  s
    .replace(/([A-Z]+)([A-Z][a-z])/g, "$1_$2")
    .replace(/([a-z0-9])([A-Z])/g, "$1_$2")
    .replace(/[^A-Za-z0-9_]/g, "_")
    .replace(/_+/g, "_")
    .replace(/^_|_$/g, "")
    .toLowerCase()

const ir = await loadTsrsIR()

// Build pkgName -> list of { spec, info }
const modulesByPkg = new Map()
for (const p of ALL_MBT_PACKAGES) modulesByPkg.set(p, [])
for (const [spec, info] of Object.entries(EFFECT_MODULE_MAP)) {
  if (spec.endsWith("/*")) continue
  if (modulesByPkg.has(info.pkg)) modulesByPkg.get(info.pkg).push({ spec, info, primary: true })
  for (const ep of info.extraPkgs ?? []) {
    if (modulesByPkg.has(ep)) modulesByPkg.get(ep).push({ spec, info, primary: false })
  }
}
for (const [atName, info] of Object.entries(AT_EFFECT_PACKAGES)) {
  const list = modulesByPkg.get(info.pkg)
  if (!list) continue
  for (const m of Object.values(ir.modules)) {
    if (m.pkgName === atName) {
      list.push({ spec: m.spec, info: { pkg: info.pkg, mbtTypes: [m.spec.split("/").pop()] }, primary: true })
    }
  }
}

function classifyExtension(pkgName, fullSym, fileName) {
  const fnPart = fullSym.includes("::") ? fullSym.split("::")[1] : fullSym
  if (fnPart === "bind" || fnPart.startsWith("bind_") || fnPart === "do_" || fnPart === "gen" || fnPart.includes("_gen")) {
    return "MoonBit direct-style capability / binding helper (`do` / `gen` / `bind`)."
  }
  if (fnPart.startsWith("provide_") || fnPart === "relax") {
    return "MoonBit row-polymorphic capability environment combinator."
  }
  if (fnPart.startsWith("unsafe_") || fnPart === "from_js" || fnPart === "to_js" || fnPart.endsWith("_cap") || fnPart === "service_id") {
    return "MoonBit JS FFI / `ServiceTag` capability bridge."
  }
  if (fullSym.includes("Error::") || fnPart === "message" || fnPart === "to_string" || fnPart === "output" || fnPart === "equal" || fnPart === "to_repr") {
    return "MoonBit `suberror` / standard trait accessor helper."
  }
  if (fileName.includes("test") || fnPart.startsWith("mock") || fnPart.includes("test_")) {
    return `MoonBit testing / mock convenience helper in \`opraying/effect/${pkgName}\`.`
  }
  if (pkgName === "Schema") {
    return "MoonBit typed Schema codec / constructor helper in `opraying/effect/Schema`."
  }
  return `MoonBit idiomatic API helper in \`opraying/effect/${pkgName}\`.`
}

function scanPkgFfiLinks(pkgDir) {
  const ffiToUpstream = new Map()
  for (const f of readdirSync(pkgDir)) {
    if (!f.endsWith(".mbt") || f.endsWith("_test.mbt") || f.endsWith(".generated.mbt")) continue
    const text = readFileSync(join(pkgDir, f), "utf8")
    for (const m of text.matchAll(/^#module\("([^"]+)"\)\s*\nextern\s+"js"\s+fn\s+(\w+)\([^)]*\)[^=\n]*=\s*"([^"]+)"/gm)) {
      ffiToUpstream.set(m[2], `${m[1]}.${m[3]}`)
    }
    for (const m of text.matchAll(/^extern\s+"js"\s+fn\s+(\w+)\([^)]*\)[^=\n]*=\s*\n(?:\s*#\|.*\n)*?\s*#\|[^\n]*\bimport\("([^"]+)"\)[^\n]*\.([A-Za-z_$][\w$]*)/gm)) {
      if (!ffiToUpstream.has(m[1])) ffiToUpstream.set(m[1], `${m[2]}.${m[3]}`)
    }
  }
  return ffiToUpstream
}

function buildPkgLookup(pkgName) {
  const mods = modulesByPkg.get(pkgName) ?? []
  const symToUpstream = new Map()

  // Priority 1: SEMANTIC_EQUIV reverse lookup (filtered for targets in this pkg)
  for (const { spec } of mods) {
    const sem = SEMANTIC_EQUIV[spec]
    if (!sem) continue
    for (const [tsName, rawTarget] of Object.entries(sem)) {
      const targets = Array.isArray(rawTarget) ? rawTarget : [rawTarget]
      for (const t of targets) {
        let localTarget = t
        if (t.startsWith(`@${pkgName}.`)) localTarget = t.slice(pkgName.length + 2)
        else if (t.startsWith("@")) continue
        if (!symToUpstream.has(localTarget)) {
          symToUpstream.set(localTarget, `${spec}.${tsName}`)
        }
      }
    }
  }

  // Priority 2: Direct IR match (free fn or Type::method)
  for (const { spec, info, primary } of mods) {
    if (!primary) continue
    const mod = ir.modules[spec]
    if (!mod) continue
    const modPrefix = snake(spec.split("/").pop())
    const recvTypes = info.mbtTypes ?? []

    for (const exp of mod.exports ?? []) {
      const sn = snake(exp.name)
      const ref = `${spec}.${exp.name}`
      if (exp.kind === "service" && exp.methods?.length) {
        const svcType = recvTypes[0] ?? exp.name
        for (const md of exp.methods) {
          const mKey = `${svcType}::${snake(md.name)}`
          const mRef = `${spec}.${exp.name}.${md.name}`
          if (!symToUpstream.has(mKey) && resolveUpstreamTarget(ir, mRef)) {
            symToUpstream.set(mKey, mRef)
          }
        }
      }
      if (recvTypes.length > 0 && exp.name !== recvTypes[0]) {
        for (const rt of recvTypes) {
          const mKey = `${rt}::${sn}`
          if (!symToUpstream.has(mKey)) symToUpstream.set(mKey, ref)
        }
      }
      if (!symToUpstream.has(sn)) symToUpstream.set(sn, ref)
      const prefixed = `${modPrefix}_${sn}`
      if (!symToUpstream.has(prefixed)) symToUpstream.set(prefixed, ref)
    }
  }

  return symToUpstream
}

let filesUpdated = 0
let funcsStamped = 0
let upstreamCount = 0
let extensionCount = 0

for (const pkgName of ALL_MBT_PACKAGES) {
  if (onlyPkg && pkgName !== onlyPkg) continue
  if (!existsSync(pkgName)) continue

  const ffiMap = scanPkgFfiLinks(pkgName)
  const pkgLookup = buildPkgLookup(pkgName)

  for (const f of readdirSync(pkgName).sort()) {
    if (!f.endsWith(".mbt") || f.endsWith("_test.mbt") || f.endsWith(".generated.mbt")) continue
    const filePath = join(pkgName, f)
    const original = readFileSync(filePath, "utf8")
    const lines = original.split("\n")

    const declIndices = []
    for (let i = 0; i < lines.length; i++) {
      const m = /^pub\s+(?:async\s+)?fn(?:\[[^\]]*\])?\s+(?:(\w+)::)?(\w+)\s*\(/.exec(lines[i])
      if (m) {
        const fullSym = m[1] ? `${m[1]}::${m[2]}` : m[2]
        declIndices.push({ lineIdx: i, typeName: m[1], fnName: m[2], fullSym })
      }
    }
    if (declIndices.length === 0) continue

    const edits = [] // { insertBeforeLine, docLines }
    for (let d = 0; d < declIndices.length; d++) {
      const decl = declIndices[d]
      // Walk up from decl.lineIdx across attributes (`#...`) to inspect existing `///` comments
      let attrTop = decl.lineIdx
      while (attrTop > 0 && /^#\S/.test(lines[attrTop - 1])) {
        attrTop--
      }
      let docTop = attrTop
      while (docTop > 0 && /^\/\/\/(?:$|\s|[^|])/.test(lines[docTop - 1])) {
        if (lines[docTop - 1].startsWith("///|")) break
        docTop--
      }
      const existingDoc = lines.slice(docTop, attrTop).join("\n")
      if (/\*\*Upstream\*\*:|\*\*Extension\*\*:/.test(existingDoc)) continue

      // Extract function body slice to inspect ffi_* calls
      const nextStop = d + 1 < declIndices.length ? declIndices[d + 1].lineIdx : Math.min(lines.length, decl.lineIdx + 60)
      const bodyText = lines.slice(decl.lineIdx, nextStop).join("\n")

      let resolved = undefined
      // 1. Trace direct FFI calls in body
      for (const cm of bodyText.matchAll(/\b(ffi_\w+)\s*\(/g)) {
        const candRef = ffiMap.get(cm[1])
        if (candRef) {
          const hit = resolveUpstreamTarget(ir, candRef)
          if (hit) {
            resolved = { ref: candRef, ...hit }
            break
          }
        }
      }
      // 2. Fallback to SEMANTIC_EQUIV / IR match (strip trailing `_` for keywords like `catch_`/`as_`)
      if (!resolved) {
        const candidates = [decl.fullSym]
        if (decl.fnName.endsWith("_")) {
          const stripped = decl.fnName.slice(0, -1)
          candidates.push(decl.typeName ? `${decl.typeName}::${stripped}` : stripped)
        }
        for (const c of candidates) {
          const candRef = pkgLookup.get(c)
          if (candRef) {
            const hit = resolveUpstreamTarget(ir, candRef)
            if (hit) {
              resolved = { ref: candRef, ...hit }
              break
            }
          }
        }
      }

      const stampLines = []
      const hasDocAbove = docTop < attrTop
      if (resolved) {
        if (hasDocAbove) stampLines.push("///")
        stampLines.push(`/// - **Upstream**: \`${resolved.ref}\``)
        if (resolved.apiUrl) stampLines.push(`/// - **API Docs**: ${resolved.apiUrl}`)
        if (resolved.sourceUrl) stampLines.push(`/// - **Source**: ${resolved.sourceUrl}`)
        upstreamCount++
      } else {
        if (hasDocAbove) stampLines.push("///")
        stampLines.push(`/// - **Extension**: ${classifyExtension(pkgName, decl.fullSym, f)}`)
        extensionCount++
      }
      edits.push({ insertAt: attrTop, stampLines })
      funcsStamped++
    }

    if (edits.length > 0) {
      if (checkMode) {
        console.error(`stamp-handwritten-docs: ${filePath} has ${edits.length} unstamped public fn(s)`)
      } else {
        const newLines = [...lines]
        for (let i = edits.length - 1; i >= 0; i--) {
          newLines.splice(edits[i].insertAt, 0, ...edits[i].stampLines)
        }
        writeFileSync(filePath, newLines.join("\n"))
        filesUpdated++
      }
    }
  }
}

if (checkMode) {
  if (funcsStamped > 0) process.exit(1)
  console.log("stamp-handwritten-docs: all hand-written public fns carry Upstream/Extension records")
} else {
  console.log(
    `stamp-handwritten-docs: stamped ${funcsStamped} fn(s) across ${filesUpdated} file(s) (upstream=${upstreamCount}, extension=${extensionCount})`,
  )
}
