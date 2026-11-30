#!/usr/bin/env node
// Type-inference matrix: what MoonBit infers for Effect[A, E, R], and where it
// stops. Each tests/inference/cases/*.mbt starts with the expected outcome:
//
//   // expect: ok
//   // expect: error <code> <text that the message contains>
//   // expect: warning <code> <text that the message contains>
//
// Every case becomes its own package (prelude.mbt + the case) under
// tests/inference/_gen/. `moon check` stops scheduling packages after the
// first failures, so it cannot judge a set of cases that are meant to fail:
// this asks moon for its plan (`--dry-run`) and runs the `moonc check`
// command of each case itself, in parallel.
import { execFile, spawnSync } from "node:child_process"
import { existsSync, mkdirSync, readdirSync, readFileSync, realpathSync, rmSync, writeFileSync } from "node:fs"
import { dirname, join } from "node:path"
import { ALL_MBT_PACKAGES } from "./effect-manifest.mjs"

// The library packages a case may use (all are imported; unused ones are not reported).
const libraries = ALL_MBT_PACKAGES.filter((p) => p !== "Async" && p !== "Interop")
const root = "tests/inference"
const gen = join(root, "_gen")
const prelude = readFileSync(join(root, "prelude.mbt"), "utf8")
const preludeLines = prelude.split("\n").length
const only = process.argv.slice(2)
const cases = readdirSync(join(root, "cases"))
  .filter((f) => f.endsWith(".mbt"))
  .filter((f) => only.length === 0 || only.some((o) => f.includes(o)))
  .sort()

function toolchainRoot() {
  const candidates = [process.env.MOON_TOOLCHAIN_ROOT]
  for (const tool of ["moon", "moonc"]) {
    const which = spawnSync("sh", ["-c", `command -v ${tool}`], { encoding: "utf8" }).stdout.trim()
    if (which) candidates.push(dirname(dirname(which)), dirname(dirname(realpathSync(which))))
  }
  candidates.push(process.env.MOON_HOME, join(process.env.HOME ?? "", ".moon"))
  const found = candidates.find((c) => c && existsSync(join(c, "lib", "core", "_build")))
  if (!found) throw new Error("cannot locate the MoonBit toolchain root (lib/core); set MOON_TOOLCHAIN_ROOT")
  return found
}

const sh = (command) =>
  new Promise((resolve) => execFile("sh", ["-c", command], { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 }, (_err, stdout, stderr) => resolve(stdout + stderr)))

rmSync(gen, { recursive: true, force: true })
let failed = 0
try {
  for (const file of cases) {
    const dir = join(gen, "c" + file.replace(/\.mbt$/, ""))
    mkdirSync(dir, { recursive: true })
    // `// import: Agent AgentTesting` pulls packages of this module into the case.
    const own = (/^\/\/ import: (.+)$/m.exec(readFileSync(join(root, "cases", file), "utf8"))?.[1] ?? "").split(/\s+/).filter(Boolean)
    writeFileSync(
      join(dir, "moon.pkg"),
      'import {\n' + libraries.map((p) => '  "opraying/effect/' + p + '",\n').join("") + own.map((p) => '  "opraying/effect-ui/' + p + '",\n').join("") + '}\n\nsupported_targets = "js"\n\nwarnings = "-unused_value-unused_constructor-unused_field-unused_type_declaration-missing_priv-struct_never_constructed-unused_package"\n'
    )
    writeFileSync(join(dir, "main.mbt"), prelude + "\n" + readFileSync(join(root, "cases", file), "utf8"))
  }

  // Pull opraying/effect (registry) once; cases import those packages, they are not local dirs.
  const dep = spawnSync("moon", ["check", join(gen, "c" + cases[0].replace(/\.mbt$/, "")), "--target", "js"], { encoding: "utf8" })
  if (dep.status !== 0) {
    process.stdout.write(dep.stdout + dep.stderr)
    throw new Error("the library packages do not check")
  }
  const plan = spawnSync("moon", ["check", "--target", "js", "--dry-run"], { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 }).stdout
  const tc = toolchainRoot()
  const results = await Promise.all(cases.map(async (file) => {
    const name = file.replace(/\.mbt$/, "")
    const line = plan.split("\n").find((l) => l.startsWith(`moonc check ./${gen}/c${name}/main.mbt `))
    if (!line) throw new Error(`no moonc command planned for ${name}`)
    const out = await sh(line.replaceAll("$MOON_TOOLCHAIN_ROOT", tc) + " -error-format json")
    const ds = []
    for (const l of out.split("\n")) {
      if (!l.startsWith("{")) {
        if (l.includes("bug in the compiler")) throw new Error(`moonc crashed on ${name}:\n${out}`)
        continue
      }
      let d
      try { d = JSON.parse(l) } catch { continue }
      // Diagnostics inside the shared prelude are not about the case.
      if (d.$message_type === "diagnostic" && Number(d.loc.split(":")[0]) > preludeLines) ds.push(d)
    }
    return { file, name, ds }
  }))

  for (const { file, name, ds } of results) {
    const expect = /^\/\/ expect: (ok|error|warning)(?: (\d+) (.*))?$/m.exec(readFileSync(join(root, "cases", file), "utf8"))
    if (!expect) throw new Error(`${file}: missing "// expect:" header`)
    const errors = ds.filter((d) => d.level === "error")
    let ok
    if (expect[1] === "ok") ok = ds.length === 0
    else {
      const hit = ds.some((d) => d.level === expect[1] && d.error_code === Number(expect[2]) && d.message.includes(expect[3]))
      ok = hit && (expect[1] === "error" || errors.length === 0)
    }
    console.log(`${ok ? "ok  " : "FAIL"} ${name}  [${expect[1]}${expect[2] ? " " + expect[2] : ""}]`)
    if (!ok) {
      failed++
      for (const d of ds) console.log(`       ${d.level} ${d.error_code} @${d.loc}: ${d.message.split("\n")[0]}`)
    }
  }
} finally {
  if (!process.env.KEEP_GEN) rmSync(gen, { recursive: true, force: true })
}
console.log(failed === 0 ? `inference: ${cases.length} cases as documented` : `inference: ${failed} case(s) differ from the documented behaviour`)
process.exit(failed === 0 ? 0 : 1)