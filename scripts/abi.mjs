// Single source of truth for MoonBit v0.10.22 (`--target js`) FFI ABI rules.
// Shared by `scripts/gen-effect.mjs` and `scripts/check-extern-abi.mjs`.
//
// Verified empirically in debug and `--release` modes on moonc v0.10.22:
// - Sentinel-None options (MUST NEVER appear in `extern "js"`):
//     `Bool?`, `Unit?`, `Char?`, `Byte?` -> `None` is `-1` (NOT `undefined`!)
//     `Int16?`, `UInt16?`                -> `None` is `65536` (out-of-range sentinel)
// - Boxed options (MUST NEVER appear in `extern "js"`):
//     `Double?`, `Float?`, `#external?`, `T??`, generic `T?` -> `{ $tag: 1, _0 } | { $tag: 0 }`
//     Feeding JS `undefined` into a boxed option return throws TypeError on `.$tag`.
// - Unboxed `undefined`-None options:
//     `String?`, `Int?`, `Int32?`, `Int64?`, `UInt64?`, `Bytes?`, `FixedArray[T]?`
//     Note: JS `null` decodes as `Some(null)` — outputs that may be `null` MUST check `@ffi.ffi_is_nullish`.
// - Signed/unsigned integer boundary rules:
//     `Int64` inputs cross in unsigned two's-complement BigInt form -> normalize via `@ffi.ffi_i64_out` (`BigInt.asIntN(64, x)`).
//     `Int64` returns are safe (MoonBit normalizes on read).
//     `UInt64` crosses as 64-bit JS `BigInt` (JS `number` loses precision above `2^53 - 1`) -> flagged on both param and return unless verified/allowlisted.
//     `UInt` inputs cross in signed int32 form -> normalize via `@ffi.ffi_u32_out` (`x >>> 0`).
//     `Int` / `Int32` returns are NOT truncated by moonc -> normalize via `@ffi.ffi_to_int32` (`x | 0`) unless JS provably yields int32.
// - Forbidden wrapper/view/container types in `extern "js"`:
//     `Array[T]` (`{ buf, len }`), `ArrayView[T]` (`{ buf, start, end }`),
//     `StringView`, `BytesView`, `Map[K, V]`, tuples `(A, B)`, `Result[A, E]`, `Json`.

/** Option base types whose `None` representation is a numeric sentinel (-1 or 65536), NOT `undefined`. */
export const SENTINEL_OPTION_BASES = new Set([
  "Bool",
  "Unit",
  "Char",
  "Byte",
  "Int16",
  "UInt16",
])

/** Option base types whose `Option` representation is boxed (`{ $tag: 1, _0 } | { $tag: 0 }`). */
export const BOXED_OPTION_BASES = new Set([
  "Double",
  "Float",
])

/** Option base types that cross unboxed with `undefined` for `None` (only when `null` is impossible). */
export const SAFE_UNBOXED_OPTION_BASES = new Set([
  "String",
  "Int",
  "Int32",
  "Int64",
  "UInt64",
  "Bytes",
])

/** MoonBit container/view/ADT types that MUST NEVER cross `extern "js"` directly. */
export const FORBIDDEN_EXTERN_CONTAINERS = new Set([
  "Array",
  "ArrayView",
  "ReadOnlyArray",
  "StringView",
  "BytesView",
  "Map",
  "Result",
  "Json",
])

/** Built-in primitive types safe as direct `extern "js"` input parameters (excludes `Int64`/`UInt64`/`UInt`). */
export const DIRECT_FFI_INPUT_PRIMITIVES = new Set([
  "String",
  "Bool",
  "Int",
  "Int32",
  "Double",
  "Bytes",
])

/** Built-in primitive types safe as direct `extern "js"` return types (excludes raw `Int`/`Int32`/`UInt64` unless guaranteed). */
export const DIRECT_FFI_RETURN_PRIMITIVES = new Set([
  "String",
  "Bool",
  "Double",
  "Bytes",
  "Unit",
  "Int64",
])

/** Known `#external` JS handle names that are always boxed under `T?`. */
export const ALWAYS_EXTERNAL_TYPES = new Set([
  "Js",
  "@ffi.Js",
])

/**
 * Split a type/parameter list string on `sep` at bracket/paren depth 0.
 * @param {string} str
 * @param {string} [sep]
 * @returns {string[]}
 */
export function splitTopLevel(str, sep = ",") {
  const out = []
  let depth = 0
  let cur = ""
  for (let i = 0; i < str.length; i++) {
    const ch = str[i]
    if (ch === "(" || ch === "[" || ch === "{") depth++
    else if (ch === ")" || ch === "]" || ch === "}") depth--
    if (depth === 0 && str.startsWith(sep, i)) {
      out.push(cur)
      cur = ""
      i += sep.length - 1
      continue
    }
    cur += ch
  }
  out.push(cur)
  return out
}

