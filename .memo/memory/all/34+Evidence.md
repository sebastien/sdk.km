---
"type" = "signal"
"key" = "js-tsc-package-resolution"
"topic" = "sdk-js"
---
js-check/js-typecheck now use CMD BUN x --package typescript tsc --noEmit; retain conditional config/prep and CMD/BUN, no --no-install. Standalone sdk-typecheck remains distinct. Fake matrix passed; no real run/install. Sources: src/km/sdk/js.kmk, VALIDATION.md, acceptance.sh