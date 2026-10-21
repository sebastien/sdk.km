---
"type" = "signal"
"key" = "tf-operations-log"
"topic" = "terraform"
---
Opt-in TF_LOG_OPERATIONS appends private 0600 per-workspace log, excluding argv/env; raw merged vendor output is unredacted. tf-export disables it. Statuses 36/37 preserved; no retry. O_NOFOLLOW/fstat rejects links, dir, FIFO before CLI. Acceptance passed.