/**
 * Find the index of top-level `->` in a function type string, or -1 if not a function type.
 * @param {string} typeStr
 * @returns {number}
 */
function findTopLevelArrow(typeStr) {
  let depth = 0
  for (let i = 0; i < typeStr.length - 1; i++) {
    const ch = typeStr[i]
    if (ch === "(" || ch === "[" || ch === "{") depth++
    else if (ch === ")" || ch === "]" || ch === "}") depth--
    else if (depth === 0 && ch === "-" && typeStr[i + 1] === ">") {
      return i
    }
  }
  return -1
}

/**
 * Strip matching outer parentheses ONLY when they wrap a single non-tuple type (not `(A, B)` or `(A) -> B`).
 * @param {string} raw
 * @returns {string}
 */
function normalizeTypeText(raw) {
  return String(raw ?? "").replace(/\s+/g, " ").trim()
}

/**
 * Detect whether a MoonBit type string is `T?` or `Option[T]`.
 * @param {string} raw
 * @returns {{ isOptional: boolean, inner: string }}
 */
export function unwrapOptionType(raw) {
  const t = normalizeTypeText(raw)
  if (!t) return { isOptional: false, inner: "" }
  // Function type ending with `?` only if wrapped like `((A) -> B)?`; `(A) -> B?` is a function returning `B?`, not an optional function.
  if (findTopLevelArrow(t) >= 0) {
    return { isOptional: false, inner: t }
  }
  if (t.endsWith("?")) {
    let inner = t.slice(0, -1).trim()
    if (inner.startsWith("(") && inner.endsWith(")") && !isTupleType(inner)) {
      // Check balanced outer parens
      let depth = 0
      let wrapsWhole = true
      for (let i = 0; i < inner.length; i++) {
        if (inner[i] === "(") depth++
        else if (inner[i] === ")") depth--
        if (depth === 0 && i < inner.length - 1) {
          wrapsWhole = false
          break
        }
      }
      if (wrapsWhole) inner = inner.slice(1, -1).trim()
    }
    return { isOptional: true, inner }
  }
  const mOpt = /^(?:@[A-Za-z0-9_.]+\.)?Option\[([\s\S]+)\]$/.exec(t)
  if (mOpt) {
    return { isOptional: true, inner: mOpt[1].trim() }
  }
  return { isOptional: false, inner: t }
}

/**
 * Detect whether a MoonBit type string is a tuple `(T1, T2, ...)` (and NOT a function type `(T1, T2) -> R`).
 * @param {string} raw
 * @returns {boolean}
 */
export function isTupleType(raw) {
  const t = normalizeTypeText(raw)
  if (!t.startsWith("(") || !t.endsWith(")")) return false
  if (findTopLevelArrow(t) >= 0) return false
  // Verify the opening `(` matches the final `)`
  let depth = 0
  for (let i = 0; i < t.length; i++) {
    if (t[i] === "(") depth++
    else if (t[i] === ")") depth--
    if (depth === 0 && i < t.length - 1) return false
  }
  const inner = t.slice(1, -1)
  return splitTopLevel(inner, ",").length >= 2
}

/**
 * Detect whether a MoonBit type string is a function type `(P1, P2) -> R` (including `() -> R`).
 * @param {string} raw
 * @returns {{ isFn: boolean, params: string[], ret: string }}
 */
export function parseFunctionType(raw) {
  const t = normalizeTypeText(raw)
  const arrowIdx = findTopLevelArrow(t)
  if (arrowIdx < 0) return { isFn: false, params: [], ret: "" }
  const lhs = t.slice(0, arrowIdx).trim()
  const rhs = t.slice(arrowIdx + 2).trim()
  let params = []
  if (lhs.startsWith("(") && lhs.endsWith(")")) {
    const inner = lhs.slice(1, -1).trim()
    if (inner) {
      params = splitTopLevel(inner, ",").map((p) => p.trim()).filter(Boolean)
    }
  } else if (lhs) {
    params = [lhs]
  }
  return { isFn: true, params, ret: rhs }
}

/**
 * Extract the head type constructor name (unqualified) and generic arguments of `Name[A, B]`.
 * @param {string} raw
 * @returns {{ qualified: string, head: string, typeArgs: string[] }}
 */
export function parseTypeHead(raw) {
  const t = normalizeTypeText(raw)
  const bracketIdx = t.indexOf("[")
  const qualified = bracketIdx >= 0 ? t.slice(0, bracketIdx).trim() : t
  const head = qualified.replace(/^@[^.]+\./, "")
  let typeArgs = []
  if (bracketIdx >= 0 && t.endsWith("]")) {
    const inner = t.slice(bracketIdx + 1, -1).trim()
    if (inner) {
      typeArgs = splitTopLevel(inner, ",").map((a) => a.trim()).filter(Boolean)
    }
  }
  return { qualified, head, typeArgs }
}

