#!/usr/bin/env node
// TypeScript Semantic IR extractor for `@effect/ui*` packages (Effect-TS/ui).
//
// Walks dist/*.d.ts across `@effect/ui`, `@effect/ui-kit`, `@effect/ui-devtools`, and
// `@effect/ui-opentui` (skipping Vite build-time plugins, ambient virtual modules, and barrels).
// Effect channels are classified the same way as opraying/effect.
//
// Usage:
//   import { loadTsrsIR } from "./tsrs-ir.mjs"
//   node scripts/tsrs-ir.mjs [--refresh] [filter...]
import { createHash } from "node:crypto"
import { existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join, relative, resolve, sep } from "node:path"
import { fileURLToPath, pathToFileURL } from "node:url"
import { SKIP_UI_SPECS, UI_NPM_PACKAGES } from "./ui-manifest.mjs"

const IR_SCHEMA_VERSION = 15
const CACHE_PATH = "_build/tsrs-ir.json"
const OPTION_FIELDS_CAP = 32
const RETURN_FIELDS_CAP = 20

// M3: Sanitize machine-local absolute `import("<abs>/node_modules/<spec>")` paths emitted by
// TypeScript/tsrs `typeToString(..., NoTruncation)` into portable package specifiers.
function sanitizeTypeStr(str) {
  if (!str) return str
  return str.replace(/import\((["'])([^"']*?\/node_modules\/)([^"']+)\1\)/g, (_m, q, _prefix, rest) => {
    const spec = rest
      .replace(/^((?:@[^/]+\/)?[^/]+)\/(?:dist|src)\//, "$1/")
      .replace(/(?:\.d)?\.[cm]?[jt]sx?$/, "")
      .replace(/\/index$/, "")
    return `import(${q}${spec}${q})`
  })
}

function typeToStr(checker, Sync, ty) {
  return sanitizeTypeStr(checker.typeToString(ty, undefined, Sync.TypeFormatFlags?.NoTruncation ?? 1))
}

const pkgMetaCache = new Map()

function readPackageMeta(pkgName, repoRoot) {
  const key = `${repoRoot}::${pkgName}`
  if (pkgMetaCache.has(key)) return pkgMetaCache.get(key)
  const pkgJsonPath = join(repoRoot, "node_modules", pkgName, "package.json")
  let version = "4.1.5"
  let repoDirectory = pkgName === "effect" ? "packages/effect" : undefined
  let peerDeps = []
  let optionalPeerDeps = []
  let dependencies = []
  if (existsSync(pkgJsonPath)) {
    try {
      const pj = JSON.parse(readFileSync(pkgJsonPath, "utf8"))
      if (pj.version) version = pj.version
      if (pj.repository?.directory) repoDirectory = pj.repository.directory
      if (pkgName !== "effect") {
        peerDeps = Object.keys(pj.peerDependencies ?? {})
          .filter((d) => d !== "effect")
          .sort()
        optionalPeerDeps = peerDeps.filter((d) => Boolean(pj.peerDependenciesMeta?.[d]?.optional))
        dependencies = Object.keys(pj.dependencies ?? {})
          .filter((d) => d !== "effect")
          .sort()
      }
    } catch {
      // ignore malformed package.json
    }
  }
  const meta = { pkgName, version, repoDirectory, peerDeps, optionalPeerDeps, dependencies }
  pkgMetaCache.set(key, meta)
  return meta
}

function pkgRootOfImportSpec(spec) {
  if (!spec || spec.startsWith(".") || spec.startsWith("/") || spec.startsWith("#") || spec.startsWith("node:")) return undefined
  if (spec.startsWith("bun:")) return spec
  if (spec.startsWith("@")) {
    const parts = spec.split("/")
    return parts.length >= 2 ? `${parts[0]}/${parts[1]}` : spec
  }
  return spec.split("/")[0]
}

const staticImportSpecCache = new Map()

function scanStaticImportSpecifiers(jsPath) {
  const abs = resolve(jsPath)
  if (staticImportSpecCache.has(abs)) return staticImportSpecCache.get(abs)
  if (!existsSync(abs)) {
    staticImportSpecCache.set(abs, [])
    return []
  }
  const src = readFileSync(abs, "utf8")
  const specs = new Set()
  for (const m of src.matchAll(/\b(?:import|export)\s+(?:[^"';]*?\bfrom\s+)?["']([^"']+)["']/g)) {
    specs.add(m[1])
  }
  const out = [...specs]
  staticImportSpecCache.set(abs, out)
  return out
}

function collectTransitiveExternalImports(entryJsPath, selfPkgName, visited = new Set()) {
  const abs = resolve(entryJsPath)
  if (visited.has(abs) || !existsSync(abs)) return new Set()
  visited.add(abs)
  const ext = new Set()
  for (const sp of scanStaticImportSpecifiers(abs)) {
    if (sp.startsWith(".")) {
      const target = resolve(dirname(abs), sp.endsWith(".js") ? sp : `${sp}.js`)
      for (const x of collectTransitiveExternalImports(target, selfPkgName, visited)) ext.add(x)
    } else {
      const root = pkgRootOfImportSpec(sp)
      if (root && root !== "effect" && root !== selfPkgName && !UI_NPM_PACKAGES.includes(root)) ext.add(root)
    }
  }
  return ext
}

export function resolveUpstreamMeta(pkgName, spec, repoRoot = process.cwd()) {
  const pkgMeta = readPackageMeta(pkgName, repoRoot)
  const isIndex = spec === pkgName
  const subpath = isIndex ? "" : spec.slice(pkgName.length + 1)
  const pkgDir = join(repoRoot, "node_modules", pkgName)
  const srcCandidates = isIndex
    ? ["src/index.ts", "src/index.tsx"]
    : [`src/${subpath}.ts`, `src/${subpath}.tsx`, `src/${subpath}/index.ts`]
  let srcRelFile = srcCandidates[0]
  let srcPath = join(pkgDir, srcRelFile)
  for (const cand of srcCandidates) {
    const p = join(pkgDir, cand)
    if (existsSync(p)) {
      srcRelFile = cand
      srcPath = p
      break
    }
  }
  const apiSlug = pkgName === "effect" ? "effect" : pkgName.replace(/^@effect\//, "")
  const apiBaseUrl = pkgName.startsWith("@effect/ui")
    ? subpath
      ? `https://github.com/Effect-TS/ui/blob/main/${pkgMeta.repoDirectory ?? "packages/ui"}/${srcRelFile}`
      : `https://github.com/Effect-TS/ui/tree/main/${pkgMeta.repoDirectory ?? "packages/ui"}`
    : subpath
      ? `https://effect.website/docs/v4/api/${apiSlug}/${subpath}`
      : `https://effect.website/docs/v4/api/${apiSlug}`
  const sourceRepo = pkgName.startsWith("@effect/ui")
    ? "https://github.com/Effect-TS/ui"
    : "https://github.com/Effect-TS/effect"
  const sourceBaseUrl =
    pkgMeta.repoDirectory && existsSync(srcPath)
      ? `${sourceRepo}/blob/main/${pkgMeta.repoDirectory}/${srcRelFile}`
      : undefined
  return {
    pkgName,
    version: pkgMeta.version,
    repoDirectory: pkgMeta.repoDirectory,
    subpath,
    srcRelFile,
    srcPath: existsSync(srcPath) ? resolve(srcPath) : undefined,
    apiBaseUrl,
    sourceBaseUrl,
  }
}

function parseJsDocComment(rawComment) {
  // rawComment is lines inside `/** ... */`
  const rawLines = rawComment
    .replace(/^\s*\/\*\*\s*/, "")
    .replace(/\s*\*\/\s*$/, "")
    .split("\n")
    .map((l) => l.replace(/^\s*\*\s?/, ""))

  let since
  let category
  let stability
  const bodyLines = []
  let inCodeFence = false
  let skipExampleSection = false

  for (const line of rawLines) {
    const trimmed = line.trim()
    if (trimmed.startsWith("```")) {
      inCodeFence = !inCodeFence
      continue
    }
    if (inCodeFence) continue

    const tagMatch = /^@([a-zA-Z0-9_-]+)(?:\s+(.*))?$/.exec(trimmed)
    if (tagMatch) {
      const tag = tagMatch[1]
      const val = (tagMatch[2] ?? "").trim()
      if (tag === "example") {
        skipExampleSection = true
        continue
      }
      skipExampleSection = false
      if (tag === "since" && val && !since) since = val
      else if (tag === "category" && val && !category) category = val
      else if (tag === "stability" && val && !stability) stability = val
      continue
    }
    if (skipExampleSection) continue
    if (/^\*\*Example\b/i.test(trimmed)) {
      skipExampleSection = true
      continue
    }
    bodyLines.push(line.replace(/\s+$/, ""))
  }

  // Collapse leading/trailing blank lines and limit to 12 prose lines
  while (bodyLines.length > 0 && bodyLines[0].trim() === "") bodyLines.shift()
  while (bodyLines.length > 0 && bodyLines[bodyLines.length - 1].trim() === "") bodyLines.pop()

  const compacted = []
  let lastBlank = false
  for (const l of bodyLines) {
    const isBlank = l.trim() === ""
    if (isBlank && lastBlank) continue
    compacted.push(l)
    lastBlank = isBlank
    if (compacted.length >= 12) break
  }
  while (compacted.length > 0 && compacted[compacted.length - 1].trim() === "") compacted.pop()

  const firstPara = []
  for (const l of compacted) {
    if (l.trim() === "") break
    firstPara.push(l.trim())
  }
  const summary = firstPara.join(" ").replace(/\s+/g, " ").trim()
  return {
    doc: summary,
    docBody: compacted,
    since,
    category,
    stability,
  }
}

export function scanSourceDocs(srcPath, dtsPath) {
  const targetPath = srcPath && existsSync(srcPath) ? srcPath : dtsPath && existsSync(dtsPath) ? dtsPath : undefined
  const topExports = new Map()
  const memberDocs = new Map()
  if (!targetPath) return { topExports, memberDocs, targetPath: undefined }

  const text = readFileSync(targetPath, "utf8")
  const lines = text.split("\n")

  // First pass: track top-level JSDoc blocks attached to declarations, and interface/class member docs
  let pendingDoc = null
  let inComment = false
  let commentBuf = []
  let activeInterface = null
  let braceDepth = 0

  for (let i = 0; i < lines.length; i++) {
    const lineNum = i + 1
    const line = lines[i]
    const trimmed = line.trim()

    if (!inComment && trimmed.startsWith("/**")) {
      commentBuf = [line]
      if (trimmed.includes("*/") && trimmed.indexOf("*/") > trimmed.indexOf("/**") + 2) {
        pendingDoc = parseJsDocComment(commentBuf.join("\n"))
      } else {
        inComment = true
      }
      continue
    }
    if (inComment) {
      commentBuf.push(line)
      if (trimmed.includes("*/")) {
        inComment = false
        pendingDoc = parseJsDocComment(commentBuf.join("\n"))
      }
      continue
    }
    if (!trimmed || trimmed.startsWith("//")) continue

    if (braceDepth === 0) {
      const mExp =
        /^export\s+(?:declare\s+)?(?:abstract\s+)?(?:async\s+)?(?:function\*?|const|let|var|class|interface|type|enum|namespace)\s+([A-Za-z_$][\w$]*)\b/.exec(
          trimmed,
        )
      if (mExp) {
        const name = mExp[1]
        if (!topExports.has(name)) {
          topExports.set(name, {
            sourceLine: lineNum,
            ...(pendingDoc ?? { doc: "", docBody: [] }),
          })
        } else if (pendingDoc && !topExports.get(name).doc && pendingDoc.doc) {
          const prev = topExports.get(name)
          topExports.set(name, { ...prev, ...pendingDoc })
        }
        if (/^export\s+(?:declare\s+)?interface\s+([A-Za-z_$][\w$]*)\b/.test(trimmed) && trimmed.includes("{")) {
          activeInterface = name
        }
        pendingDoc = null
      } else if (/^export\s*\{([^}]+)\}/.test(trimmed)) {
        const inner = /^export\s*\{([^}]+)\}/.exec(trimmed)[1]
        for (const item of inner.split(",")) {
          const cleaned = item.trim().replace(/^type\s+/, "")
          if (!cleaned) continue
          const asMatch = /([A-Za-z_$][\w$]*)\s+as\s+([A-Za-z_$][\w$]*)/.exec(cleaned)
          const expName = asMatch ? asMatch[2] : cleaned.split(/\s+/)[0]
          if (expName && !topExports.has(expName)) {
            topExports.set(expName, {
              sourceLine: lineNum,
              ...(pendingDoc ?? { doc: "", docBody: [] }),
            })
          }
        }
        pendingDoc = null
      } else {
        // Record non-exported helper decls in case they are re-exported later via `export { ... }`
        const mLocal = /^(?:const|function\*?|class|interface)\s+([A-Za-z_$][\w$]*)\b/.exec(trimmed)
        if (mLocal && !topExports.has(`__local__:${mLocal[1]}`)) {
          topExports.set(`__local__:${mLocal[1]}`, {
            sourceLine: lineNum,
            ...(pendingDoc ?? { doc: "", docBody: [] }),
          })
        }
        pendingDoc = null
      }
    } else if (activeInterface && braceDepth === 1) {
      const mMem = /^(?:readonly\s+)?([A-Za-z_$][\w$]*)\s*[?:(]/.exec(trimmed)
      if (mMem) {
        const memName = mMem[1]
        if (!memberDocs.has(memName)) {
          memberDocs.set(memName, {
            sourceLine: lineNum,
            ...(pendingDoc ?? { doc: "", docBody: [] }),
          })
        }
      }
      pendingDoc = null
    } else {
      pendingDoc = null
    }

    // Approximate brace depth tracking (sufficient for Effect TS top-level vs interface members)
    for (let k = 0; k < line.length; k++) {
      const ch = line[k]
      if (ch === "{") braceDepth++
      else if (ch === "}") {
        braceDepth = Math.max(0, braceDepth - 1)
        if (braceDepth === 0) activeInterface = null
      }
    }
  }

  return { topExports, memberDocs, targetPath }
}

function walkDistFiles(distDir, rel = "", includeIndex = false) {
  const out = []
  if (!existsSync(distDir)) return out
  for (const name of readdirSync(distDir).sort()) {
    if (name === "internal") continue
    const full = join(distDir, name)
    const r = rel ? `${rel}/${name}` : name
    if (statSync(full).isDirectory()) {
      out.push(...walkDistFiles(full, r, false))
    } else if (name.endsWith(".d.ts")) {
      if (name === "index.d.ts" && !includeIndex) continue
      out.push({ rel: r, dtsPath: resolve(full), jsPath: resolve(full.replace(/\.d\.ts$/, ".js")) })
    }
  }
  return out
}

function exportTarget(node) {
  if (!node) return undefined
  if (typeof node === "string") return { js: node, dts: node }
  if (typeof node !== "object") return undefined
  if (node.types || node.default || node.import) {
    const js = node.default || node.import || node.types
    const dts = node.types || node.default || node.import
    return js && dts ? { js, dts } : undefined
  }
  for (const key of ["import", "node", "browser", "default", "require"]) {
    if (node[key]) {
      const inner = exportTarget(node[key])
      if (inner) return inner
    }
  }
  return undefined
}

export function discoverUpstreamModules(repoRoot = process.cwd()) {
  const entries = []
  for (const pkgName of UI_NPM_PACKAGES) {
    const pkgDir = join(repoRoot, "node_modules", pkgName)
    const distDir = pkgName === "effect" ? join(pkgDir, "dist", "ui") : join(pkgDir, "dist")
    const prefix = pkgName === "effect" ? "ui" : ""
    if (!existsSync(distDir)) continue
    for (const f of walkDistFiles(distDir, prefix, false)) {
      const sub = f.rel.replace(/\.d\.ts$/, "")
      const spec = `${pkgName}/${sub}`
      if (SKIP_UI_SPECS.has(spec)) continue
      entries.push({ pkgName, spec, dtsPath: f.dtsPath, jsPath: f.jsPath, isIndex: false })
    }
  }
  return entries
}

function parseStaticDefaultExpr(rawExpr) {
  if (!rawExpr) return { defaultKind: "complex" }
  const expr = rawExpr.trim().replace(/\/\*[\s\S]*?\*\//g, "").trim()
  if (expr === "constTrue" || expr === "() => true" || expr === "constant(true)") {
    return { defaultKind: "boolean", defaultLiteral: true }
  }
  if (expr === "constFalse" || expr === "() => false" || expr === "constant(false)") {
    return { defaultKind: "boolean", defaultLiteral: false }
  }
  const mStr = /^(?:\(\s*\)\s*=>\s*|constant\s*\(\s*)(?:"((?:[^"\\]|\\.)*)"|'((?:[^'\\]|\\.)*)')\s*\)?$/.exec(expr)
  if (mStr) {
    const raw = mStr[1] ?? mStr[2] ?? ""
    try {
      const unescaped = mStr[1] !== undefined ? JSON.parse(`"${raw}"`) : raw.replace(/\\'/g, "'").replace(/\\\\/g, "\\")
      return { defaultKind: "string", defaultLiteral: unescaped }
    } catch {
      return { defaultKind: "string", defaultLiteral: raw }
    }
  }
  const mNum = /^(?:\(\s*\)\s*=>\s*|constant\s*\(\s*)(-?\d+(?:\.\d+)?)\s*\)?$/.exec(expr)
  if (mNum) {
    const num = Number(mNum[1])
    if (Number.isFinite(num)) return { defaultKind: "number", defaultLiteral: num }
  }
  if (/^(?:\(\s*\)\s*=>\s*\[\s*\]|constant\s*\(\s*\[\s*\]\s*\))$/.test(expr)) {
    return { defaultKind: "empty_array", defaultLiteral: [] }
  }
  if (/^(?:\(\s*\)\s*=>\s*\(\s*\{\s*\}\s*\)|constant\s*\(\s*\{\s*\}\s*\))$/.test(expr)) {
    return { defaultKind: "empty_record", defaultLiteral: {} }
  }
  return { defaultKind: "complex" }
}

function classifyRuntimeDefault(val) {
  if (typeof val === "string") return { defaultKind: "string", defaultLiteral: val }
  if (typeof val === "number" && Number.isFinite(val)) return { defaultKind: "number", defaultLiteral: val }
  if (typeof val === "boolean") return { defaultKind: "boolean", defaultLiteral: val }
  if (Array.isArray(val) && val.length === 0) return { defaultKind: "empty_array", defaultLiteral: [] }
  if (val !== null && typeof val === "object" && Object.getPrototypeOf(val) === Object.prototype && Object.keys(val).length === 0) {
    return { defaultKind: "empty_record", defaultLiteral: {} }
  }
  return { defaultKind: "complex" }
}

// rolldown entries re-export bindings from hashed chunks
// (`import { t as AdditionalToolCatalog } from "./ToolExposure-hTJT2ekj.mjs"`), so a service key
// or Reference default declared in a chunk is found by following relative imports.
const rawJsMetaCache = new Map()
function rawJsMeta(jsPath) {
  if (rawJsMetaCache.has(jsPath)) return rawJsMetaCache.get(jsPath)
  const meta = scanJsMetadataLocal(jsPath)
  const js = existsSync(jsPath) ? readFileSync(jsPath, "utf8") : ""
  const parseSpecs = (list) =>
    list
      .split(",")
      .map((s) => s.trim().replace(/^type\s+/, ""))
      .filter(Boolean)
      .map((s) => {
        const m = /^(\w+)(?:\s+as\s+(\w+))?$/.exec(s)
        return m ? [m[1], m[2] ?? m[1]] : null
      })
      .filter(Boolean)
  const imports = new Map() // local -> { file, imported }
  const nsImports = new Map() // ns -> file
  const reexports = new Map() // exported -> { file, imported }
  const exportsLocal = new Map() // exported -> local
  for (const m of js.matchAll(/import\s*\*\s*as\s+(\w+)\s+from\s*["'](\.[^"']+)["']/g)) {
    nsImports.set(m[1], join(dirname(jsPath), m[2]))
  }
  for (const m of js.matchAll(/import\s*\{([^}]*)\}\s*from\s*["'](\.[^"']+)["']/g)) {
    const target = join(dirname(jsPath), m[2])
    for (const [imported, local] of parseSpecs(m[1])) imports.set(local, { file: target, imported })
  }
  for (const m of js.matchAll(/export\s*\{([^}]*)\}(\s*from\s*["'](\.[^"']+)["'])?/g)) {
    for (const [local, exported] of parseSpecs(m[1])) {
      if (m[3]) reexports.set(exported, { file: join(dirname(jsPath), m[3]), imported: local })
      else exportsLocal.set(exported, local)
    }
  }
  for (const m of js.matchAll(/\b(export\s+)?(?:const|let|var)\s+(\w+)\s*=\s*(\w+)\.(\w+)/g)) {
    const target = nsImports.get(m[3])
    if (!target) continue
    if (m[1]) reexports.set(m[2], { file: target, imported: m[4] })
    else imports.set(m[2], { file: target, imported: m[4] })
  }
  const entry = { ...meta, imports, reexports, exportsLocal }
  rawJsMetaCache.set(jsPath, entry)
  return entry
}

function resolveJsBinding(jsPath, exportName, depth = 0) {
  if (depth > 8 || !existsSync(jsPath)) return undefined
  const m = rawJsMeta(jsPath)
  const re = m.reexports.get(exportName)
  if (re) return resolveJsBinding(re.file, re.imported, depth + 1)
  const local = m.exportsLocal.get(exportName) ?? exportName
  if (Object.hasOwn(m.serviceKeys, local) && local !== "__defaultIds") {
    return { key: m.serviceKeys[local], refDefault: m.referenceDefaults[local] }
  }
  const imp = m.imports.get(local)
  if (imp) return resolveJsBinding(imp.file, imp.imported, depth + 1)
  return undefined
}

function scanJsMetadata(jsPath) {
  const meta = scanJsMetadataLocal(jsPath)
  for (const name of meta.runtimeExports) {
    if (Object.hasOwn(meta.serviceKeys, name)) continue
    const found = resolveJsBinding(jsPath, name)
    if (!found) continue
    meta.serviceKeys[name] = found.key
    if (found.refDefault && !meta.referenceDefaults[name]) meta.referenceDefaults[name] = found.refDefault
  }
  return meta
}

function scanJsMetadataLocal(jsPath) {
  const runtimeExports = new Set()
  const serviceKeys = {}
  const referenceDefaults = {}
  const constantLayers = new Set()
  if (!existsSync(jsPath)) return { runtimeExports, serviceKeys, referenceDefaults, constantLayers }
  const js = readFileSync(jsPath, "utf8")

  const strConsts = {}
  for (const m of js.matchAll(/(?:const|let|var)\s+(\w+)\s*=\s*(?:"([^"]+)"|'([^']+)')/g)) {
    strConsts[m[1]] = m[2] ?? m[3]
  }
  const resolveArg = (raw) => {
    const t = raw.trim()
    const lit = /^["']([^"']+)["']$/.exec(t)
    if (lit) return lit[1]
    return Object.hasOwn(strConsts, t) ? strConsts[t] : undefined
  }

  for (const m of js.matchAll(/export\s+(?:async\s+)?function\s*\*?\s*(\w+)/g)) runtimeExports.add(m[1])
  for (const m of js.matchAll(/export\s+(?:const|let|var|class)\s+(\w+)/g)) runtimeExports.add(m[1])
  for (const m of js.matchAll(/export\s*\{([^}]+)\}/g)) {
    for (const item of m[1].split(",")) {
      const cleaned = item.trim().replace(/^type\s+/, "")
      if (!cleaned) continue
      const asMatch = /(\w+)\s+as\s+(\w+)/.exec(cleaned)
      runtimeExports.add(asMatch ? asMatch[2] : cleaned.split(/\s+/)[0])
    }
  }
  for (const m of js.matchAll(/(?:const|let|var|export\s+(?:const|class))\s+(\w+)(?:\s+extends\s+(?:\/\*#__PURE__\*\/\s*)?[\w.]+)?\s*(?:=\s*(?:\/\*#__PURE__\*\/\s*)?(?:[\w.]+\.)?(?:Service|Reference)(?:\([^)]*\))*\(([^,)]+)|\([^)]*\)\s*\(([^,)]+))/g)) {
    const val = resolveArg(m[2] ?? m[3] ?? "")
    if (val) serviceKeys[m[1]] = val
  }
  // `var X = class [X] extends Context.Service()("key") {}` (rolldown's lowering of `class X extends …`).
  for (const m of js.matchAll(/(?:const|let|var)\s+(\w+)\s*=\s*class(?:\s+\w+)?\s+extends\s+(?:\/\*#__PURE__\*\/\s*)?(?:[\w.]+\.)?(?:Service|Reference|Tag)(?:\([^)]*\))*\(([^,)]+)/g)) {
    const val = resolveArg(m[2])
    if (val && !serviceKeys[m[1]]) serviceKeys[m[1]] = val
  }
  // Extract static `defaultValue` expressions from `Reference(key, { ... defaultValue: <expr> })`
  // using balanced brace/paren scanning so `() => ({})` and multiline options parse reliably.
  const scanBalanced = (src, openIdx, openCh, closeCh) => {
    let depth = 0
    let inStr = null
    for (let i = openIdx; i < src.length; i++) {
      const ch = src[i]
      if (inStr) {
        if (ch === "\\") { i++; continue }
        if (ch === inStr) inStr = null
        continue
      }
      if (ch === "\"" || ch === "'" || ch === "`") { inStr = ch; continue }
      if (ch === openCh) depth++
      else if (ch === closeCh) {
        depth--
        if (depth === 0) return i
      }
    }
    return -1
  }
  const refDeclRe = /(?:const|let|var|export\s+(?:const|class))\s+(\w+)[^;]{0,200}\bReference\s*\(/g
  for (const m of js.matchAll(refDeclRe)) {
    const name = m[1]
    const openParen = m.index + m[0].length - 1
    const closeParen = scanBalanced(js, openParen, "(", ")")
    if (closeParen < 0) continue
    const argsStr = js.slice(openParen + 1, closeParen)
    const commaIdx = argsStr.indexOf(",")
    if (commaIdx < 0) continue
    const keyVal = resolveArg(argsStr.slice(0, commaIdx))
    if (keyVal && !serviceKeys[name]) serviceKeys[name] = keyVal
    const rest = argsStr.slice(commaIdx + 1)
    const defKeyMatch = /\bdefaultValue\s*:\s*/.exec(rest)
    if (!defKeyMatch) continue
    let pos = defKeyMatch.index + defKeyMatch[0].length
    let depth = 0
    let inStr = null
    let endPos = rest.length
    for (let i = pos; i < rest.length; i++) {
      const ch = rest[i]
      if (inStr) {
        if (ch === "\\") { i++; continue }
        if (ch === inStr) inStr = null
        continue
      }
      if (ch === "\"" || ch === "'" || ch === "`") { inStr = ch; continue }
      if (ch === "(" || ch === "{" || ch === "[") depth++
      else if (ch === ")" || ch === "}" || ch === "]") {
        if (depth === 0) { endPos = i; break }
        depth--
      } else if (ch === "," && depth === 0) {
        endPos = i
        break
      }
    }
    referenceDefaults[name] = parseStaticDefaultExpr(rest.slice(pos, endPos))
  }
  const bareIds = []
  for (const m of js.matchAll(/(?:Service|Reference)(?:\([^)]*\))*\(([^,)]+)/g)) {
    const val = resolveArg(m[1])
    if (val) bareIds.push(val)
  }
  if (bareIds.length > 0) serviceKeys.__defaultIds = bareIds

  for (const m of js.matchAll(/export\s+const\s+(layer\w*|Layer\w*)\s*=/g)) {
    constantLayers.add(m[1])
  }
  return { runtimeExports, serviceKeys, referenceDefaults, constantLayers }
}

function splitUnionTop(str) {
  if (!str) return []
  const parts = []
  let depth = 0
  let cur = ""
  for (let i = 0; i < str.length; i++) {
    const ch = str[i]
    if (ch === "(" || ch === "<" || ch === "[" || ch === "{") depth++
    else if (ch === ")" || (ch === ">" && str[i - 1] !== "=") || ch === "]" || ch === "}") depth--
    if (ch === "|" && depth === 0) {
      parts.push(cur.trim())
      cur = ""
    } else cur += ch
  }
  if (cur.trim()) parts.push(cur.trim())
  return parts
}

function getSymbolFilePath(sym) {
  if (!sym) return undefined
  const refFile = sym.reference?.file?.fileName
  if (refFile) return refFile
  const parentFile = sym.getParent?.()?.reference?.file?.fileName
  if (parentFile) return parentFile
  const decls = sym.declarations ?? (sym.valueDeclaration ? [sym.valueDeclaration] : [])
  for (const d of decls) {
    try {
      const sf = typeof d.getSourceFile === "function" ? d.getSourceFile() : d.sourceFile ?? d.fileOwner
      if (sf?.fileName) return sf.fileName
    } catch {
      // ignore
    }
  }
  return undefined
}

function filePathToModuleSpec(filePath, repoRoot) {
  if (!filePath) return undefined
  const norm = filePath.split(sep).join("/")
  const nmIdx = norm.lastIndexOf("/node_modules/")
  let rel = nmIdx >= 0 ? norm.slice(nmIdx + "/node_modules/".length) : relative(repoRoot, filePath).split(sep).join("/")
  if (rel.startsWith("node_modules/")) rel = rel.slice("node_modules/".length)
  const mEffect = /^effect\/(?:dist|src)\/(.+?)(?:\.d)?\.tsx?$/.exec(rel)
  if (mEffect) {
    return mEffect[1] === "index" ? "effect" : `effect/${mEffect[1]}`
  }
  const mAt = /^(@effect\/[^/]+)\/(?:dist|src)\/(.+?)(?:\.d)?\.tsx?$/.exec(rel)
  if (mAt) {
    return mAt[2] === "index" ? mAt[1] : `${mAt[1]}/${mAt[2]}`
  }
  return undefined
}

function isTypeNullable(Sync, ty) {
  if (!ty) return false
  if (ty.flags & Sync.TypeFlags.Null) return true
  if (ty.isUnionType?.()) {
    return ty.getTypes().some((u) => Boolean(u.flags & Sync.TypeFlags.Null))
  }
  return false
}

function extractStringLiteralMembers(checker, Sync, ty) {
  if (!ty || !ty.isUnionType?.()) return undefined
  const members = ty.getTypes()
  if (!members || members.length < 2) return undefined
  const out = []
  for (const u of members) {
    if (!(u.flags & Sync.TypeFlags.StringLiteral)) return undefined
    if (typeof u.value === "string") {
      out.push(u.value)
    } else {
      const s = typeToStr(checker, Sync, u)
      try {
        const parsed = JSON.parse(s)
        if (typeof parsed !== "string") return undefined
        out.push(parsed)
      } catch {
        return undefined
      }
    }
  }
  return out
}

function inspectTypeMeta(checker, Sync, ty, repoRoot) {
  if (!ty) {
    return {
      nullable: false,
      isDurationInput: false,
      isDuration: false,
      isDateTimeInput: false,
      isByteSizeInput: false,
    }
  }
  const nullable = isTypeNullable(Sync, ty)
  const nn = checker.getNonNullableType?.(ty) ?? ty
  const tyAlias = ty.getAliasSymbol?.() ?? ty.aliasSymbol
  const nnAlias = nn.getAliasSymbol?.() ?? nn.aliasSymbol
  const aliasSym = nnAlias ?? tyAlias
  const tySym = ty.getSymbol?.() ?? ty.symbol
  const nnSym = nn.getSymbol?.() ?? nn.symbol
  const valSym = nnSym ?? tySym

  const aliasName = aliasSym?.name && !aliasSym.name.startsWith("__") ? aliasSym.name : undefined
  const aliasFile = aliasSym ? getSymbolFilePath(aliasSym) : undefined
  const aliasMod = filePathToModuleSpec(aliasFile, repoRoot)

  const valSymName = valSym?.name && !valSym.name.startsWith("__") ? valSym.name : undefined
  const valSymFile = valSym ? getSymbolFilePath(valSym) : undefined
  const valSymMod = filePathToModuleSpec(valSymFile, repoRoot)

  const typeDeclName = aliasName ?? valSymName
  const typeDeclModule = aliasMod ?? valSymMod

  const isDurationInput = Boolean(aliasName === "Input" && aliasMod === "effect/Duration")
  const isDuration = Boolean(
    !isDurationInput &&
      ((aliasName === "Duration" && aliasMod === "effect/Duration") ||
        (valSymName === "Duration" && valSymMod === "effect/Duration")),
  )
  const isDateTimeInput = Boolean(aliasName === "Input" && aliasMod === "effect/DateTime")
  const isByteSizeInput = Boolean(aliasName === "Input" && aliasMod === "effect/ByteSize")

  const stringLiteralMembers = extractStringLiteralMembers(checker, Sync, nn)

  const meta = {
    nullable,
    isDurationInput,
    isDuration,
    isDateTimeInput,
    isByteSizeInput,
  }
  if (aliasName) meta.typeAliasName = aliasName
  if (aliasMod) meta.typeAliasModule = aliasMod
  if (typeDeclName) meta.typeDeclName = typeDeclName
  if (typeDeclModule) meta.typeDeclModule = typeDeclModule
  if (stringLiteralMembers) meta.stringLiteralMembers = stringLiteralMembers
  return meta
}

const BUILTIN_VALUE_SERVICE_NAMES = new Set([
  "String",
  "Number",
  "Boolean",
  "BigInt",
  "Symbol",
  "Array",
  "ReadonlyArray",
  "Map",
  "ReadonlyMap",
  "WeakMap",
  "Set",
  "ReadonlySet",
  "WeakSet",
  "Record",
  "ReadonlyRecord",
  "Date",
  "RegExp",
  "URL",
  "Uint8Array",
  "ArrayBuffer",
  "DataView",
  "Promise",
  "Error",
  "Function",
  "Duration",
  "Headers",
  "Option",
  "Result",
  "Redacted",
  "Chunk",
  "HashMap",
  "HashSet",
])

function isValueServiceType(checker, Sync, svcType) {
  if (!svcType) return true
  const flags = svcType.flags ?? 0
  const PRIMITIVE_FLAGS =
    Sync.TypeFlags.StringLike |
    Sync.TypeFlags.NumberLike |
    Sync.TypeFlags.BigIntLike |
    Sync.TypeFlags.BooleanLike |
    Sync.TypeFlags.ESSymbolLike |
    Sync.TypeFlags.Void |
    Sync.TypeFlags.Undefined |
    Sync.TypeFlags.Null |
    Sync.TypeFlags.Never

  if ((flags & PRIMITIVE_FLAGS) !== 0) return true
  if (svcType.isUnionType?.() || (flags & Sync.TypeFlags.Union) !== 0) return true
  if (checker.isArrayType?.(svcType) || checker.isTupleType?.(svcType) || svcType.isTupleType?.()) return true

  // Intersections containing a primitive (e.g. branded `string & Brand<...>`, `ByteSize = bigint & Brand<...>`)
  // or a Record index signature without callable service methods (e.g. `ClickhouseSettings`).
  if ((flags & Sync.TypeFlags.Intersection) !== 0) {
    const members = svcType.getTypes?.() ?? []
    if (members.some((m) => (m.flags & PRIMITIVE_FLAGS) !== 0 || m.isUnionType?.())) return true
    if (
      (svcType.getStringIndexType?.() || svcType.getNumberIndexType?.()) &&
      checker.getSignaturesOfType(svcType, Sync.SignatureKind.Call).length === 0
    ) {
      const props = checker.getPropertiesOfType(svcType)
      const hasMethod = props.some(
        (p) => !p.name.startsWith("~") && checker.getSignaturesOfType(checker.getTypeOfSymbol(p), Sync.SignatureKind.Call).length > 0,
      )
      if (!hasMethod) return true
    }
  }

  const sym = svcType.getSymbol?.() ?? svcType.symbol
  const alias = svcType.getAliasSymbol?.() ?? svcType.aliasSymbol
  if ((sym && BUILTIN_VALUE_SERVICE_NAMES.has(sym.name)) || (alias && BUILTIN_VALUE_SERVICE_NAMES.has(alias.name))) {
    return true
  }

  const tStr = typeToStr(checker, Sync, svcType).trim()
  if (/^(?:Readonly<)?(?:Record|ReadonlyRecord|Map|ReadonlyMap|Set|ReadonlySet|Array|ReadonlyArray)<|^(?:readonly\s+)?\[/.test(tStr)) {
    return true
  }

  const props = checker.getPropertiesOfType(svcType)
  const nonInternalProps = props.filter((p) => !p.name.startsWith("~"))

  // Pure function type (callable with no domain properties; preserves callable service interfaces like SqlClient).
  if (checker.getSignaturesOfType(svcType, Sync.SignatureKind.Call).length > 0 && nonInternalProps.length === 0) {
    return true
  }

  // Record-like object with only an index signature (e.g. `{ readonly [k: string]: V }`).
  if (nonInternalProps.length === 0 && (svcType.getStringIndexType?.() || svcType.getNumberIndexType?.())) {
    return true
  }

  // Effect value types (Option/Result/Duration/Headers/Redacted/Chunk) stored directly in a Service/Reference.
  if (
    checker.getPropertyOfType(svcType, "~effect/Option") ||
    checker.getPropertyOfType(svcType, "~effect/Result") ||
    checker.getPropertyOfType(svcType, "~effect/Duration") ||
    checker.getPropertyOfType(svcType, "~effect/http/Headers") ||
    checker.getPropertyOfType(svcType, "~effect/Redacted")
  ) {
    return true
  }

  // Defense-in-depth guard: never enumerate JS String/Array/Number/Boolean prototype methods.
  if (props.some((p) => p.name === "charCodeAt" || p.name === "toReversed" || p.name === "toFixed")) {
    return true
  }

  return false
}

function hasConditionalOrIndexed(Sync, ty, depth = 0) {
  if (!ty || depth > 4) return false
  const flags = ty.flags ?? 0
  if (
    ty.isConditionalType?.() ||
    ty.isIndexedAccessType?.() ||
    (flags & (Sync.TypeFlags.Conditional | Sync.TypeFlags.IndexedAccess)) !== 0
  ) {
    return true
  }
  if (ty.isUnionType?.()) {
    return ty.getTypes().some((u) => hasConditionalOrIndexed(Sync, u, depth + 1))
  }
  return false
}

function collectResolvedErrorMembers(checker, Sync, ty, sigTypeParamNames, depth = 0, out = new Set()) {
  if (!ty) return out
  if (depth > 6) {
    out.add("unknown")
    return out
  }
  const flags = ty.flags ?? 0
  if ((flags & Sync.TypeFlags.Never) !== 0) return out

  if (ty.isUnionType?.()) {
    for (const u of ty.getTypes()) {
      collectResolvedErrorMembers(checker, Sync, u, sigTypeParamNames, depth + 1, out)
    }
    return out
  }

  if (ty.isConditionalType?.() || (flags & Sync.TypeFlags.Conditional) !== 0) {
    const beforeSize = out.size
    const trueTy = ty.getTrueType?.() ?? ty.trueType
    const falseTy = ty.getFalseType?.() ?? ty.falseType
    if (trueTy) collectResolvedErrorMembers(checker, Sync, trueTy, sigTypeParamNames, depth + 1, out)
    if (falseTy) collectResolvedErrorMembers(checker, Sync, falseTy, sigTypeParamNames, depth + 1, out)
    if (out.size === beforeSize) {
      const baseC = checker.getBaseConstraintOfType?.(ty)
      if (baseC && !(baseC.flags & Sync.TypeFlags.Never)) {
        collectResolvedErrorMembers(checker, Sync, baseC, sigTypeParamNames, depth + 1, out)
      }
    }
    return out
  }

  if (ty.isIndexedAccessType?.() || (flags & Sync.TypeFlags.IndexedAccess) !== 0) {
    const baseC = checker.getBaseConstraintOfType?.(ty)
    if (
      baseC &&
      !(baseC.flags & Sync.TypeFlags.Never) &&
      !baseC.isIndexedAccessType?.() &&
      !(baseC.flags & Sync.TypeFlags.IndexedAccess)
    ) {
      collectResolvedErrorMembers(checker, Sync, baseC, sigTypeParamNames, depth + 1, out)
    } else {
      out.add("unknown")
    }
    return out
  }

  if (ty.isTypeParameter?.() || (flags & Sync.TypeFlags.TypeParameter) !== 0) {
    const tpName = typeToStr(checker, Sync, ty).trim()
    if (sigTypeParamNames?.has(tpName)) {
      out.add(tpName)
    } else {
      // Type parameter introduced by `infer` inside a conditional helper (not an enclosing signature type param).
      const c = checker.getConstraintOfTypeParameter?.(ty) ?? checker.getBaseConstraintOfType?.(ty)
      if (c && !(c.flags & (Sync.TypeFlags.Any | Sync.TypeFlags.Unknown | Sync.TypeFlags.Never))) {
        collectResolvedErrorMembers(checker, Sync, c, sigTypeParamNames, depth + 1, out)
      } else {
        out.add("unknown")
      }
    }
    return out
  }

  const s = typeToStr(checker, Sync, ty).trim()
  if (s && s !== "never") out.add(s)
  return out
}

function resolveErrorChannelMeta(checker, Sync, eTy, sigTypeParamNames) {
  if (!eTy || !hasConditionalOrIndexed(Sync, eTy)) return undefined
  const members = [...collectResolvedErrorMembers(checker, Sync, eTy, sigTypeParamNames)]
  const eResolved = members.length > 0 ? members.join(" | ") : "never"
  return {
    eHasConditionalOrIndexed: true,
    eResolved,
  }
}

function classifyTypeShape(checker, Sync, ty, serviceKeys, srcDocs, repoRoot, sigTypeParamNames = undefined, exportName = undefined) {
  const tStr = typeToStr(checker, Sync, ty)

  // B7: Check `~effect/Context/Reference` BEFORE `~effect/Context/Service` (Reference extends Service & Effect).
  if (checker.getPropertyOfType(ty, "~effect/Context/Reference")) {
    const idSym = checker.getPropertyOfType(ty, "Identifier")
    const svcSym = checker.getPropertyOfType(ty, "Service")
    const svcType = svcSym ? checker.getTypeOfSymbol(svcSym) : undefined
    const isValueService = svcType ? isValueServiceType(checker, Sync, svcType) : true
    const methods = svcType && !isValueService ? extractServiceMembers(checker, Sync, svcType, srcDocs, repoRoot) : []
    const svcMeta = svcType ? inspectTypeMeta(checker, Sync, svcType, repoRoot) : undefined
    return {
      kind: "reference",
      typeStr: tStr,
      identifier: idSym ? typeToStr(checker, Sync, checker.getTypeOfSymbol(idSym)) : undefined,
      serviceType: svcType ? typeToStr(checker, Sync, svcType) : undefined,
      isValueService,
      methods,
      ...(svcMeta ? { serviceTypeMeta: svcMeta } : {}),
    }
  }
  if (checker.getPropertyOfType(ty, "~effect/Context/Service")) {
    const idSym = checker.getPropertyOfType(ty, "Identifier")
    const svcSym = checker.getPropertyOfType(ty, "Service")
    const svcType = svcSym ? checker.getTypeOfSymbol(svcSym) : undefined
    const isValueService = svcType ? isValueServiceType(checker, Sync, svcType) : false
    const methods = svcType && !isValueService ? extractServiceMembers(checker, Sync, svcType, srcDocs, repoRoot) : []
    const svcMeta = svcType ? inspectTypeMeta(checker, Sync, svcType, repoRoot) : undefined
    return {
      kind: "service",
      typeStr: tStr,
      identifier: idSym ? typeToStr(checker, Sync, checker.getTypeOfSymbol(idSym)) : undefined,
      serviceType: svcType ? typeToStr(checker, Sync, svcType) : undefined,
      isValueService,
      methods,
      ...(svcMeta ? { serviceTypeMeta: svcMeta } : {}),
    }
  }
  if (checker.getPropertyOfType(ty, "~effect/Effect")) {
    const variance = checker.getPropertyOfType(ty, "~effect/Effect")
    const vt = variance ? checker.getTypeOfSymbol(variance) : undefined
    const args = extractTypeArgsFallback(tStr, "Effect")
    const channels = vt ? readEffectChannels(checker, Sync, vt, repoRoot, sigTypeParamNames) : undefined
    return { kind: "effect", typeStr: tStr, ...(channels ?? args ?? {}) }
  }
  if (checker.getPropertyOfType(ty, "~effect/Stream")) {
    const variance = checker.getPropertyOfType(ty, "~effect/Stream")
    const vt = variance ? checker.getTypeOfSymbol(variance) : undefined
    return { kind: "stream", typeStr: tStr, ...(vt ? readEffectChannels(checker, Sync, vt, repoRoot, sigTypeParamNames) : extractTypeArgsFallback(tStr, "Stream")) }
  }
  if (checker.getPropertyOfType(ty, "~effect/Sink")) {
    const variance = checker.getPropertyOfType(ty, "~effect/Sink")
    const vt = variance ? checker.getTypeOfSymbol(variance) : undefined
    const mSink = /^Sink<([\s\S]+)>$/.exec(tStr)
    const sArgs = mSink ? splitGenericArgs(mSink[1]) : []
    const eTy = vt ? covariantPropType(checker, Sync, vt, "_E") : undefined
    const errRes = resolveErrorChannelMeta(checker, Sync, eTy, sigTypeParamNames)
    return {
      kind: "sink",
      typeStr: tStr,
      a: sArgs[0] ?? "unknown",
      in: sArgs[1] ?? "unknown",
      l: sArgs[2] ?? "never",
      e: (eTy ? typeToStr(checker, Sync, eTy) : undefined) ?? sArgs[3] ?? "never",
      r: sArgs[4] ?? "never",
      ...(errRes ?? {}),
    }
  }
  if (checker.getPropertyOfType(ty, "~effect/Layer")) {
    const variance = checker.getPropertyOfType(ty, "~effect/Layer")
    const vt = variance ? checker.getTypeOfSymbol(variance) : undefined
    const channels = vt ? readLayerChannels(checker, Sync, vt, sigTypeParamNames) : extractLayerArgsFallback(tStr)
    return { kind: "layer", typeStr: tStr, ...channels }
  }
  if (checker.getPropertyOfType(ty, "~effect/Schedule")) {
    return { kind: "schedule", typeStr: tStr }
  }
  if (checker.getPropertyOfType(ty, "~effect/Schema/Schema") || checker.getPropertyOfType(ty, "ast")) {
    const typeProp = checker.getPropertyOfType(ty, "Type")
    const encProp = checker.getPropertyOfType(ty, "Encoded")
    if (typeProp && encProp) {
      return {
        kind: "schema",
        typeStr: tStr,
        decoded: typeToStr(checker, Sync, checker.getTypeOfSymbol(typeProp)),
        encoded: typeToStr(checker, Sync, checker.getTypeOfSymbol(encProp)),
      }
    }
  }
  const sigs = checker.getSignaturesOfType(ty, Sync.SignatureKind.Call)
  if (sigs.length > 0) return { kind: "fn", typeStr: tStr }
  if (exportName && Object.hasOwn(serviceKeys, exportName)) return { kind: "service", typeStr: tStr, isValueService: false, methods: [] }
  return { kind: "value", typeStr: tStr }
}

function covariantPropType(checker, Sync, ty, propName) {
  const sym = checker.getPropertyOfType(ty, propName)
  if (!sym) return undefined
  const pt = checker.getTypeOfSymbol(sym)
  const sigs = checker.getSignaturesOfType(pt, Sync.SignatureKind.Call)
  if (sigs.length === 0) return undefined
  return checker.getReturnTypeOfSignature(sigs[0])
}

function covariantProp(checker, Sync, ty, propName) {
  const rt = covariantPropType(checker, Sync, ty, propName)
  return rt ? typeToStr(checker, Sync, rt) : undefined
}

function contravariantProp(checker, Sync, ty, propName) {
  const sym = checker.getPropertyOfType(ty, propName)
  if (!sym) return undefined
  const pt = checker.getTypeOfSymbol(sym)
  const sigs = checker.getSignaturesOfType(pt, Sync.SignatureKind.Call)
  if (sigs.length === 0) return undefined
  const params = sigs[0].getParameters()
  if (params.length === 0) return undefined
  return typeToStr(checker, Sync, checker.getTypeOfSymbol(params[0]))
}

const NON_PLAIN_RECORD_EFFECT_BRANDS = new Set([
  "~effect/Context/Service",
  "~effect/Context/Reference",
  "~effect/Effect",
  "~effect/Stream",
  "~effect/Sink",
  "~effect/Layer",
  "~effect/Schedule",
  "~effect/Schema/Schema",
  "~effect/Schema/AST",
  "~effect/Channel",
  "~effect/Cause",
  "~effect/Exit",
  "~effect/Duration",
  "~effect/DateTime",
  "~effect/ByteSize",
  "~effect/Redacted",
  "~effect/Context",
  "~effect/Chunk",
  "~effect/HashMap",
  "~effect/HashSet",
  "~effect/Option",
  "~effect/Result",
  "~effect/http/Headers",
  "~effect/Fiber",
  "~effect/Queue",
  "~effect/PubSub",
  "~effect/Pool",
  "~effect/Cache",
  "~effect/ScopedCache",
  "~effect/Deferred",
  "~effect/Ref",
  "~effect/Latch",
  "~effect/Semaphore",
  "~effect/Metric",
  "~effect/Scope",
  "~effect/Config",
  "~effect/Logger",
  "~effect/RequestResolver",
  "~effect/RcMap",
  "~effect/RcRef",
  "~effect/LayerMap",
  "~effect/LayerRef",
  "~effect/FiberHandle",
  "~effect/FiberMap",
  "~effect/FiberSet",
  "~effect/SubscriptionRef",
  "~effect/SynchronizedRef",
  "~effect/TxRef",
  "~effect/TxQueue",
  "~effect/TxPubSub",
  "~effect/TxHashMap",
  "~effect/TxHashSet",
  "~effect/TxChunk",
  "~effect/TxDeferred",
  "~effect/TxPriorityQueue",
  "~effect/TxReentrantLock",
  "~effect/TxSemaphore",
  "~effect/TxSubscriptionRef",
  "~effect/FileSystem",
  "~effect/FileSystem/File",
  "~effect/Path",
])

const BOILERPLATE_DATA_METHODS = new Set([
  "toString",
  "valueOf",
  "hasOwnProperty",
  "toJSON",
  "pipe",
  "toLocaleString",
])

const plainReturnFieldsMemoByChecker = new WeakMap()

function unwrapReturnContainerPayload(checker, Sync, ty, depth = 0) {
  if (!ty || depth > 3) return { ty, wrapper: "none" }
  const nn = checker.getNonNullableType?.(ty) ?? ty
  const optSym = checker.getPropertyOfType(nn, "~effect/Option")
  if (optSym) {
    const aTy = covariantPropType(checker, Sync, checker.getTypeOfSymbol(optSym), "_A")
    if (aTy) {
      const inner = unwrapReturnContainerPayload(checker, Sync, aTy, depth + 1)
      return { ty: inner.ty, wrapper: inner.wrapper === "none" ? "option" : `option_${inner.wrapper}` }
    }
  }
  const resSym = checker.getPropertyOfType(nn, "~effect/Result")
  if (resSym) {
    const aTy = covariantPropType(checker, Sync, checker.getTypeOfSymbol(resSym), "_A")
    if (aTy) {
      const inner = unwrapReturnContainerPayload(checker, Sync, aTy, depth + 1)
      return { ty: inner.ty, wrapper: inner.wrapper === "none" ? "result" : `result_${inner.wrapper}` }
    }
  }
  if (checker.isArrayType?.(nn)) {
    const elem = nn.getNumberIndexType?.()
    if (elem) {
      const inner = unwrapReturnContainerPayload(checker, Sync, elem, depth + 1)
      return { ty: inner.ty, wrapper: inner.wrapper === "none" ? "array" : `array_${inner.wrapper}` }
    }
  }
  return { ty: nn, wrapper: "none" }
}

// Phase 11A.2: Extract `returnFields` for concrete non-union, non-service plain-data-record return types
// (0 domain methods, 0 call/construct signatures, 0 Effect/Stream/Sink/Layer props, 1..20 public data props).
function extractPlainReturnFields(checker, Sync, ty, repoRoot) {
  if (!ty) return undefined
  const { ty: payload, wrapper } = unwrapReturnContainerPayload(checker, Sync, ty)
  if (!payload) return undefined

  let cache = plainReturnFieldsMemoByChecker.get(checker)
  if (!cache) {
    cache = new Map()
    plainReturnFieldsMemoByChecker.set(checker, cache)
  }
  const cacheKey = payload.id !== undefined ? `${payload.id}::${wrapper}` : undefined
  if (cacheKey !== undefined && cache.has(cacheKey)) return cache.get(cacheKey)
  const finish = (res) => {
    if (cacheKey !== undefined) cache.set(cacheKey, res)
    return res
  }

  const flags = payload.flags ?? 0
  if (payload.isUnionType?.() || (flags & Sync.TypeFlags.Union) !== 0) return finish(undefined)

  const NON_RECORD_FLAGS =
    Sync.TypeFlags.Any |
    Sync.TypeFlags.Unknown |
    Sync.TypeFlags.Void |
    Sync.TypeFlags.Null |
    Sync.TypeFlags.Undefined |
    Sync.TypeFlags.Never |
    Sync.TypeFlags.NonPrimitive |
    Sync.TypeFlags.String |
    Sync.TypeFlags.Number |
    Sync.TypeFlags.BigInt |
    Sync.TypeFlags.StringLiteral |
    Sync.TypeFlags.NumberLiteral |
    Sync.TypeFlags.BigIntLiteral |
    Sync.TypeFlags.BooleanLiteral |
    Sync.TypeFlags.ESSymbol |
    Sync.TypeFlags.UniqueESSymbol |
    Sync.TypeFlags.TemplateLiteral |
    Sync.TypeFlags.StringMapping |
    Sync.TypeFlags.EnumLiteral
  if ((flags & NON_RECORD_FLAGS) !== 0) return finish(undefined)
  if (payload.isTypeParameter?.() || (flags & Sync.TypeFlags.TypeParameter) !== 0) return finish(undefined)
  if (
    payload.isConditionalType?.() ||
    payload.isIndexedAccessType?.() ||
    (flags & (Sync.TypeFlags.Conditional | Sync.TypeFlags.IndexedAccess | Sync.TypeFlags.Index)) !== 0
  ) {
    return finish(undefined)
  }
  if (checker.isArrayType?.(payload) || checker.isTupleType?.(payload) || payload.isTupleType?.()) {
    return finish(undefined)
  }
  if (checker.getSignaturesOfType(payload, Sync.SignatureKind.Call).length > 0) return finish(undefined)
  if (checker.getSignaturesOfType(payload, Sync.SignatureKind.Construct).length > 0) return finish(undefined)

  const sym = payload.getSymbol?.() ?? payload.symbol
  const alias = payload.getAliasSymbol?.() ?? payload.aliasSymbol
  if (sym && NON_JSON_BUILTINS.has(sym.name)) return finish(undefined)
  if (alias && NON_JSON_BUILTINS.has(alias.name)) return finish(undefined)

  const props = checker.getPropertiesOfType(payload)
  if (!props || props.length === 0) return finish(undefined)
  for (const p of props) {
    if (NON_PLAIN_RECORD_EFFECT_BRANDS.has(p.name)) return finish(undefined)
    if (p.name === "charCodeAt" || p.name === "toFixed" || p.name === "toReversed" || p.name === "then") {
      return finish(undefined)
    }
  }

  const publicProps = props.filter(
    (p) =>
      !p.name.startsWith("~") &&
      !p.name.startsWith("__@") &&
      !p.name.startsWith("__#") &&
      !p.name.includes("TypeId") &&
      !BOILERPLATE_DATA_METHODS.has(p.name),
  )
  if (publicProps.length === 0 || publicProps.length > RETURN_FIELDS_CAP) return finish(undefined)

  const fields = []
  for (const p of publicProps) {
    if ((p.flags & Sync.SymbolFlags.Method) !== 0) return finish(undefined)
    const pt = checker.getTypeOfSymbol(p)
    const nnPt = checker.getNonNullableType?.(pt) ?? pt
    if (checker.getSignaturesOfType(nnPt, Sync.SignatureKind.Call).length > 0) return finish(undefined)
    if (
      nnPt.isUnionType?.() &&
      nnPt.getTypes().some((u) => checker.getSignaturesOfType(u, Sync.SignatureKind.Call).length > 0)
    ) {
      return finish(undefined)
    }
    if (
      checker.getPropertyOfType(nnPt, "~effect/Effect") ||
      checker.getPropertyOfType(nnPt, "~effect/Stream") ||
      checker.getPropertyOfType(nnPt, "~effect/Sink") ||
      checker.getPropertyOfType(nnPt, "~effect/Layer")
    ) {
      return finish(undefined)
    }
    const ptStr = typeToStr(checker, Sync, pt)
    const optional = Boolean(p.flags & Sync.SymbolFlags.Optional) || /\|\s*undefined\b/.test(ptStr)
    const meta = inspectTypeMeta(checker, Sync, pt, repoRoot)
    fields.push({
      name: p.name,
      optional,
      typeStr: ptStr,
      ...meta,
    })
  }

  if (fields.length === 0) return finish(undefined)
  const ownerMeta = inspectTypeMeta(checker, Sync, payload, repoRoot)
  return finish({
    returnFields: fields,
    returnFieldsMeta: {
      wrapper,
      ...(ownerMeta.typeDeclName ? { typeDeclName: ownerMeta.typeDeclName } : {}),
      ...(ownerMeta.typeDeclModule ? { typeDeclModule: ownerMeta.typeDeclModule } : {}),
    },
  })
}

function readEffectChannels(checker, Sync, vt, repoRoot, sigTypeParamNames = undefined) {
  const aTy = covariantPropType(checker, Sync, vt, "_A")
  const eTy = covariantPropType(checker, Sync, vt, "_E")
  const a = aTy ? typeToStr(checker, Sync, aTy) : undefined
  const e = eTy ? typeToStr(checker, Sync, eTy) : undefined
  const r = covariantProp(checker, Sync, vt, "_R")
  if (a === undefined && e === undefined && r === undefined) return undefined
  const aMeta = aTy ? inspectTypeMeta(checker, Sync, aTy, repoRoot) : undefined
  const aPlain = aTy ? extractPlainReturnFields(checker, Sync, aTy, repoRoot) : undefined
  const errRes = resolveErrorChannelMeta(checker, Sync, eTy, sigTypeParamNames)
  return {
    a: a ?? "unknown",
    e: e ?? "never",
    r: r ?? "never",
    ...(errRes ?? {}),
    ...(aMeta?.nullable ? { aNullable: true } : {}),
    ...(aMeta?.typeAliasName ? { aTypeAliasName: aMeta.typeAliasName } : {}),
    ...(aMeta?.typeAliasModule ? { aTypeAliasModule: aMeta.typeAliasModule } : {}),
    ...(aMeta?.typeDeclName ? { aTypeDeclName: aMeta.typeDeclName } : {}),
    ...(aMeta?.typeDeclModule ? { aTypeDeclModule: aMeta.typeDeclModule } : {}),
    ...(aMeta?.stringLiteralMembers ? { aStringLiteralMembers: aMeta.stringLiteralMembers } : {}),
    ...(aPlain?.returnFields ? { aReturnFields: aPlain.returnFields, aReturnFieldsMeta: aPlain.returnFieldsMeta } : {}),
  }
}

function readLayerChannels(checker, Sync, vt, sigTypeParamNames = undefined) {
  const rOut = contravariantProp(checker, Sync, vt, "_ROut")
  const eTy = covariantPropType(checker, Sync, vt, "_E")
  const e = eTy ? typeToStr(checker, Sync, eTy) : undefined
  const rIn = covariantProp(checker, Sync, vt, "_RIn")
  const errRes = resolveErrorChannelMeta(checker, Sync, eTy, sigTypeParamNames)
  return { rOut: rOut ?? "never", e: e ?? "never", rIn: rIn ?? "never", ...(errRes ?? {}) }
}

function splitGenericArgs(inner) {
  const out = []
  let depth = 0
  let cur = ""
  for (const ch of inner) {
    if ("(<[{".includes(ch)) depth++
    else if (")>]}".includes(ch)) depth--
    if (ch === "," && depth === 0) {
      out.push(cur.trim())
      cur = ""
    } else cur += ch
  }
  if (cur.trim()) out.push(cur.trim())
  return out
}

function extractTypeArgsFallback(tStr, prefix) {
  const m = new RegExp(`^${prefix}<([\\s\\S]+)>$`).exec(tStr)
  if (!m) return undefined
  const args = splitGenericArgs(m[1])
  return { a: args[0] ?? "unknown", e: args[1] ?? "never", r: args[2] ?? "never" }
}

function extractLayerArgsFallback(tStr) {
  const m = /^Layer<([\s\S]+)>$/.exec(tStr)
  if (!m) return { rOut: "never", e: "never", rIn: "never" }
  const args = splitGenericArgs(m[1])
  return { rOut: args[0] ?? "never", e: args[1] ?? "never", rIn: args[2] ?? "never" }
}

function collapseWs(s) {
  return String(s ?? "").replace(/\s+/g, " ").trim()
}

function clipDocType(s, maxLen = 280) {
  const c = collapseWs(s)
  return c.length <= maxLen ? c : `${c.slice(0, maxLen - 1)}…`
}

function formatTsSig(name, sigInfo) {
  const tp = sigInfo.typeParams?.length
    ? `<${sigInfo.typeParams.map((t) => clipDocType(t, 200)).join(", ")}>`
    : ""
  const ps = (sigInfo.params ?? [])
    .map((p) => `${p.isRest ? "..." : ""}${p.name}${p.optional && !p.isRest ? "?" : ""}: ${clipDocType(p.typeStr, 240)}`)
    .join(", ")
  const rs = sigInfo.returnShape
  let retStr
  if (rs?.kind === "effect") {
    retStr = `Effect<${clipDocType(rs.a, 240)}, ${collapseWs(rs.e)}, ${collapseWs(rs.r)}>`
  } else if (rs?.kind === "stream") {
    retStr = `Stream<${clipDocType(rs.a, 240)}, ${collapseWs(rs.e)}, ${collapseWs(rs.r)}>`
  } else if (rs?.kind === "sink") {
    retStr = `Sink<${clipDocType(rs.a, 180)}, ${clipDocType(rs.in, 180)}, ${clipDocType(rs.l, 120)}, ${collapseWs(rs.e)}, ${collapseWs(rs.r)}>`
  } else if (rs?.kind === "layer") {
    retStr = `Layer<${clipDocType(rs.rOut, 240)}, ${collapseWs(rs.e)}, ${collapseWs(rs.rIn)}>`
  } else {
    retStr = clipDocType(sigInfo.returnType, 320)
  }
  return `${name}${tp}(${ps}): ${retStr}`
}

function extractServiceMembers(checker, Sync, svcType, srcDocs, repoRoot) {
  const out = []
  const props = checker.getPropertiesOfType(svcType)
  for (const p of props) {
    if (p.name.startsWith("~") || p.name.startsWith("__@") || p.name.startsWith("__#")) continue
    const pt = checker.getTypeOfSymbol(p)
    const sigs = checker.getSignaturesOfType(pt, Sync.SignatureKind.Call)
    const doc = formatDoc(p.getDocumentationComment(checker))
    const meta = srcDocs?.memberDocs?.get(p.name)
    if (sigs.length > 0) {
      const picked = pickDataFirstSignature(checker, Sync, sigs)
      const sigInfo = serializeSignature(checker, Sync, picked.sig, repoRoot)
      out.push({
        name: p.name,
        kind: "method",
        overloadCount: picked.overloadCount,
        dataFirstOverloadCount: picked.dataFirstOverloadCount,
        doc: meta?.doc || doc,
        docBody: meta?.docBody ?? [],
        since: meta?.since,
        category: meta?.category,
        stability: meta?.stability,
        sourceLine: meta?.sourceLine,
        tsSig: formatTsSig(p.name, sigInfo),
        ...sigInfo,
      })
    } else {
      const typeStr = typeToStr(checker, Sync, pt)
      const propMeta = inspectTypeMeta(checker, Sync, pt, repoRoot)
      out.push({
        name: p.name,
        kind: "property",
        doc: meta?.doc || doc,
        docBody: meta?.docBody ?? [],
        since: meta?.since,
        category: meta?.category,
        stability: meta?.stability,
        sourceLine: meta?.sourceLine,
        tsSig: `${p.name}: ${clipDocType(typeStr, 280)}`,
        typeStr,
        ...propMeta,
        retShape: classifyTypeShape(checker, Sync, pt, {}, undefined, repoRoot),
      })
    }
  }
  out.sort((a, b) => (a.sourceLine ?? 999999) - (b.sourceLine ?? 999999))
  return out
}

function isParamOptional(checker, Sync, p) {
  if (Boolean(p.flags & Sync.SymbolFlags.Optional)) return true
  const pt = checker.getTypeOfSymbol(p)
  return Boolean(pt.flags & Sync.TypeFlags.Undefined) || (pt.isUnionType?.() && pt.getTypes().some((u) => Boolean(u.flags & Sync.TypeFlags.Undefined)))
}

function pickDataFirstSignature(checker, Sync, sigs) {
  if (sigs.length === 1) {
    const rt = checker.getReturnTypeOfSignature(sigs[0])
    const isDataFirst = checker.getSignaturesOfType(rt, Sync.SignatureKind.Call).length === 0
    return { sig: sigs[0], overloadCount: 1, dataFirstOverloadCount: isDataFirst ? 1 : 0 }
  }
  // Collect all non-curried data-first overloads (skipping Effect's leading data-last `(opt) => (self) => ...`).
  const dataFirst = sigs.filter((sg) => {
    const rt = checker.getReturnTypeOfSignature(sg)
    return checker.getSignaturesOfType(rt, Sync.SignatureKind.Call).length === 0
  })

  if (dataFirst.length > 0) {
    const selfFirst = dataFirst.filter((sg) => sg.getParameters()[0]?.name === "self")
    const pool = selfFirst.length > 0 ? selfFirst : dataFirst
    let best = pool[0]
    let bestParams = best.getParameters()
    for (let i = 1; i < pool.length; i++) {
      const cand = pool[i]
      const candParams = cand.getParameters()
      // Prefer a wider overload whose leading params match `best` and extra trailing params are all optional (e.g. options bag).
      if (candParams.length > bestParams.length) {
        const prefixMatches = bestParams.every((bp, idx) => candParams[idx].name === bp.name)
        const extrasOptional = candParams.slice(bestParams.length).every((ep) => isParamOptional(checker, Sync, ep))
        if (prefixMatches && extrasOptional) {
          best = cand
          bestParams = candParams
        }
      }
    }
    return { sig: best, overloadCount: sigs.length, dataFirstOverloadCount: dataFirst.length }
  }

  // All overloads return a callable function: prefer `self`-first if present, else most parameters.
  const selfFirstAll = sigs.filter((sg) => sg.getParameters()[0]?.name === "self")
  const fallbackPool = selfFirstAll.length > 0 ? selfFirstAll : sigs
  const best = fallbackPool.reduce((b, s) => (s.getParameters().length >= b.getParameters().length ? s : b), fallbackPool[0])
  return { sig: best, overloadCount: sigs.length, dataFirstOverloadCount: 0 }
}

const NON_OPTIONS_RE = /^(?:string|number|boolean|bigint|symbol|any|unknown|void|never|object|undefined|null|Date|RegExp|URL|Error|Promise|Uint8Array|Iterable|Array|ReadonlyArray|ReadonlyRecord|Record|Map|Set|Chunk|Effect|Stream|Layer|Sink|Schedule|Option|Result|Redacted|Schema|Duration|Context)\b/

function unwrapOuterParens(s) {
  let out = s.trim()
  while (out.startsWith("(") && out.endsWith(")")) {
    let depth = 0
    let wrapped = true
    for (let i = 0; i < out.length - 1; i++) {
      if (out[i] === "(") depth++
      else if (out[i] === ")") depth--
      if (depth === 0) {
        wrapped = false
        break
      }
    }
    if (!wrapped) break
    out = out.slice(1, -1).trim()
  }
  return out
}

// Phase 11A.3 Layer 1: Serialize simple, single-signature, non-generic callback option fields
// (e.g. `() => void`, `(x: string) => string`, `(x: T) => void`, `(x: T) => boolean`, `(f: () => void) => () => void`).
// Skips generic, overloaded, rest-arg, explicit-`this`, or complex higher-order CPS callbacks cleanly.
function serializeCallbackOptionField(checker, Sync, nnPt, ptStr, repoRoot) {
  if (/\(\s*this\s*:/.test(ptStr)) return undefined
  const callSigs = checker.getSignaturesOfType(nnPt, Sync.SignatureKind.Call)
  if (callSigs.length !== 1) return undefined
  const sig = callSigs[0]
  if (sig.getThisParameter?.()) return undefined
  if ((sig.getTypeParameters()?.length ?? 0) > 0) return undefined
  const hasRest = typeof sig.hasRestParameter === "function" ? sig.hasRestParameter() : Boolean(sig.hasRestParameter)
  if (hasRest) return undefined
  const rawParams = sig.getParameters()
  if (rawParams.length > 3) return undefined
  if (rawParams[0]?.name === "this") return undefined

  const isZeroArgVoidThunk = (ty) => {
    const innerSigs = checker.getSignaturesOfType(ty, Sync.SignatureKind.Call)
    if (innerSigs.length !== 1) return false
    const isig = innerSigs[0]
    if ((isig.getTypeParameters()?.length ?? 0) > 0 || isig.getParameters().length > 0) return false
    const iret = checker.getReturnTypeOfSignature(isig)
    return Boolean((iret.flags ?? 0) & (Sync.TypeFlags.Void | Sync.TypeFlags.Undefined))
  }

  const cbParams = []
  for (const cp of rawParams) {
    const cpTy = checker.getTypeOfSymbol(cp)
    const cpStr = typeToStr(checker, Sync, cpTy)
    const nnCp = checker.getNonNullableType?.(cpTy) ?? cpTy
    const cpHasCall = checker.getSignaturesOfType(nnCp, Sync.SignatureKind.Call).length > 0
    if (cpHasCall) {
      if (!isZeroArgVoidThunk(nnCp)) return undefined
    } else if (cpStr.includes("=>")) {
      return undefined
    }
    const cpOpt = Boolean(cp.flags & Sync.SymbolFlags.Optional) || /\|\s*undefined\b/.test(cpStr)
    cbParams.push({
      name: cp.name,
      optional: cpOpt,
      typeStr: cpStr,
      ...inspectTypeMeta(checker, Sync, cpTy, repoRoot),
    })
  }

  const cbRetTy = checker.getReturnTypeOfSignature(sig)
  const cbRetStr = typeToStr(checker, Sync, cbRetTy)
  const nnRet = checker.getNonNullableType?.(cbRetTy) ?? cbRetTy
  const retHasCall = checker.getSignaturesOfType(nnRet, Sync.SignatureKind.Call).length > 0
  if (retHasCall) {
    if (!isZeroArgVoidThunk(nnRet)) return undefined
  } else if (cbRetStr.includes("=>")) {
    return undefined
  }

  const cbRetMeta = inspectTypeMeta(checker, Sync, cbRetTy, repoRoot)
  const cbRetShape = classifyTypeShape(checker, Sync, cbRetTy, {}, undefined, repoRoot)
  return {
    isCallback: true,
    cbArity: cbParams.length,
    cbParams,
    cbReturn: {
      typeStr: cbRetStr,
      ...cbRetMeta,
      returnShape: cbRetShape,
    },
  }
}

function serializeOptionFields(checker, Sync, optType, repoRoot, jsonMemo = undefined) {
  // B9: allow `nonUndef.length >= 1` when stripping `undefined` / `null` (don't reject union option bags).
  // Also allow `boolean | { ... }` event-listener style option bags by extracting the object branch.
  const nonUndef = splitUnionTop(typeToStr(checker, Sync, optType)).filter((x) => x !== "undefined" && x !== "null")
  if (nonUndef.length === 0) return { optionFields: undefined, skippedLargeOptions: undefined }
  let objTy = checker.getNonNullableType?.(optType) ?? optType
  const nonBoolParts = nonUndef.filter((p) => unwrapOuterParens(p) !== "boolean")
  const hasBooleanBranch = nonBoolParts.length < nonUndef.length
  const partsToCheck = hasBooleanBranch && nonBoolParts.length === 1 ? nonBoolParts : nonUndef
  for (const part of partsToCheck) {
    const targetStr = unwrapOuterParens(part)
    if (!targetStr.startsWith("{")) {
      if (
        targetStr.includes("=>") ||
        targetStr.startsWith("\"") ||
        targetStr.startsWith("'") ||
        /^-?\d+(?:\.\d+)?$/.test(targetStr) ||
        targetStr === "true" ||
        targetStr === "false" ||
        NON_OPTIONS_RE.test(targetStr)
      ) {
        return { optionFields: undefined, skippedLargeOptions: undefined }
      }
    }
  }
  if (Boolean(objTy.flags & Sync.TypeFlags.Union) && Array.isArray(objTy.types)) {
    const objBranches = objTy.types.filter((mt) => {
      const s = unwrapOuterParens(typeToStr(checker, Sync, mt))
      return s !== "undefined" && s !== "null" && !(hasBooleanBranch && (s === "boolean" || s === "true" || s === "false"))
    })
    if (objBranches.length > 1) {
      return { optionFields: undefined, skippedLargeOptions: undefined }
    }
    if (objBranches.length === 1) objTy = objBranches[0]
  }
  if (checker.isArrayType?.(objTy) || checker.isTupleType?.(objTy)) {
    return { optionFields: undefined, skippedLargeOptions: undefined }
  }
  if (
    checker.getSignaturesOfType(objTy, Sync.SignatureKind.Call).length > 0 ||
    checker.getSignaturesOfType(objTy, Sync.SignatureKind.Construct).length > 0
  ) {
    return { optionFields: undefined, skippedLargeOptions: undefined }
  }
  const objSym = objTy.getSymbol?.() ?? objTy.symbol
  if (Boolean(objSym?.flags & Sync.SymbolFlags.Class)) {
    return { optionFields: undefined, skippedLargeOptions: undefined }
  }
  const props = checker.getPropertiesOfType(objTy)
  if (!props || props.length === 0) return { optionFields: undefined, skippedLargeOptions: undefined }
  if (
    props.some(
      (pr) =>
        pr.name.startsWith("~effect/") ||
        pr.name.startsWith("~@effect/") ||
        pr.name === "toString" ||
        pr.name === "then" ||
        pr.name === "getTime" ||
        pr.name === "charCodeAt" ||
        pr.name === "toReversed" ||
        pr.name === "toFixed",
    )
  ) {
    return { optionFields: undefined, skippedLargeOptions: undefined }
  }
  const nonInternalProps = props.filter((pr) => !pr.name.startsWith("~"))
  if (nonInternalProps.length === 0) return { optionFields: undefined, skippedLargeOptions: undefined }
  const hasRequiredProp = nonInternalProps.some((pr) => {
    const pt = checker.getTypeOfSymbol(pr)
    const isOpt =
      Boolean(pr.flags & Sync.SymbolFlags.Optional) ||
      isUnionIncludingUndefined(Sync, pt) ||
      isUnionIncludingUndefined(Sync, checker.getBaseConstraintOfType?.(pt))
    return !isOpt
  })
  const maxProps = OPTION_FIELDS_CAP
  if (nonInternalProps.length > maxProps) {
    return {
      optionFields: undefined,
      skippedLargeOptions: hasRequiredProp
        ? undefined
        : {
            propCount: nonInternalProps.length,
            fieldNames: nonInternalProps.map((pr) => pr.name),
          },
    }
  }
  const fields = []
  for (const pr of nonInternalProps) {
    const pt = checker.getTypeOfSymbol(pr)
    const isOpt =
      Boolean(pr.flags & Sync.SymbolFlags.Optional) ||
      isUnionIncludingUndefined(Sync, pt) ||
      isUnionIncludingUndefined(Sync, checker.getBaseConstraintOfType?.(pt))
    const ptStr = typeToStr(checker, Sync, pt)
    const nnPt = checker.getNonNullableType?.(pt) ?? pt
    const hasCallSig = checker.getSignaturesOfType(nnPt, Sync.SignatureKind.Call).length > 0
    if (hasCallSig || ptStr.includes("=>")) {
      const cbMeta = hasCallSig ? serializeCallbackOptionField(checker, Sync, nnPt, ptStr, repoRoot) : undefined
      if (!cbMeta) {
        if (!isOpt) return { optionFields: undefined, skippedLargeOptions: undefined }
        continue
      }
      const meta = inspectTypeMeta(checker, Sync, pt, repoRoot)
      fields.push({
        name: pr.name,
        optional: isOpt,
        typeStr: ptStr,
        ...meta,
        ...cbMeta,
        isJsonObject: false,
        jsonRejectReason: "has-call-sig",
      })
      continue
    }
    const meta = inspectTypeMeta(checker, Sync, pt, repoRoot)
    const jsonCheck = isJsonObjectType(checker, Sync, nnPt, 0, new Set(), jsonMemo)
    fields.push({
      name: pr.name,
      optional: isOpt,
      typeStr: ptStr,
      ...meta,
      isJsonObject: jsonCheck.ok,
      ...(!jsonCheck.ok && jsonCheck.reason ? { jsonRejectReason: jsonCheck.reason } : {}),
    })
  }
  return { optionFields: fields.length > 0 ? fields : undefined, skippedLargeOptions: undefined }
}

const NON_JSON_BUILTINS = new Set([
  "Uint8Array",
  "Int8Array",
  "Uint16Array",
  "Int16Array",
  "Uint32Array",
  "Int32Array",
  "Float32Array",
  "Float64Array",
  "BigInt64Array",
  "BigUint64Array",
  "Uint8ClampedArray",
  "ArrayBuffer",
  "SharedArrayBuffer",
  "DataView",
  "Buffer",
  "FormData",
  "Blob",
  "File",
  "Headers",
  "Request",
  "Response",
  "ReadableStream",
  "WritableStream",
  "TransformStream",
  "Stream",
  "Date",
  "RegExp",
  "Map",
  "ReadonlyMap",
  "WeakMap",
  "Set",
  "ReadonlySet",
  "WeakSet",
  "Promise",
  "PromiseLike",
  "URL",
  "URLSearchParams",
  "Error",
  "Function",
  "Symbol",
  "AbortSignal",
  "AbortController",
  "EventTarget",
  "WebSocket",
  "CryptoKey",
  "CryptoKeyPair",
  "SubtleCrypto",
  "Crypto",
  "MessagePort",
  "MessageChannel",
  "BroadcastChannel",
  "Worker",
  "SharedWorker",
  "TextEncoder",
  "TextDecoder",
  "Object",
])

const PROTO_REJECT_PROPS = new Set([
  "pipe",
  "then",
  "toString",
  "valueOf",
  "hasOwnProperty",
  "charCodeAt",
  "toFixed",
  "toReversed",
])

function isUnionIncludingUndefined(Sync, ty) {
  if (!ty) return false
  if ((ty.flags & Sync.TypeFlags.Undefined) !== 0) return true
  if (ty.isUnionType?.()) {
    return ty.getTypes().some((u) => (u.flags & Sync.TypeFlags.Undefined) !== 0)
  }
  return false
}

// M2: Recursive TypeChecker-backed predicate verifying whether `ty` is a JSON-constructible plain object.
// Uses atomic TypeFlags only (never composite `*Like` or `Boolean` flags that include the `Union` bit).
function isJsonValueType(checker, Sync, ty, depth = 0, seen = new Set(), looseUnion = false) {
  if (!ty) return { ok: false, reason: "missing-type" }
  if (depth > 10) return { ok: true }
  const id = ty.id
  if (id !== undefined && seen.has(id)) return { ok: true }
  const flags = ty.flags ?? 0

  if (ty.isUnionType?.()) {
    const members = ty.getTypes().filter((u) => (u.flags & (Sync.TypeFlags.Undefined | Sync.TypeFlags.Never)) === 0)
    if (members.length === 0) return { ok: false, reason: "empty-union" }
    if (looseUnion) {
      for (const u of members) {
        if (isJsonValueType(checker, Sync, u, depth + 1, seen, true).ok) return { ok: true }
      }
      return { ok: false, reason: "union-no-json-member" }
    }
    for (const u of members) {
      const r = isJsonValueType(checker, Sync, u, depth + 1, seen, false)
      if (!r.ok) return r
    }
    return { ok: true }
  }

  const JSON_ATOMIC_PRIMS =
    Sync.TypeFlags.String |
    Sync.TypeFlags.Number |
    Sync.TypeFlags.StringLiteral |
    Sync.TypeFlags.NumberLiteral |
    Sync.TypeFlags.BooleanLiteral |
    Sync.TypeFlags.Null |
    Sync.TypeFlags.Undefined |
    Sync.TypeFlags.Never |
    Sync.TypeFlags.TemplateLiteral |
    Sync.TypeFlags.StringMapping |
    Sync.TypeFlags.EnumLiteral
  if ((flags & JSON_ATOMIC_PRIMS) !== 0) return { ok: true }

  const NON_JSON_ATOMIC_PRIMS =
    Sync.TypeFlags.Any |
    Sync.TypeFlags.Unknown |
    Sync.TypeFlags.Void |
    Sync.TypeFlags.BigInt |
    Sync.TypeFlags.BigIntLiteral |
    Sync.TypeFlags.ESSymbol |
    Sync.TypeFlags.UniqueESSymbol |
    Sync.TypeFlags.NonPrimitive
  if ((flags & NON_JSON_ATOMIC_PRIMS) !== 0) {
    return { ok: false, reason: `non-json-prim:${typeToStr(checker, Sync, ty).slice(0, 40)}` }
  }

  if (ty.isTypeParameter?.() || (flags & Sync.TypeFlags.TypeParameter) !== 0) {
    return { ok: false, reason: `type-param:${typeToStr(checker, Sync, ty).slice(0, 40)}` }
  }
  if (
    ty.isConditionalType?.() ||
    ty.isIndexedAccessType?.() ||
    (flags & (Sync.TypeFlags.Conditional | Sync.TypeFlags.IndexedAccess | Sync.TypeFlags.Index)) !== 0
  ) {
    return { ok: false, reason: `complex-type:${typeToStr(checker, Sync, ty).slice(0, 40)}` }
  }

  if (ty.isIntersectionType?.() || (flags & Sync.TypeFlags.Intersection) !== 0) {
    const members = ty.getTypes?.() ?? []
    const JSON_PRIM_BRAND_BITS =
      Sync.TypeFlags.String |
      Sync.TypeFlags.Number |
      Sync.TypeFlags.StringLiteral |
      Sync.TypeFlags.NumberLiteral |
      Sync.TypeFlags.BooleanLiteral
    const hasPrim = members.some((m) => !m.isUnionType?.() && (m.flags & JSON_PRIM_BRAND_BITS) !== 0)
    if (hasPrim) {
      const nonPrim = members.filter((m) => m.isUnionType?.() || (m.flags & JSON_PRIM_BRAND_BITS) === 0)
      const allEmptyOrBrand = nonPrim.every((m) =>
        checker.getPropertiesOfType(m).every((p) => p.name.startsWith("~") || p.name.startsWith("__@")),
      )
      if (allEmptyOrBrand) return { ok: true }
    }
    return isJsonObjectType(checker, Sync, ty, depth + 1, seen)
  }

  const valSym = ty.getSymbol?.() ?? ty.symbol
  if (
    checker.isArrayType?.(ty) ||
    checker.isTupleType?.(ty) ||
    ty.isTupleType?.() ||
    valSym?.name === "JsonArray" ||
    valSym?.name === "MutableJsonArray"
  ) {
    const nextSeen = new Set(seen)
    if (id !== undefined) nextSeen.add(id)
    if (checker.isTupleType?.(ty) || ty.isTupleType?.()) {
      const targs = checker.getTypeArguments?.(ty) ?? []
      for (const a of targs) {
        const r = isJsonValueType(checker, Sync, a, depth + 1, nextSeen, false)
        if (!r.ok) return r
      }
      return { ok: true }
    }
    const elemTy = ty.getNumberIndexType?.() ?? checker.getTypeArguments?.(ty)?.[0]
    if (!elemTy) return { ok: false, reason: "unknown-array-elem" }
    return isJsonValueType(checker, Sync, elemTy, depth + 1, nextSeen, false)
  }

  return isJsonObjectType(checker, Sync, ty, depth + 1, seen)
}

const jsonObjMemoByChecker = new WeakMap()

function isJsonObjectType(checker, Sync, ty, depth = 0, seen = new Set(), memo = undefined) {
  if (!ty) return { ok: false, reason: "missing-type" }
  if (depth > 10) return { ok: true }
  const id = ty.id
  if (id !== undefined && seen.has(id)) return { ok: true }
  let cache = memo
  if (!cache && depth === 0) {
    cache = jsonObjMemoByChecker.get(checker)
    if (!cache) {
      cache = new Map()
      jsonObjMemoByChecker.set(checker, cache)
    }
  }
  if (depth === 0 && id !== undefined && cache?.has(id)) return cache.get(id)

  const finish = (res) => {
    if (depth === 0 && id !== undefined && cache) cache.set(id, res)
    return res
  }

  const flags = ty.flags ?? 0
  if (ty.isUnionType?.()) {
    const members = ty
      .getTypes()
      .filter((u) => (u.flags & (Sync.TypeFlags.Undefined | Sync.TypeFlags.Null | Sync.TypeFlags.Never)) === 0)
    if (members.length === 0) return finish({ ok: false, reason: "empty-union" })
    for (const u of members) {
      const r = isJsonObjectType(checker, Sync, u, depth + 1, seen)
      if (!r.ok) return finish(r)
    }
    return finish({ ok: true })
  }

  const ALL_ATOMIC_NON_OBJ =
    Sync.TypeFlags.Any |
    Sync.TypeFlags.Unknown |
    Sync.TypeFlags.Void |
    Sync.TypeFlags.Null |
    Sync.TypeFlags.Undefined |
    Sync.TypeFlags.Never |
    Sync.TypeFlags.NonPrimitive |
    Sync.TypeFlags.String |
    Sync.TypeFlags.Number |
    Sync.TypeFlags.BigInt |
    Sync.TypeFlags.StringLiteral |
    Sync.TypeFlags.NumberLiteral |
    Sync.TypeFlags.BigIntLiteral |
    Sync.TypeFlags.BooleanLiteral |
    Sync.TypeFlags.ESSymbol |
    Sync.TypeFlags.UniqueESSymbol |
    Sync.TypeFlags.TemplateLiteral |
    Sync.TypeFlags.StringMapping |
    Sync.TypeFlags.EnumLiteral
  if ((flags & ALL_ATOMIC_NON_OBJ) !== 0) {
    return finish({ ok: false, reason: `not-object:${typeToStr(checker, Sync, ty).slice(0, 40)}` })
  }

  if (ty.isTypeParameter?.() || (flags & Sync.TypeFlags.TypeParameter) !== 0) {
    return finish({ ok: false, reason: `type-param:${typeToStr(checker, Sync, ty).slice(0, 40)}` })
  }
  if (
    ty.isConditionalType?.() ||
    ty.isIndexedAccessType?.() ||
    (flags & (Sync.TypeFlags.Conditional | Sync.TypeFlags.IndexedAccess | Sync.TypeFlags.Index)) !== 0
  ) {
    return finish({ ok: false, reason: `complex-type:${typeToStr(checker, Sync, ty).slice(0, 40)}` })
  }

  if (ty.isIntersectionType?.() || (flags & Sync.TypeFlags.Intersection) !== 0) {
    const members = ty.getTypes?.() ?? []
    for (const m of members) {
      if (m.isTypeParameter?.() || (m.flags & Sync.TypeFlags.TypeParameter) !== 0) {
        return finish({ ok: false, reason: `intersection-type-param:${typeToStr(checker, Sync, m).slice(0, 40)}` })
      }
      if (
        m.isConditionalType?.() ||
        m.isIndexedAccessType?.() ||
        (m.flags & (Sync.TypeFlags.Conditional | Sync.TypeFlags.IndexedAccess)) !== 0
      ) {
        return finish({ ok: false, reason: "intersection-complex" })
      }
    }
  }

  const valSym = ty.getSymbol?.() ?? ty.symbol
  if (
    checker.isArrayType?.(ty) ||
    checker.isTupleType?.(ty) ||
    ty.isTupleType?.() ||
    valSym?.name === "JsonArray" ||
    valSym?.name === "MutableJsonArray"
  ) {
    return finish({ ok: false, reason: "is-array-not-object" })
  }
  if (checker.getSignaturesOfType(ty, Sync.SignatureKind.Call).length > 0) {
    return finish({ ok: false, reason: "has-call-sig" })
  }
  if (checker.getSignaturesOfType(ty, Sync.SignatureKind.Construct).length > 0) {
    return finish({ ok: false, reason: "has-construct-sig" })
  }

  const sym = ty.getSymbol?.() ?? ty.symbol
  const alias = ty.getAliasSymbol?.() ?? ty.aliasSymbol
  if (sym && NON_JSON_BUILTINS.has(sym.name)) return finish({ ok: false, reason: `builtin:${sym.name}` })
  if (alias && NON_JSON_BUILTINS.has(alias.name)) return finish({ ok: false, reason: `builtin-alias:${alias.name}` })
  if (sym && (sym.flags & Sync.SymbolFlags.Class) !== 0) return finish({ ok: false, reason: `class:${sym.name}` })

  const props = checker.getPropertiesOfType(ty)
  for (const p of props) {
    if (p.name.startsWith("~") || p.name.includes("TypeId") || p.name.startsWith("__@")) {
      return finish({ ok: false, reason: `brand-prop:${p.name}` })
    }
    if ((p.flags & (Sync.SymbolFlags.Method | Sync.SymbolFlags.GetAccessor | Sync.SymbolFlags.SetAccessor)) !== 0) {
      return finish({ ok: false, reason: `method-prop:${p.name}` })
    }
    if (PROTO_REJECT_PROPS.has(p.name)) {
      return finish({ ok: false, reason: `runtime-prop:${p.name}` })
    }
  }

  const strIdx = ty.getStringIndexType?.()
  const numIdx = ty.getNumberIndexType?.()

  // Only inspect mapped template when NOT already instantiated to concrete properties/index signatures.
  if (props.length === 0 && !strIdx && !numIdx) {
    if (ty.isMappedType?.()) {
      const tmpl = ty.getTemplateType?.() ?? ty.templateType
      if (tmpl) {
        const r = isJsonValueType(checker, Sync, tmpl, depth + 1, new Set(seen), false)
        if (!r.ok) return finish({ ok: false, reason: `mapped-template(${r.reason})` })
      }
    }
    return finish({ ok: false, reason: "empty-object-shape" })
  }

  const nextSeen = new Set(seen)
  if (id !== undefined) nextSeen.add(id)

  if (strIdx) {
    const r = isJsonValueType(checker, Sync, strIdx, depth + 1, nextSeen, false)
    if (!r.ok) return finish({ ok: false, reason: `str-index(${r.reason})` })
  }
  if (numIdx) {
    const r = isJsonValueType(checker, Sync, numIdx, depth + 1, nextSeen, false)
    if (!r.ok) return finish({ ok: false, reason: `num-index(${r.reason})` })
  }

  let jsonAdmissibleProps = strIdx || numIdx ? 1 : 0
  for (const p of props) {
    const pt = checker.getTypeOfSymbol(p)
    let isOpt = Boolean(p.flags & Sync.SymbolFlags.Optional)
    let effPt = pt
    // Handle properties typed as an optional-constrained type param (e.g. OpenAI `config: Config`
    // where `Config extends OperationConfig | undefined`): treat as optional if constraint includes `undefined`.
    if (!isOpt && (pt.isTypeParameter?.() || (pt.flags & Sync.TypeFlags.TypeParameter) !== 0)) {
      const c = checker.getConstraintOfTypeParameter?.(pt) ?? checker.getBaseConstraintOfType?.(pt)
      if (c && isUnionIncludingUndefined(Sync, c)) {
        isOpt = true
        effPt = c
      }
    }
    if (!isOpt) {
      const r = isJsonValueType(checker, Sync, effPt, depth + 1, nextSeen, false)
      if (!r.ok) return finish({ ok: false, reason: `req-prop:${p.name}(${r.reason})` })
      jsonAdmissibleProps++
    } else {
      if (isJsonValueType(checker, Sync, effPt, depth + 1, nextSeen, true).ok) {
        jsonAdmissibleProps++
      }
    }
  }
  if (jsonAdmissibleProps === 0) return finish({ ok: false, reason: "no-json-props" })
  return finish({ ok: true })
}

function serializeSignature(checker, Sync, sig, repoRoot, jsonMemo = undefined) {
  const sigTypeParamNames = new Set()
  const tparams = (sig.getTypeParameters() ?? []).map((tp) => {
    const name = typeToStr(checker, Sync, tp)
    sigTypeParamNames.add(name.trim())
    const c = checker.getConstraintOfTypeParameter(tp)
    return c ? `${name} extends ${typeToStr(checker, Sync, c)}` : name
  })
  const hasRest = typeof sig.hasRestParameter === "function" ? sig.hasRestParameter() : Boolean(sig.hasRestParameter)
  const params = sig.getParameters().map((p, idx) => {
    const pt = checker.getTypeOfSymbol(p)
    const ptStr = typeToStr(checker, Sync, pt)
    const optional = isParamOptional(checker, Sync, p)
    const isRest = Boolean(hasRest && idx === sig.getParameters().length - 1)
    const meta = inspectTypeMeta(checker, Sync, pt, repoRoot)
    const nnPt = checker.getNonNullableType?.(pt) ?? pt
    const jsonCheck = isJsonObjectType(checker, Sync, nnPt, 0, new Set(), jsonMemo)
    let optionFields
    let skippedLargeOptions
    if (!isRest) {
      const res = serializeOptionFields(checker, Sync, pt, repoRoot, jsonMemo)
      optionFields = res.optionFields
      skippedLargeOptions = res.skippedLargeOptions
    }
    return {
      name: p.name,
      optional,
      isRest,
      typeStr: ptStr,
      ...meta,
      isJsonObject: jsonCheck.ok,
      ...(!jsonCheck.ok && jsonCheck.reason ? { jsonRejectReason: jsonCheck.reason } : {}),
      ...(optionFields ? { optionFields } : {}),
      ...(skippedLargeOptions ? { skippedLargeOptions } : {}),
    }
  })
  const retTy = checker.getReturnTypeOfSignature(sig)
  const retShape = classifyTypeShape(checker, Sync, retTy, {}, undefined, repoRoot, sigTypeParamNames)
  const retMeta = inspectTypeMeta(checker, Sync, retTy, repoRoot)
  const directPlain =
    retShape.kind === "value" ? extractPlainReturnFields(checker, Sync, retTy, repoRoot) : undefined
  const returnFields = directPlain?.returnFields ?? retShape.aReturnFields
  const returnFieldsMeta = directPlain?.returnFieldsMeta ?? retShape.aReturnFieldsMeta
  return {
    typeParams: tparams,
    params,
    returnType: typeToStr(checker, Sync, retTy),
    returnNullable: retMeta.nullable,
    ...(retMeta.typeAliasName ? { returnTypeAliasName: retMeta.typeAliasName } : {}),
    ...(retMeta.typeAliasModule ? { returnTypeAliasModule: retMeta.typeAliasModule } : {}),
    ...(retMeta.typeDeclName ? { returnTypeDeclName: retMeta.typeDeclName } : {}),
    ...(retMeta.typeDeclModule ? { returnTypeDeclModule: retMeta.typeDeclModule } : {}),
    ...(retMeta.stringLiteralMembers ? { returnStringLiteralMembers: retMeta.stringLiteralMembers } : {}),
    ...(returnFields ? { returnFields, returnFieldsMeta } : {}),
    returnShape: retShape,
  }
}

function formatDoc(raw) {
  if (!raw) return ""
  const text = typeof raw === "string" ? raw : Array.isArray(raw) ? raw.map((p) => p.text ?? "").join("") : ""
  return text.split("\n").map((l) => l.trim()).filter(Boolean)[0] ?? ""
}

function fingerprintInputs(repoRoot) {
  const h = createHash("sha256")
  h.update(String(IR_SCHEMA_VERSION))
  h.update(readFileSync(join(repoRoot, "package.json"), "utf8"))
  const selfPath = fileURLToPath(import.meta.url)
  h.update(readFileSync(selfPath, "utf8"))
  return h.digest("hex")
}

export async function loadTsrsIR(opts = {}) {
  const repoRoot = resolve(opts.repoRoot ?? process.cwd())
  const cacheFile = join(repoRoot, CACHE_PATH)
  const fp = fingerprintInputs(repoRoot)

  if (!opts.refresh && existsSync(cacheFile)) {
    try {
      const cached = JSON.parse(readFileSync(cacheFile, "utf8"))
      if (cached.fingerprint === fp) return cached
    } catch {
      // rebuild on corrupt cache
    }
  }

  const tsrsBin = join(repoRoot, "node_modules/.bin/tsrs")
  const useTsrs = existsSync(tsrsBin)
  const Sync = useTsrs ? await import("tsrs/sync") : await import("typescript/unstable/sync")
  const modules = discoverUpstreamModules(repoRoot)
  const work = mkdtempSync(join(tmpdir(), "tsrs-ir-"))
  const api = useTsrs ? new Sync.API({ cwd: work, tsserverPath: tsrsBin }) : new Sync.API({ cwd: work })

  const outModules = {}
  try {
    const tc = join(work, "tsconfig.json")
    writeFileSync(
      tc,
      JSON.stringify({
        compilerOptions: {
          noEmit: true,
          skipLibCheck: true,
          types: [],
          target: "es2022",
          module: "nodenext",
          moduleResolution: "nodenext",
        },
        files: modules.map((m) => m.dtsPath),
      }),
    )
    const snap = useTsrs ? api.createSnapshot({ openProjects: [tc] }) : api.updateSnapshot({ openProject: tc })
    const proj = useTsrs ? snap.getConfiguredProject(tc) : snap.getProjects()[0]
    const chk = proj.checker

    const effectRuntimeNsCache = new Map()
    const loadEffectRuntimeNs = async (jsPath) => {
      if (!jsPath || !existsSync(jsPath)) return undefined
      if (effectRuntimeNsCache.has(jsPath)) return effectRuntimeNsCache.get(jsPath)
      try {
        const ns = await import(pathToFileURL(jsPath).href)
        effectRuntimeNsCache.set(jsPath, ns)
        return ns
      } catch {
        effectRuntimeNsCache.set(jsPath, undefined)
        return undefined
      }
    }

    for (const mod of modules) {
      const sf = proj.program.getSourceFile(mod.dtsPath)
      if (!sf) continue
      const jsMeta = scanJsMetadata(mod.jsPath)
      const upMeta = resolveUpstreamMeta(mod.pkgName, mod.spec, repoRoot)
      const srcDocs = scanSourceDocs(upMeta.srcPath, mod.dtsPath)
      const modSym = chk.getSymbolAtLocation(sf)
      const expSyms = modSym ? chk.getExportsOfModule(modSym) : []
      const exportsList = []
      const exportedNames = []

      for (const s of expSyms) {
        const name = s.name
        const hasValueFlag = Boolean(s.flags & (Sync.SymbolFlags.Value | Sync.SymbolFlags.Alias))
        const inJs = jsMeta.runtimeExports.has(name) || jsMeta.runtimeExports.size === 0
        if (!hasValueFlag && !inJs) continue
        // `declare const X_base` is tsc's emit helper for `class X extends <expr>`; no runtime export.
        if (/_base$/.test(name) && !jsMeta.runtimeExports.has(name)) continue

        const ty = chk.getTypeOfSymbol(s)
        const tStr = typeToStr(chk, Sync, ty)
        if (tStr === "any" && !jsMeta.runtimeExports.has(name) && !(s.flags & Sync.SymbolFlags.Value)) continue

        exportedNames.push(name)
        const sigs = chk.getSignaturesOfType(ty, Sync.SignatureKind.Call)
        const chkDoc = formatDoc(s.getDocumentationComment?.(chk))
        const srcMeta = srcDocs.topExports.get(name) ?? srcDocs.topExports.get(`__local__:${name}`)
        const doc = srcMeta?.doc || chkDoc
        const docBody = srcMeta?.docBody?.length ? srcMeta.docBody : doc ? [doc] : []
        const sourceLine = srcMeta?.sourceLine
        const apiUrl = `${upMeta.apiBaseUrl}#${name}`
        const sourceUrl = upMeta.sourceBaseUrl
          ? sourceLine
            ? `${upMeta.sourceBaseUrl}#L${sourceLine}`
            : upMeta.sourceBaseUrl
          : undefined

        if (sigs.length > 0) {
          const picked = pickDataFirstSignature(chk, Sync, sigs)
          const sigInfo = serializeSignature(chk, Sync, picked.sig, repoRoot)
          exportsList.push({
            name,
            kind: "fn",
            overloadCount: picked.overloadCount,
            dataFirstOverloadCount: picked.dataFirstOverloadCount,
            doc,
            docBody,
            since: srcMeta?.since,
            category: srcMeta?.category,
            stability: srcMeta?.stability,
            sourceLine,
            apiUrl,
            sourceUrl,
            tsSig: formatTsSig(name, sigInfo),
            serviceKey: jsMeta.serviceKeys[name],
            ...sigInfo,
          })
        } else {
          const shape = classifyTypeShape(chk, Sync, ty, jsMeta.serviceKeys, srcDocs, repoRoot, undefined, name)
          const identId =
            typeof shape.identifier === "string" && /^"[^"]+"$/.test(shape.identifier)
              ? shape.identifier.slice(1, -1)
              : undefined
          let serviceKey =
            jsMeta.serviceKeys[name] ??
            identId ??
            ((shape.kind === "service" || shape.kind === "reference") && jsMeta.serviceKeys.__defaultIds?.length === 1
              ? jsMeta.serviceKeys.__defaultIds[0]
              : undefined)

          let refDefaultMeta
          if (shape.kind === "reference") {
            let runtimeRefObj
            if (mod.pkgName === "effect") {
              const ns = await loadEffectRuntimeNs(mod.jsPath)
              runtimeRefObj = ns?.[name]
            } else {
              // If an `@effect/*` package re-exports a Reference defined in `effect/*` (via `export { ... }` or `export *`),
              // safely inspect the `effect/*` target without ever importing `@effect/*` `.js`.
              const targetSym = s.flags & Sync.SymbolFlags.Alias ? (chk.getAliasedSymbol?.(s) ?? s) : s
              const targetFile = getSymbolFilePath(targetSym)
              const targetSpec = filePathToModuleSpec(targetFile, repoRoot)
              if (targetSpec && targetSpec.startsWith("effect/")) {
                const effectJsPath = targetFile.replace(/\.d\.ts$/, ".js")
                const ns = await loadEffectRuntimeNs(effectJsPath)
                runtimeRefObj = ns?.[targetSym?.name ?? name]
              }
            }
            if (runtimeRefObj && (typeof runtimeRefObj === "object" || typeof runtimeRefObj === "function")) {
              if (typeof runtimeRefObj.key === "string") {
                serviceKey = runtimeRefObj.key
              }
              if (typeof runtimeRefObj.defaultValue === "function") {
                try {
                  refDefaultMeta = classifyRuntimeDefault(runtimeRefObj.defaultValue())
                } catch {
                  refDefaultMeta = { defaultKind: "complex" }
                }
              }
            }
            if (!refDefaultMeta) {
              refDefaultMeta = jsMeta.referenceDefaults[name] ?? { defaultKind: "complex" }
            }
          }

          exportsList.push({
            name,
            kind: shape.kind,
            doc,
            docBody,
            since: srcMeta?.since,
            category: srcMeta?.category,
            stability: srcMeta?.stability,
            sourceLine,
            apiUrl,
            sourceUrl,
            tsSig: `${name}: ${clipDocType(shape.typeStr, 320)}`,
            serviceKey,
            typeStr: shape.typeStr,
            ...(shape.kind === "reference"
              ? {
                  identifier: shape.identifier,
                  serviceType: shape.serviceType,
                  isValueService: shape.isValueService,
                  methods: shape.methods,
                  ...(shape.serviceTypeMeta ? { serviceTypeMeta: shape.serviceTypeMeta } : {}),
                  ...(refDefaultMeta ?? { defaultKind: "complex" }),
                }
              : shape.kind === "service"
                ? {
                    identifier: shape.identifier,
                    serviceType: shape.serviceType,
                    isValueService: shape.isValueService,
                    methods: shape.methods,
                    ...(shape.serviceTypeMeta ? { serviceTypeMeta: shape.serviceTypeMeta } : {}),
                  }
                : shape.kind === "layer"
                  ? { rOut: shape.rOut, e: shape.e, rIn: shape.rIn, isConstant: jsMeta.constantLayers.has(name) || !sigs.length }
                  : shape.kind === "schema"
                    ? { decoded: shape.decoded, encoded: shape.encoded }
                    : {}),
          })
        }
      }

      exportsList.sort((a, b) => (a.sourceLine ?? 999999) - (b.sourceLine ?? 999999))

      const ifaceMembers = {}
      const localName = mod.spec.split("/").pop()
      for (const s of expSyms) {
        if (s.flags & Sync.SymbolFlags.Interface || s.name === localName || s.name === "Service") {
          const dt = chk.getDeclaredTypeOfSymbol?.(s)
          if (dt && !isValueServiceType(chk, Sync, dt)) {
            const members = extractServiceMembers(chk, Sync, dt, srcDocs, repoRoot)
            if (members.length > 0) ifaceMembers[s.name] = members
          }
        }
      }

      const pkgMeta = readPackageMeta(mod.pkgName, repoRoot)
      const importedExternalDeps =
        mod.pkgName === "effect"
          ? []
          : [...collectTransitiveExternalImports(mod.jsPath, mod.pkgName)].sort()
      const importedPeerDeps =
        mod.pkgName === "effect"
          ? []
          : importedExternalDeps.filter(
              (dep) =>
                !UI_NPM_PACKAGES.includes(dep) &&
                (pkgMeta.peerDeps.includes(dep) ||
                  dep.startsWith("bun:") ||
                  !pkgMeta.dependencies.includes(dep)),
            )

      outModules[mod.spec] = {
        pkgName: mod.pkgName,
        spec: mod.spec,
        isIndex: mod.isIndex,
        version: upMeta.version,
        repoDirectory: upMeta.repoDirectory,
        srcRel: upMeta.srcPath ? upMeta.srcPath.replace(repoRoot + "/", "") : undefined,
        dtsRel: mod.dtsPath.replace(repoRoot + "/", ""),
        jsRel: mod.jsPath.replace(repoRoot + "/", ""),
        apiBaseUrl: upMeta.apiBaseUrl,
        sourceBaseUrl: upMeta.sourceBaseUrl,
        peerDeps: pkgMeta.peerDeps,
        optionalPeerDeps: pkgMeta.optionalPeerDeps,
        importedPeerDeps,
        importedExternalDeps,
        runtimeExports: [...jsMeta.runtimeExports].sort(),
        serviceKeys: jsMeta.serviceKeys,
        exports: exportsList,
        interfaces: ifaceMembers,
      }
    }
  } finally {
    api.close()
    rmSync(work, { recursive: true, force: true })
  }

  const ir = {
    schemaVersion: IR_SCHEMA_VERSION,
    backend: useTsrs ? "tsrs" : "typescript",
    fingerprint: fp,
    moduleCount: Object.keys(outModules).length,
    modules: outModules,
  }
  const serialized = JSON.stringify(ir, null, 2)
  // M3 self-check: guarantee ZERO machine-local absolute paths ever leak into serialized IR.
  if (serialized.includes(repoRoot) || /\/(?:Users|home)\//.test(serialized)) {
    const m = serialized.match(/(?:\/(?:Users|home)\/[^\s"\\]+)/)
    throw new Error(`tsrs-ir: machine-local path leaked into serialized IR: ${m?.[0] ?? repoRoot}`)
  }
  mkdirSync(dirname(cacheFile), { recursive: true })
  writeFileSync(cacheFile, serialized)
  return ir
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2)
  const refresh = args.includes("--refresh")
  const jsonOut = args.includes("--json")
  const filters = args.filter((a) => !a.startsWith("--"))
  const t0 = Date.now()
  const ir = await loadTsrsIR({ refresh })
  const dt = Date.now() - t0
  if (filters.length === 0 && !jsonOut) {
    console.log(`tsrs-ir: ${ir.moduleCount} modules indexed via ${ir.backend} in ${dt}ms (cache: ${CACHE_PATH})`)
    process.exit(0)
  }
  const matched = Object.values(ir.modules).filter(
    (m) => filters.length === 0 || filters.some((f) => m.spec.toLowerCase().includes(f.toLowerCase())),
  )
  if (jsonOut) {
    console.log(JSON.stringify(matched, null, 2))
    process.exit(0)
  }
  for (const m of matched) {
    console.log(`\n=== ${m.spec} (${m.exports.length} value exports, ${Object.keys(m.interfaces).length} interfaces) ===`)
    if (Object.keys(m.serviceKeys).length) console.log("  keys:", JSON.stringify(m.serviceKeys))
    for (const e of m.exports) {
      if (e.kind === "fn") {
        const ps = e.params.map((p) => `${p.name}${p.optional ? "?" : ""}: ${p.typeStr}`).join(", ")
        console.log(`  fn ${e.name}(${ps}) -> ${e.returnType}`)
      } else {
        console.log(`  ${e.kind} ${e.name} :: ${e.typeStr}`)
        if (e.methods?.length) {
          for (const md of e.methods) console.log(`    .${md.name} -> ${md.returnType ?? md.typeStr}`)
        }
      }
    }
    for (const [iname, members] of Object.entries(m.interfaces)) {
      console.log(`  interface ${iname} (${members.length} members):`)
      for (const md of members) {
        console.log(`    .${md.name} -> ${md.returnType ?? md.typeStr}`)
      }
    }
  }
}