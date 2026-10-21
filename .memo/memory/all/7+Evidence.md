---
"type" = "signal"
"key" = "tf-export"
"topic" = "terraform"
"source" = "src/sh/tf-export.py"
---
Export is explicit live-state, not cached. Defaults outputs.json/outputs.sh; schema providers.json. Private 0600 replacement; sensitive omitted from shell, retained JSON. Failure preserves old files. Per-file atomic only, no group/concurrency safety. Python 3.10+; no vendor run.