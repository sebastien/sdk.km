---
"type" = "signal"
"key" = "font-anonymize-css-safety"
"topic" = "font-anonymize"
"source" = "HELPERS.md"
---
One token-aware CSS replacement pass uses longest matching names; not a full parser. Validates before copy; private staging, per-file atomic publish, exclusive font link. Rejects conflicting anonfont, symlink paths, invalid/missing input, hardlinked CSS edits.