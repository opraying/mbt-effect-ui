// Fallback node:module loader for @opentui/core and @opentui/core/testing so static
// metadata audits can run even on hosts without native @opentui/core FFI support.
// Load with `node --import ./scripts/opentui-stub.mjs ...`.
import { register } from "node:module"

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
}

const hooks = `
const STUBS = ${JSON.stringify(STUBS)}
export async function resolve(specifier, context, next) {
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
register("data:text/javascript," + encodeURIComponent(hooks), import.meta.url)