/**
 * Check whether a type name refers to a known `#external` type.
 * @param {string} innerType
 * @param {Set<string> | null | undefined} externalTypes
 * @returns {boolean}
 */
export function isKnownExternalType(innerType, externalTypes = null) {
  const t = normalizeTypeText(innerType)
  if (ALWAYS_EXTERNAL_TYPES.has(t)) return true
  const { qualified, head } = parseTypeHead(t)
  if (ALWAYS_EXTERNAL_TYPES.has(qualified) || ALWAYS_EXTERNAL_TYPES.has(head)) return true
  if (externalTypes && (externalTypes.has(t) || externalTypes.has(qualified) || externalTypes.has(head))) {
    return true
  }
  return false
}

/**
 * Classify whether a MoonBit type string is permitted inside an `extern "js"` signature.
 *
 * @param {string} mbtType
 * @param {object} [opts]
 * @param {"param" | "return"} [opts.position="param"]
 * @param {Set<string> | null} [opts.externalTypes=null] Known `#external` type names (unqualified or `@Pkg.Name`)
 * @param {boolean} [opts.allowRawInt64Param=false] True only for the canonical `@ffi.ffi_i64_out` normalizer
 * @param {boolean} [opts.allowRawUInt64Param=false] True only for verified canonical `UInt64` normalizers
 * @param {boolean} [opts.allowRawUInt64Return=false] True only for audited JS BigInt returns (`UInt64`)
 * @param {boolean} [opts.allowRawUIntParam=false] True only for the canonical `@ffi.ffi_u32_out` normalizer
 * @param {boolean} [opts.allowRawInt32Return=false] True only for verified bounded/truncated int32/uint32 extern returns
 * @param {boolean} [opts.strictExternalOption=false] When true, treat unknown capitalized `Foo?` as potentially `#external?`
 * @returns {{ allowed: boolean, code: string | null, reason: string | null, offendingType: string | null }}
 */
