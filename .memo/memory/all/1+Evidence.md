---
"type" = "signal"
"key" = "py-dist-prune"
"topic" = "py-dist"
---
Explicit prune prepares discovery, not current manifest; deletes only unchanged recorded stale files, protecting selected, modified/replaced/unmanaged files, symlinks, and other roots. Corrupt/forged/link records or writable state fail pre-delete.