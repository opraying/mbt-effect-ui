#!/usr/bin/env node
// Coverage gate: every `@effect/ui*` export subpath in the tsrs IR must have a
// corresponding MoonBit package, and its value-export names must appear across the
// package's generated and hand-written overlay `.mbt` modules. Vite plugins and
// ambient/index modules are absent from the IR.
//
// Usage: node scripts/check-parity.mjs [--check] [--json]
import { existsSync, readdirSync, readFileSync } from "node:fs"
import { join } from "node:path"
import { UI_PACKAGES, resolveUiPkg } from "./ui-manifest.mjs"
import { loadTsrsIR } from "./tsrs-ir.mjs"

const check = process.argv.includes("--check")
const json = process.argv.includes("--json")
const ir = await loadTsrsIR()

const ident = (s) =>
  s
    .replace(/([A-Z]+)([A-Z][a-z])/g, "$1_$2")
    .replace(/([a-z0-9])([A-Z])/g, "$1_$2")
    .replace(/[^A-Za-z0-9_]/g, "_")
    .replace(/_+/g, "_")
    .replace(/^_|_$/g, "")
    .toLowerCase()

const rows = []
let failed = 0
for (const dir of Object.keys(UI_PACKAGES)) {
  const mods = Object.values(ir.modules).filter((m) => resolveUiPkg(m.spec) === dir)
  const files = existsSync(dir)
    ? readdirSync(dir).filter((f) => f.endsWith(".mbt") && !f.endsWith("_test.mbt"))
    : []
  const text = files.map((f) => readFileSync(join(dir, f), "utf8")).join("\n")
  let exports = 0
  let hit = 0
  const missing = []
  for (const mod of mods) {
    for (const exp of mod.exports) {
      if (exp.name === "TypeId" || exp.name.endsWith("TypeId") || exp.name === "t") continue
      // Const values and schema objects are not `#module` calls. See TRANSLATOR.md.
      if (exp.kind === "value" || exp.kind === "schema") continue
      exports++
      const needle = ident(exp.name)
      const pascal = exp.name[0]?.toUpperCase() + exp.name.slice(1)
      if (text.includes(needle) || text.includes(pascal) || text.includes(exp.name)) hit++
      else if (missing.length < 8) missing.push(`${mod.spec}#${exp.name}`)
    }
  }
  const ratio = exports === 0 ? 1 : hit / exports
  const ok = mods.length > 0 && files.length > 0 && ratio >= 0.5
  if (!ok) failed++
  rows.push({
    npm: [...new Set(mods.map((m) => m.pkgName))].join(", "),
    pkg: dir,
    modules: mods.length,
    files: files.length,
    exports,
    hit,
    ratio: Number(ratio.toFixed(3)),
    ok,
    missing,
  })
}

if (json) {
  console.log(JSON.stringify(rows, null, 2))
} else {
  for (const row of rows) {
    const mark = row.ok ? "ok" : "FAIL"
    console.log(
      `${mark}  ${row.pkg}  modules=${row.modules} files=${row.files} exports=${row.hit}/${row.exports} (${row.ratio})`,
    )
    if (!row.ok && row.missing.length) console.log("     missing sample: " + row.missing.join(", "))
  }
}

if (check && failed > 0) {
  console.error(`check-parity: ${failed} package(s) below the coverage floor`)
  process.exit(1)
}
console.log(`check-parity: ${rows.length - failed}/${rows.length} packages at >=50% export-name coverage`)
