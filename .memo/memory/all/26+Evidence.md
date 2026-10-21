---
"type" = "signal"
"key" = "sdk-meta-safety"
"topic" = "sdk-meta"
---
Preserves shebang/body bytes/modes; dates from history, absent without it. Preflights all; rejects links, hardlinks, invalid UTF-8; checks snapshots then per-file atomic publish. No group/concurrent/crash transaction. Sources: VALIDATION.md, bin/sdk-meta.