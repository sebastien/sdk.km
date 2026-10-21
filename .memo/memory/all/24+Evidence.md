---
"type" = "signal"
"key" = "sdk-collate-contract"
"topic" = "sdk-collate"
"source" = "bin/sdk-collate"
---
Standalone Python3.10+ stdlib; caller-relative read-only inputs. Deterministic dedup 5-col CSV; validate before stdout, late errors emit none. Copied acceptance passed; no scale/concurrency/non-POSIX guarantee. Sources: HELPERS.md, bin/sdk-collate, VALIDATION.md.