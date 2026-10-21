---
"type" = "signal"
"key" = "py-dist-validation"
"topic" = "py-dist"
---
automation/acceptance.sh passes, incl. real prune, parallel copy/prune, conflicts, permissions, root override, dry-run. PT-08 basic explicit prune checked; crash/concurrent non-SDK edit/platform and real uv tests open. Native do clean remains context-unverifiable.