export function classifyExternType(mbtType, opts = {}) {
  const {
    position = "param",
    externalTypes = null,
    allowRawInt64Param = false,
    allowRawUInt64Param = false,
    allowRawUInt64Return = false,
    allowRawUIntParam = false,
    allowRawInt32Return = false,
    strictExternalOption = false,
  } = opts
  const t = normalizeTypeText(mbtType)
  if (!t) return { allowed: true, code: null, reason: null, offendingType: null }

  // 1. Function type: recurse with flipped polarity for callback parameters!
  const fnInfo = parseFunctionType(t)
  if (fnInfo.isFn) {
    // A callback parameter `(P) -> R` passed to JS receives `P` from JS ("return" polarity)
    // and sends `R` to JS ("param" polarity). A callback returned from JS flips polarity too.
    const cbParamPos = position === "param" ? "return" : "param"
    const cbRetPos = position === "param" ? "param" : "return"
    for (const p of fnInfo.params) {
      const res = classifyExternType(p, {
        ...opts,
        position: cbParamPos,
      })
      if (!res.allowed) return res
    }
    return classifyExternType(fnInfo.ret, {
      ...opts,
      position: cbRetPos,
    })
  }

  // 2. Tuple type: `(A, B)` crosses as `{ _0, _1 }`, NOT a JS array.
  if (isTupleType(t)) {
    return {
      allowed: false,
      code: "forbidden_tuple",
      reason: `Tuple type \`${t}\` crosses JS as \`{ _0, _1 }\`, not a JS array; marshal via \`@ffi.Js\` + \`@ffi.ffi_pair\` / \`@ffi.ffi_tuple_at\`.`,
      offendingType: t,
    }
  }

  // 3. Option type: `T?` or `Option[T]`
  const opt = unwrapOptionType(t)
  if (opt.isOptional) {
    const inner = opt.inner
    // Nested option `T??` is always boxed
    if (unwrapOptionType(inner).isOptional) {
      return {
        allowed: false,
        code: "forbidden_nested_option",
        reason: `Nested option \`${t}\` is boxed (\`{ $tag, _0 }\`); marshal via \`@ffi.Js\`.`,
        offendingType: t,
      }
    }
    const innerHead = parseTypeHead(inner).head
    if (SENTINEL_OPTION_BASES.has(innerHead)) {
      const sentinel = innerHead === "Int16" || innerHead === "UInt16" ? "65536" : "-1"
      return {
        allowed: false,
        code: "forbidden_sentinel_option",
        reason: `\`${t}\` represents \`None\` as \`${sentinel}\` (NOT \`undefined\`) in MoonBit JS ABI; pass/return \`@ffi.Js\` instead.`,
        offendingType: t,
      }
    }
    if (BOXED_OPTION_BASES.has(innerHead)) {
      return {
        allowed: false,
        code: "forbidden_boxed_option",
        reason: `\`${t}\` is boxed (\`{ $tag: 1, _0 } | { $tag: 0 }\`) in MoonBit JS ABI; pass/return \`@ffi.Js\` with \`@ffi.ffi_is_nullish\`.`,
        offendingType: t,
      }
    }
    if (FORBIDDEN_EXTERN_CONTAINERS.has(innerHead) || isTupleType(inner)) {
      return {
        allowed: false,
        code: "forbidden_container",
        reason: `\`${t}\` wraps a MoonBit-internal container/tuple \`${inner}\`; marshal via \`@ffi.Js\`.`,
        offendingType: t,
      }
    }
    if ((innerHead === "UInt" || innerHead === "UInt32") && position === "param" && !allowRawUIntParam) {
      return {
        allowed: false,
        code: "unnormalized_uint_param",
        reason: `\`${t}\` crosses JS in signed int32 form; normalize via \`@ffi.ffi_u32_out\`.`,
        offendingType: t,
      }
    }
    if (innerHead === "Int64" && position === "param" && !allowRawInt64Param) {
      return {
        allowed: false,
        code: "unnormalized_int64_param",
        reason: `\`${t}\` crosses JS in unsigned two's-complement BigInt form; normalize via \`@ffi.ffi_i64_out\`.`,
        offendingType: t,
      }
    }
    if (innerHead === "UInt64" && position === "param" && !allowRawUInt64Param) {
      return {
        allowed: false,
        code: "unnormalized_uint64_param",
        reason: `\`${t}\` crosses JS as 64-bit BigInt (JS \`number\` loses precision above \`2^53 - 1\`); marshal via \`@ffi.Js\` or a verified \`UInt64\` normalizer.`,
        offendingType: t,
      }
    }
    if (innerHead === "UInt64" && position === "return" && !allowRawUInt64Return) {
      return {
        allowed: false,
        code: "unverified_uint64_return",
        reason: `\`${t}\` return expects JS \`BigInt | undefined\` (NOT JS \`number\`, which loses precision above \`2^53 - 1\`); audit host BigInt semantics or marshal via \`@ffi.Js\`.`,
        offendingType: t,
      }
    }
    if (isKnownExternalType(inner, externalTypes)) {
      return {
        allowed: false,
        code: "forbidden_external_option",
        reason: `\`${t}\` is \`#external?\`, which is boxed (\`{ $tag: 1, _0 } | { $tag: 0 }\`) and throws on \`undefined\`; marshal via \`@ffi.Js\`.`,
        offendingType: t,
      }
    }
    if (innerHead === "FixedArray") {
      return classifyExternType(inner, opts)
    }
    if (strictExternalOption && !SAFE_UNBOXED_OPTION_BASES.has(innerHead)) {
      return {
        allowed: false,
        code: "forbidden_unknown_option",
        reason: `Optional type \`${t}\` is not in the guaranteed-unboxed primitive set; marshal via \`@ffi.Js\`.`,
        offendingType: t,
      }
    }
    return { allowed: true, code: null, reason: null, offendingType: null }
  }

  // 4. Container / view / ADT checks
  const { head, typeArgs } = parseTypeHead(t)
  if (FORBIDDEN_EXTERN_CONTAINERS.has(head)) {
    return {
      allowed: false,
      code: "forbidden_container",
      reason: `\`${t}\` has a MoonBit-internal JS representation and MUST NOT appear in \`extern "js"\` signatures; use \`FixedArray\` or \`@ffi.Js\`.`,
      offendingType: t,
    }
  }

  // 5. `FixedArray[T]` — allowed iff element `T` is extern-safe
  if (head === "FixedArray") {
    if (typeArgs.length === 1) {
      return classifyExternType(typeArgs[0], opts)
    }
    return { allowed: true, code: null, reason: null, offendingType: null }
  }

  // 6. `Int64` / `UInt64` / `UInt` input normalization checks
  if (head === "Int64" && position === "param" && !allowRawInt64Param) {
    return {
      allowed: false,
      code: "unnormalized_int64_param",
      reason: `\`Int64\` input crosses JS in unsigned two's-complement BigInt form; accept \`@ffi.Js\` and pass \`@ffi.ffi_i64_out(x)\`.`,
      offendingType: t,
    }
  }
  if (head === "UInt64" && position === "param" && !allowRawUInt64Param) {
    return {
      allowed: false,
      code: "unnormalized_uint64_param",
      reason: `\`UInt64\` input crosses JS as 64-bit BigInt (JS \`number\` loses precision above \`2^53 - 1\`); accept \`@ffi.Js\` or use a verified normalizer.`,
      offendingType: t,
    }
  }
  if ((head === "UInt" || head === "UInt32") && position === "param" && !allowRawUIntParam) {
    return {
      allowed: false,
      code: "unnormalized_uint_param",
      reason: `\`${head}\` input crosses JS in signed int32 form; accept \`@ffi.Js\` and pass \`@ffi.ffi_u32_out(x)\`.`,
      offendingType: t,
    }
  }

  // 7. `UInt64` & `Int`/`Int32`/`UInt`/`UInt32` return checks
  if (position === "return" && head === "UInt64" && !allowRawUInt64Return) {
    return {
      allowed: false,
      code: "unverified_uint64_return",
      reason: `\`UInt64\` return expects JS \`BigInt\` (NOT JS \`number\`, which loses precision above \`2^53 - 1\`); audit host BigInt semantics or marshal via \`@ffi.Js\`.`,
      offendingType: t,
    }
  }
  if (
    position === "return" &&
    (head === "Int" || head === "Int32" || head === "UInt" || head === "UInt32") &&
    !allowRawInt32Return
  ) {
    const helper = head === "UInt" || head === "UInt32" ? "@ffi.ffi_to_u32" : "@ffi.ffi_to_int32"
    return {
      allowed: false,
      code: "untruncated_int_return",
      reason: `\`${head}\` return is NOT truncated by moonc (JS \`1.5\` or \`>2^31\` corrupts arithmetic/equality); return \`@ffi.Js\` and normalize via \`${helper}\` (\`| 0\`).`,
      offendingType: t,
    }
  }

  return { allowed: true, code: null, reason: null, offendingType: null }
}

