---
"type" = "signal"
"key" = "sdk-diagnostics"
"topic" = "sdk-diagnostics"
"source" = "src/km/sdk/std.kmk"
---
std-show-dist needs a registered producer; metadata diagnostics use the authored Bash disk boundary, including the direct helper. Native recipe stdin does not inherit CLI redirected stdin; its separate background process group triggers Bash SIGTTIN without foreground transfer.