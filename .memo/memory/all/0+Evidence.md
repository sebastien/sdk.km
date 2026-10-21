---
"type" = "signal"
"key" = "py-dist-receipts"
"topic" = "py-dist"
---
py-dist receipts bind project/root/output path, inode, SHA256, mode, size, mtime. PY_DIST_OWNERSHIP defaults ./.sdk/py-dist independent of PATH_RUN; PY_DIST_PYTHON defaults python3 independent of project interpreter. Requires POSIX Python 3.11+; validated 3.14.8.