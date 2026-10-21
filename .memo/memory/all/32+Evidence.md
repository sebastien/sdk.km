---
"type" = "signal"
"key" = "js-config-freshness"
"topic" = "sdk-js"
---
Order-only js-prep caused needless rebuild then stale reuse after config edits; commas don't reset order-only. Use private config snapshot + normal artifact barrier. Focused fake matrix passed; broader parity open. Sources: src/km/sdk/*.kmk, acceptance.sh, VALIDATION.md