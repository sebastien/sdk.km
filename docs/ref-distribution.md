# Distribution

The built-in `dist` module owns `DIST_FILES`, a typed manifest of explicit
regular-file paths beneath `PATH_DIST`,
not a directory sync. It excludes `PATH_DIST_ARCHIVE`; additional
distribution actions belong in `DIST_TASKS`, not the manifest. Archives include
only declared files, including Python dependency package files. Stale files
elsewhere in `dist` are not published. See [Release and archives](ref-release.md)
for archive formats and reproducibility behavior.
Dependency package files must have unique distribution destinations.

## Python package files

Python discovery includes package data and hidden files, follows linked
development checkouts and package directories, and excludes bytecode caches.
Source links become regular distribution copies; final file-link targets are
explicit inputs. Dangling or nonregular package links fail. Cyclic/deep link
graphs fail at Kame/host limits; diagnosing `EVAL_DEPTH` or `FS_ERR` may require
reviewing source directory links. Explicit `SOURCES_PY` and `PY_DEPS_SOURCES`
inventories remain supported. External file-link targets may need a narrow
`--allow-read` grant for the target path. Python copy publication rejects
symlinks, including symlinked parent directories.

Copy and prune run `x/python3` (system Python 3.11+, overridable with
`--tool python3=PATH`) rather than the project `.venv` interpreter.

## Copy ownership and pruning

Python copies record creation in project-private `PY_DIST_OWNERSHIP` (default
`./.sdk/py-dist`). Keep it in persistent project storage and add its configured
path (by default `/.sdk/py-dist/`) to the consumer's `.gitignore`; it is neither
a distribution member nor native Kame cache data. Records bind the project and
output path, device, inode, contents, mode and modification time. State and
receipts must remain user-owned and not group/world-writable.

Copying refuses unmanaged or changed existing destinations. Copies without
receipts are not adopted, even when their bytes match. Use a new
`PATH_DIST` or review/remove conflicting generated copies yourself.

`kame py-dist-prune` runs `deps` before inspecting sources, so a missing
configured checkout does not silently shrink the inventory. It does not run
setup or rebuild current Python outputs. It protects every current Python member and removes
only stale, unchanged recorded files under `PATH_DIST/lib/py`. Modified or
replaced files, links, linked parents and unmanaged files are preserved. A
conflict makes the command fail, though other eligible files may already have
been removed. Empty directories remain. Missing records confer no cleanup
authority; missing outputs allow receipts to be retired. Other distribution
roots in the same ledger are untouched, and malformed records prevent all
pruning.

Copy and prune share a POSIX lock and use descriptor-relative, no-follow output
traversal. Files are moved aside and checked before replacement/removal;
unexpected changes are restored without overwriting a replacement, or retained
in a reported `.py-copy-*` quarantine for review. Do not change ownership roots,
relocate the project or edit outputs concurrently with these operations. A crash
or receipt-write failure can leave a preserved quarantine or an unrecorded
output; review it rather than inferring ownership. This is not a transactional
whole-tree sync or a guarantee that a directory contains only publishable files.

Native `kame do clean` is separate and may preserve outputs when the computed
graph is `context-unverifiable`. Do not assume it removes stale copies or makes
a directory fresh. `py-dist-prune` is explicit, receipt-based cleanup for Python
only; it does not change native cleanup or adopt historical files.
