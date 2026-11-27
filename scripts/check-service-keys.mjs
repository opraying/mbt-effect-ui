#!/usr/bin/env node
// Every generated `ServiceTag::service_id` / `UpstreamReference::reference_id` must equal the
// runtime `.key` of the upstream tag: `@Effect.service` and `Layer` lookups go through that
// string, so a wrong key is a "Service not found" at run time that type checking cannot see.
// Upstream modules are imported (missing opentui FFI stubbed by ./opentui-stub.mjs) and compared.
//
// Usage: node scripts/check-service-keys.mjs [--json]
import "./opentui-stub.mjs"
import { readdirSync, readFileSync } from "node:fs"

const pkgs = readdirSync(".").filter((d) => /^Ui/.test(d))
const bad = []
const unresolved = []
let ok = 0
let local = 0
for (const p of pkgs) {
  for (const f of readdirSync(p).filter((f) => f.endsWith(".generated.mbt"))) {
    const blocks = readFileSync(`${p}/${f}`, "utf8").split("///|")
    const upOf = {}
    for (const b of blocks) {
      const t = /\npub type (\w+)\b/.exec(b)
      const u = /- \*\*Upstream\*\*: `([^`]+)\.(\w+)`/.exec(b)
      if (t && u) upOf[t[1]] = [u[1], u[2]]
    }
    for (const b of blocks) {
      const m = /impl @Effect\.(?:ServiceTag|UpstreamReference) for (\w+) with fn (?:service_id|reference_id)\(\) \{\s*"([^"]+)"/.exec(b)
      if (!m) continue
      const up = upOf[m[1]]
      if (!up) {
        local++ // tag declared without its own upstream doc block (e.g. a re-exported alias)
        continue
      }
      let ns
      try {
        ns = await import(up[0])
      } catch (e) {
        unresolved.push({ file: `${p}/${f}`, type: m[1], upstream: up.join("."), error: String(e.message ?? e).split("\n")[0] })
        continue
      }
      const runtime = ns[up[1]]?.key
      if (runtime === m[2]) ok++
      else bad.push({ file: `${p}/${f}`, type: m[1], upstream: up.join("."), generated: m[2], runtime })
    }
  }
}
if (process.argv.includes("--json")) console.log(JSON.stringify({ ok, local, bad, unresolved }, null, 2))
else {
  console.log(`check-service-keys: ${ok} key(s) match runtime, ${bad.length} mismatch(es), ${unresolved.length} unresolved, ${local} without upstream block`)
  for (const b of bad) console.log(`  [FAIL] ${b.file} ${b.type}: generated "${b.generated}" runtime "${b.runtime}"`)
  for (const u of unresolved) console.log(`  [FAIL unresolved] ${u.file} ${u.type} (${u.upstream}): ${u.error}`)
}
process.exit(bad.length + unresolved.length > 0 ? 1 : 0)
