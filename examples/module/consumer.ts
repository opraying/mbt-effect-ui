// The only hand-written TypeScript in this repository.
import { match_item_id, render_badge_text } from "./dist/ui-greeting.js"

const badge = render_badge_text({ label: "alerts", count: 3 })
if (badge !== "[alerts:3]") throw new Error(`unexpected badge: ${badge}`)

const found = match_item_id("/items/99")
if (found !== "99") throw new Error(`unexpected match_item_id: ${found}`)

const missing = match_item_id("/other")
if (missing !== "none") throw new Error(`unexpected missing match: ${missing}`)

console.log("module consumer: ok")