/**
 * Convenience predicate: can `mbtType` appear directly as an `extern "js"` parameter?
 * Conservative for generators: rejects `Bool?`, boxed options, containers, tuples, `Int64`, `UInt`, and `#external?`.
 * @param {string} mbtType
 * @param {object} [opts]
 * @returns {boolean}
 */
export function isAllowedExternParam(mbtType, opts = {}) {
  return classifyExternType(mbtType, {
    ...opts,
    position: "param",
    strictExternalOption: opts.strictExternalOption ?? true,
  }).allowed
}

/**
 * Convenience predicate: can `mbtType` appear directly as an `extern "js"` return type?
 * @param {string} mbtType
 * @param {object} [opts]
 * @returns {boolean}
 */
export function isAllowedExternReturn(mbtType, opts = {}) {
  const t = normalizeTypeText(mbtType)
  return classifyExternType(t, {
    ...opts,
    position: "return",
    allowRawInt32Return: opts.allowRawInt32Return ?? false,
    allowRawUInt64Return: opts.allowRawUInt64Return ?? false,
    strictExternalOption: opts.strictExternalOption ?? true,
  }).allowed
}

/**
 * Check whether a non-optional scalar/external type can cross a `#module(...)` extern directly
 * on input (`position === "in"`) or output (`position === "out"`).
 * @param {string} mbtType
 * @param {"in" | "out"} position
 * @param {Set<string> | null} [externalTypes]
 * @returns {boolean}
 */
export function isDirectFfiType(mbtType, position = "in", externalTypes = null) {
  const t = normalizeTypeText(mbtType)
  if (!t || t.endsWith("?") || t.includes("[") || t.includes("(")) return false
  if (position === "in") {
    if (DIRECT_FFI_INPUT_PRIMITIVES.has(t)) return true
  } else {
    if (DIRECT_FFI_RETURN_PRIMITIVES.has(t)) return true
  }
  return isKnownExternalType(t, externalTypes)
}

/**
 * Check whether an optional MoonBit type `baseMbt?` requires `@ffi.Js` marshaling on input
 * (true for `Bool`, `Double`, `Float`, `Int64`, `UInt`, `Unit`, `Char`, `Byte`, `Int16`, `UInt16`,
 * `#external` types, containers, tuples, enums, etc.; false only for `String`, `Int`, `Int32`, `Bytes`
 * when JS expects `undefined` for absent).
 * @param {string} baseMbt
 * @param {{ absent?: "undefined" | "null" }} [opts]
 * @returns {boolean}
 */
export function optionalParamNeedsJsMarshal(baseMbt, { absent = "undefined" } = {}) {
  if (absent === "null") return true
  const t = normalizeTypeText(baseMbt)
  return !(t === "String" || t === "Int" || t === "Int32" || t === "Bytes")
}

// ---- MoonBit Codegen Marshaling Helpers ----------------------------------------

