---
"type" = "signal"
"key" = "cljs-source-selection"
"topic" = "sdk-js"
"source" = "src/km/sdk/cljs.kmk,automation/acceptance.sh,VALIDATION.md"
---
CLJS_SOURCES defaults to SOURCES_CLJS; explicit selection filters discovered paths with sdk-list root/suffix checks. CLJS_FILE_EXTENSION normalizes optional dot, validates suffix, drives mapping/rules/argv. Fake Squint matrix passed; real Squint/config/JSX/web integration open.