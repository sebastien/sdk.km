---
"type" = "signal"
"key" = "bun-version-freshness"
"topic" = "sdk-js"
"source" = "PT-06"
---
Post-prep private PATH_RUN/.sdk/bun-version.txt via CMD BUN --version invalidates JS/Squint/CSS-as-JS on changed fake version; unchanged reuses. Full Linux Kame 0.3.3 acceptance passed 2026-10-27. Tracks text only; same-report binary swap, real Bun/mise unverified.