/**
 * Emit MoonBit expression converting an optional value (`T?`) to `@ffi.Js`.
 * Defaults to `@ffi.ffi_undefined()` for `None`; pass `absent: "null"` for TS `T | null` inputs.
 * @param {string} expr MoonBit expression of type `T?`
 * @param {(v: string) => string} [innerToJs] Converter for unwrapped `Some(v)` -> `@ffi.Js`
 * @param {{ absent?: "undefined" | "null", varName?: string }} [opts]
 * @returns {string}
 */
export function marshalOptIn(expr, innerToJs = (v) => `@ffi.js(${v})`, opts = {}) {
  const { absent = "undefined", varName = "_ov" } = opts
  const noneExpr = absent === "null" ? "@ffi.ffi_null()" : "@ffi.ffi_undefined()"
  return `match ${expr} { Some(${varName}) => ${innerToJs(varName)}; None => ${noneExpr} }`
}

/**
 * Emit MoonBit expression converting `Bool?` to `@ffi.Js` (prevents the `-1` sentinel bug B2).
 * @param {string} expr MoonBit expression of type `Bool?`
 * @param {{ absent?: "undefined" | "null", varName?: string }} [opts]
 * @returns {string}
 */
export function marshalOptBoolIn(expr, opts = {}) {
  const { absent = "undefined", varName = "_bv" } = opts
  return marshalOptIn(expr, (v) => `@ffi.js(${v})`, { absent, varName })
}

/**
 * Emit MoonBit expression decoding a JS nullable/optional boolean (`@ffi.Js`) to `Bool?`.
 * Safe for `undefined`, `null`, `true`, `false`, and truthy/numeric `0`/`1`.
 * @param {string} jsExpr MoonBit expression of type `@ffi.Js`
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function unmarshalOptBoolOut(jsExpr, opts = {}) {
  const { varName = "_jb" } = opts
  return `{ let ${varName} = ${jsExpr}; if @ffi.ffi_is_nullish(${varName}) { None } else { Some(@ffi.ffi_to_bool(${varName})) } }`
}

/**
 * Emit MoonBit expression decoding a JS nullable/optional value (`@ffi.Js`) to `T?`.
 * Uses `@ffi.ffi_is_nullish` (`x == null`) by default, handling both `undefined` and `null`,
 * and constructing MoonBit's `Some`/`None` directly (safe for boxed `Double?`, `Float?`, `#external?`, `T??`).
 * @param {string} jsExpr MoonBit expression of type `@ffi.Js`
 * @param {(v: string) => string} [innerFromJs] Converter for non-nullish `@ffi.Js` -> `T`
 * @param {{ checkNull?: boolean, varName?: string }} [opts]
 * @returns {string}
 */
export function unmarshalOptOut(jsExpr, innerFromJs = (v) => `${v}.cast()`, opts = {}) {
  const { checkNull = true, varName = "_jo" } = opts
  const guardFn = checkNull ? "@ffi.ffi_is_nullish" : "@ffi.ffi_is_undefined"
  return `{ let ${varName} = ${jsExpr}; if ${guardFn}(${varName}) { None } else { Some(${innerFromJs(varName)}) } }`
}

/**
 * Normalize MoonBit `Int64` input to signed 64-bit JS BigInt (`@ffi.Js`).
 * @param {string} expr
 * @returns {string}
 */
export function marshalInt64In(expr) {
  return `@ffi.ffi_i64_out(${expr})`
}

/**
 * Normalize MoonBit `UInt` input to unsigned 32-bit JS number (`@ffi.Js`).
 * @param {string} expr
 * @returns {string}
 */
export function marshalUIntIn(expr) {
  return `@ffi.ffi_u32_out(${expr})`
}

/**
 * Normalize JS numeric return (`@ffi.Js`) to canonical MoonBit `Int32` (`x | 0`).
 * WARNING: `| 0` wraps silently (`1700000000000 | 0 === -807049216`) — only use where
 * the TS value is guaranteed to be a 32-bit integer (never timestamps, byte counts, or sizes).
 * @param {string} jsExpr
 * @returns {string}
 */
export function unmarshalInt32Out(jsExpr) {
  return `@ffi.ffi_to_int32(${jsExpr})`
}

/**
 * Normalize JS unsigned 32-bit return (`@ffi.Js`) to MoonBit `UInt32` (`x | 0`, matching MoonBit's internal signed-int32 storage for `UInt32`).
 * @param {string} jsExpr
 * @returns {string}
 */
export function unmarshalUInt32Out(jsExpr) {
  return `@ffi.ffi_to_u32(${jsExpr})`
}

/**
 * Normalize JS boolean return (`@ffi.Js`) to canonical MoonBit `Bool` (`Boolean(x)`).
 * @param {string} jsExpr
 * @returns {string}
 */
export function unmarshalBoolOut(jsExpr) {
  return `@ffi.ffi_to_bool(${jsExpr})`
}

