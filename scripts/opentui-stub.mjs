// Fallback node:module loader for @opentui/core, @opentui/core/testing, and react-native/*
// Flow-syntax modules so static metadata audits (check-service-keys, check-ref-defaults) can
// import upstream @effect/ui-opentui and @effect/ui-native modules on Node.
// Load with `node --import ./scripts/opentui-stub.mjs ...`.
import * as mod from "node:module"

const STUBS = {
  "@opentui/core": `
    class BaseRenderable {}
    export class BoxRenderable extends BaseRenderable {}
    export class ScrollBoxRenderable extends BaseRenderable {}
    export class LineNumberRenderable extends BaseRenderable {}
    export class TextRenderable extends BaseRenderable {}
    export class InputRenderable extends BaseRenderable {}
    export class TextareaRenderable extends BaseRenderable {}
    export class SelectRenderable extends BaseRenderable {}
    export class TabSelectRenderable extends BaseRenderable {}
    export class SliderRenderable extends BaseRenderable {}
    export class CodeRenderable extends BaseRenderable {}
    export class DiffRenderable extends BaseRenderable {}
    export class MarkdownRenderable extends BaseRenderable {}
    export class ASCIIFontRenderable extends BaseRenderable {}
  `,
  "@opentui/core/testing": `
    export async function createTestRenderer() {
      return { dispose: async () => {} }
    }
  `,
  "react-native/Libraries/Blob/URL": `
    export const URL = globalThis.URL;
    export const URLSearchParams = globalThis.URLSearchParams;
  `,
  "react-native/Libraries/Network/FormData": `
    export default globalThis.FormData ?? class FormData {};
  `,
  "react-native/Libraries/EventEmitter/RCTDeviceEventEmitter": `
    export default { addListener() { return { remove() {} } }, emit() {} };
  `,
  "react-native/Libraries/TurboModule/TurboModuleRegistry": `
    export function get() { return null; }
    export function getEnforcing() { return {}; }
    export default { get, getEnforcing };
  `,
  "react-native/Libraries/Utilities/Platform": `
    export default { OS: "ios", Version: 17, select(o) { return o.ios ?? o.default; } };
  `,
  "react-native/asset-registry": `
    export function getAssetByID() { return undefined; }
    export function registerAsset() { return 0; }
  `,
}

const RN_DEFAULT_STUB = `
  export default function(v) { return v; }
  export const URL = globalThis.URL;
  export const URLSearchParams = globalThis.URLSearchParams;
  export function get() { return null; }
  export function getEnforcing() { return {}; }
  export function getAssetByID() { return undefined; }
`

if (typeof mod.registerHooks === "function") {
  mod.registerHooks({
    resolve(specifier, context, next) {
      if (specifier.startsWith("react-native/")) {
        const code = Object.hasOwn(STUBS, specifier) ? STUBS[specifier] : RN_DEFAULT_STUB
        return { url: "data:text/javascript," + encodeURIComponent(code), shortCircuit: true }
      }
      try {
        return next(specifier, context)
      } catch (err) {
        if (Object.hasOwn(STUBS, specifier)) {
          return { url: "data:text/javascript," + encodeURIComponent(STUBS[specifier]), shortCircuit: true }
        }
        throw err
      }
    },
  })
} else {
  const hooks = `
const STUBS = ${JSON.stringify(STUBS)}
const RN_DEFAULT_STUB = ${JSON.stringify(RN_DEFAULT_STUB)}
export async function resolve(specifier, context, next) {
  if (specifier.startsWith("react-native/")) {
    const code = Object.hasOwn(STUBS, specifier) ? STUBS[specifier] : RN_DEFAULT_STUB
    return { url: "data:text/javascript," + encodeURIComponent(code), shortCircuit: true }
  }
  try {
    return await next(specifier, context)
  } catch (err) {
    if (Object.hasOwn(STUBS, specifier)) {
      return { url: "data:text/javascript," + encodeURIComponent(STUBS[specifier]), shortCircuit: true }
    }
    throw err
  }
}
`
  mod.register("data:text/javascript," + encodeURIComponent(hooks), import.meta.url)
}
