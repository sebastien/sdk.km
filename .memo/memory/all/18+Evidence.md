---
"type" = "signal"
"key" = "sdk-typecheck"
"topic" = "sdk-typecheck"
"source" = "bin/sdk-typecheck"
---
Python3.10+, Bun/installed TS, no SDK deps. Whole-project original config. Selected: private 0600 config beside base extends absolute base; absolute deduped roots, empty include/exclude. bun x --no-install --package typescript tsc --project ... --noEmit; --bun one executable.