/**
 * Convert MoonBit `@Data.Utc` (Effect `DateTime.Utc`) to a JS `Date` (`@ffi.Js`).
 * @param {string} expr
 * @returns {string}
 */
export function marshalDateFromUtc(expr) {
  return `@ffi.ffi_date_from_utc(@ffi.js(${expr}))`
}

/**
 * Convert a JS `Date` (`@ffi.Js`) to MoonBit `@Data.Utc` (`DateTime.Utc`).
 * @param {string} jsExpr
 * @returns {string}
 */
export function unmarshalUtcFromDate(jsExpr) {
  return `@ffi.ffi_utc_from_date(${jsExpr}).cast()`
}

/**
 * Convert a MoonBit `String` to a JS `URL` instance (`@ffi.Js`).
 * @param {string} expr
 * @returns {string}
 */
export function marshalUrlFromString(expr) {
  return `@ffi.ffi_url_from_string(${expr})`
}

/**
 * Convert a JS `URL` (or `string`) (`@ffi.Js`) to a MoonBit `String`.
 * @param {string} jsExpr
 * @returns {string}
 */
export function unmarshalUrlToString(jsExpr) {
  return `@ffi.ffi_url_to_string(${jsExpr})`
}

/**
 * Materialize an `ArrayView[T]` (or `Array[T]`) into a JS-backed `FixedArray` in a single allocation.
 *
 * - When `elemToJs` is null and `asJsElem` is false: returns `FixedArray::from_array(expr)` (`FixedArray[T]`).
 * - When `elemToJs` is null and `asJsElem` is true: returns `FixedArray::makei(expr.length(), fn(i) { @ffi.js(expr[i]) })` (`FixedArray[@ffi.Js]`).
 * - When `elemToJs` is provided: returns `FixedArray::makei(expr.length(), fn(i) { elemToJs("expr[i]") })` (`FixedArray[@ffi.Js]`).
 * - Set `wrapJs: true` to wrap the resulting `FixedArray` in `@ffi.js(...)` (e.g. inside option bags or nested containers).
 *
 * @param {string} expr MoonBit expression of type `ArrayView[T]` or `Array[T]`
 * @param {{ elemToJs?: ((elemExpr: string) => string) | null, asJsElem?: boolean, wrapJs?: boolean, indexVar?: string }} [opts]
 * @returns {string}
 */
export function marshalArrayViewIn(expr, opts = {}) {
  const {
    elemToJs = null,
    asJsElem = true,
    wrapJs = false,
    indexVar = "_ai",
  } = opts
  let core
  if (elemToJs) {
    core = `FixedArray::makei(${expr}.length(), fn(${indexVar}) { ${elemToJs(`${expr}[${indexVar}]`)} })`
  } else if (asJsElem) {
    core = `FixedArray::makei(${expr}.length(), fn(${indexVar}) { @ffi.js(${expr}[${indexVar}]) })`
  } else {
    core = `FixedArray::from_array(${expr})`
  }
  return wrapJs ? `@ffi.js(${core})` : core
}

/**
 * Convert a JS Array (`@ffi.Js`) into a MoonBit `Array[T]`.
 *
 * - When `elemFromJs` is null: single-copy `Array::from_fixed_array(...)` (copies JS array to protect immutable Effect arrays).
 * - When `elemFromJs` is provided: single-allocation `Array::makei(...)` applying `elemFromJs` to each element.
 *
 * @param {string} jsExpr MoonBit expression of type `@ffi.Js` holding a JS Array
 * @param {{ elemFromJs?: ((elemJsExpr: string) => string) | null, elemType?: string | null, arrVar?: string, indexVar?: string }} [opts]
 * @returns {string}
 */
export function unmarshalArrayOut(jsExpr, opts = {}) {
  const {
    elemFromJs = null,
    elemType = null,
    arrVar = "_ja",
    indexVar = "_ji",
  } = opts
  if (elemFromJs) {
    return `{ let ${arrVar} : FixedArray[@ffi.Js] = (${jsExpr}).cast(); Array::makei(${arrVar}.length(), fn(${indexVar}) { ${elemFromJs(`${arrVar}[${indexVar}]`)} }) }`
  }
  if (elemType) {
    return `{ let ${arrVar} : FixedArray[${elemType}] = (${jsExpr}).cast(); Array::from_fixed_array(${arrVar}) }`
  }
  return `Array::from_fixed_array((${jsExpr}).cast())`
}

