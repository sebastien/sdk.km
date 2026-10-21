---
"type" = "signal"
"key" = "npmrc-freshness"
"topic" = "sdk-js"
"source" = "src/km/sdk/js.kmk"
---
PT-06: track project ./.npmrc in JS_BUILD_CONFIGS, exclude user .npmrc. Fake-Bun add/edit-mtime/remove invalidates TS; unchanged reuses. Linux Kame 0.3.3 full acceptance 2026-10-26; no real Bun/credential inspection. Sources: src/km/sdk/js.kmk, docs/ref-runtime.md, VALIDATION.md.