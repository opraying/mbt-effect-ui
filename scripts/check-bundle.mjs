#!/usr/bin/env node
// Run a bundled IIFE the way an embedded engine would: in a fresh context
// that has no module system and only the globals listed below. If the
// program prints what it prints on Node, the bundle is self-contained and
// these globals are all a host has to provide.
//
// Usage: check-bundle.mjs <bundle.js> <expected-output.txt>
import { readFileSync } from "node:fs"
import vm from "node:vm"

const [bundle, expectedFile] = process.argv.slice(2)
if (!bundle || !expectedFile) {
  console.error("usage: check-bundle.mjs <bundle.js> <expected-output.txt>")
  process.exit(2)
}
// The host contract. TextEncoder / TextDecoder are constructed when the
// effect modules load; the timers drive the fibers.
const hostGlobals = ["setTimeout", "clearTimeout", "TextEncoder", "TextDecoder"]
const lines = []
const context = { console: { log: (line) => lines.push(String(line)), warn() {}, error: (line) => lines.push("error: " + line) } }
for (const name of hostGlobals) context[name] = globalThis[name]

const source = readFileSync(bundle, "utf8")
try {
  vm.runInNewContext(source, context, { filename: bundle })
} catch (error) {
  console.error("check-bundle: the bundle threw while loading: " + (error?.message ?? error))
  process.exit(1)
}
const expected = readFileSync(expectedFile, "utf8")
const last = expected.trimEnd().split("\n").at(-1)
const deadline = Date.now() + 10000
const poll = setInterval(() => {
  const done = lines.at(-1) === last
  if (!done && Date.now() < deadline) return
  clearInterval(poll)
  const actual = lines.join("\n") + "\n"
  if (actual !== expected) {
    console.error("check-bundle: the output differs from " + expectedFile + ":\n" + actual)
    process.exit(1)
  }
  console.log("check-bundle: " + bundle + " runs with console + " + hostGlobals.join(", ") + " (" + lines.length + " lines as expected)")
}, 20)