/**
 * Convert a MoonBit `Map[String, V]` to a JS plain object (`@ffi.Js`) using zero intermediate arrays
 * and `"__proto__"`-safe property assignment.
 * @param {string} expr
 * @param {(v: string) => string} [valToJs]
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function marshalMapIn(expr, valToJs = (v) => `@ffi.js(${v})`, opts = {}) {
  const { varName = "_mv" } = opts
  return `@ffi.ffi_map_to_record(${expr}, fn(${varName}) { ${valToJs(varName)} })`
}

/**
 * Convert a JS plain object (`@ffi.Js`) to a MoonBit `Map[String, V]`.
 * @param {string} jsExpr
 * @param {(v: string) => string} [valFromJs]
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function unmarshalMapOut(jsExpr, valFromJs = (v) => `${v}.cast()`, opts = {}) {
  const { varName = "_mv" } = opts
  return `@ffi.ffi_record_to_map(${jsExpr}, fn(${varName}) { ${valFromJs(varName)} })`
}

/**
 * Convert MoonBit `T?` into an Effect `Option<T>` (`@ffi.Js`).
 * @param {string} expr
 * @param {(v: string) => string} [innerToJs]
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function marshalEffectOptionIn(expr, innerToJs = (v) => `@ffi.js(${v})`, opts = {}) {
  const { varName = "_ov" } = opts
  return `match ${expr} { Some(${varName}) => @ffi.ffi_option_some(${innerToJs(varName)}); None => @ffi.ffi_option_none() }`
}

/**
 * Convert an Effect `Option<T>` (`@ffi.Js`) into MoonBit `T?`.
 * @param {string} jsExpr
 * @param {(v: string) => string} [innerFromJs]
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function unmarshalEffectOptionOut(jsExpr, innerFromJs = (v) => `${v}.cast()`, opts = {}) {
  const { varName = "_jo" } = opts
  return `{ let ${varName} = ${jsExpr}; if @ffi.ffi_option_is_some(${varName}) { Some(${innerFromJs(`@ffi.ffi_option_value(${varName})`)}) } else { None } }`
}

/**
 * Convert MoonBit `Result[A, E]` into an Effect `Result<A, E>` (`@ffi.Js`).
 * @param {string} expr
 * @param {(v: string) => string} [okToJs]
 * @param {(e: string) => string} [errToJs]
 * @param {{ okVar?: string, errVar?: string }} [opts]
 * @returns {string}
 */
export function marshalEffectResultIn(
  expr,
  okToJs = (v) => `@ffi.js(${v})`,
  errToJs = (e) => `@ffi.js(${e})`,
  opts = {},
) {
  const { okVar = "_rv", errVar = "_re" } = opts
  return `match ${expr} { Ok(${okVar}) => @ffi.ffi_result_succeed(${okToJs(okVar)}); Err(${errVar}) => @ffi.ffi_result_fail(${errToJs(errVar)}) }`
}

/**
 * Convert an Effect `Result<A, E>` (`@ffi.Js`) into MoonBit `Result[A, E]`.
 * @param {string} jsExpr
 * @param {(v: string) => string} [okFromJs]
 * @param {(e: string) => string} [errFromJs]
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function unmarshalEffectResultOut(
  jsExpr,
  okFromJs = (v) => `${v}.cast()`,
  errFromJs = (e) => `${e}.cast()`,
  opts = {},
) {
  const { varName = "_jr" } = opts
  return `{ let ${varName} = ${jsExpr}; if @ffi.ffi_result_is_ok(${varName}) { Ok(${okFromJs(`@ffi.ffi_result_ok(${varName})`)}) } else { Err(${errFromJs(`@ffi.ffi_result_err(${varName})`)}) } }`
}

/**
 * Convert a MoonBit 2-tuple `(A, B)` to a JS 2-element array `[a, b]` (`@ffi.Js`).
 * @param {string} expr
 * @param {(a: string) => string} [aToJs]
 * @param {(b: string) => string} [bToJs]
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function marshalTuple2In(
  expr,
  aToJs = (a) => `@ffi.js(${a})`,
  bToJs = (b) => `@ffi.js(${b})`,
  opts = {},
) {
  const { varName = "_tp" } = opts
  return `{ let ${varName} = ${expr}; @ffi.ffi_pair(${aToJs(`${varName}.0`)}, ${bToJs(`${varName}.1`)}) }`
}

/**
 * Convert a JS 2-element array `[a, b]` (`@ffi.Js`) to a MoonBit 2-tuple `(A, B)`.
 * @param {string} jsExpr
 * @param {(a: string) => string} [aFromJs]
 * @param {(b: string) => string} [bFromJs]
 * @param {{ varName?: string }} [opts]
 * @returns {string}
 */
export function unmarshalTuple2Out(
  jsExpr,
  aFromJs = (a) => `${a}.cast()`,
  bFromJs = (b) => `${b}.cast()`,
  opts = {},
) {
  const { varName = "_jt" } = opts
  return `{ let ${varName} = ${jsExpr}; (${aFromJs(`@ffi.ffi_tuple_at(${varName}, 0)`)}, ${bFromJs(`@ffi.ffi_tuple_at(${varName}, 1)`)}) }`
}
