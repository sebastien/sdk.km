---
"type" = "signal"
"key" = "sdk-symbols-wrapper"
"topic" = "sdk-symbols"
"source" = "bin/sdk-symbols.sh"
---
10-line Bash wrapper resolves colocated sdk-symbols via realpath; install pair together, no PATH fallback. --ctags > SDK_CTAGS > CTAGS; legacy CTAGS is one executable path, not shell syntax. Sources: HELPERS.md, bin/sdk-symbols.sh, VALIDATION.md.