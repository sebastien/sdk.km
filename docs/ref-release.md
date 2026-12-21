# Release and archives

The release module coordinates validation, version updates, tagging, publishing
and deployment. Review release changes and commit them yourself; SDK release
commands do not create commits.

## Version and release flow

`VERSION` is the version source. Set `PROJECT_VERSION` for `kame release-sync-version`,
which synchronizes `VERSION`, `package.json`, then typed
`RELEASE_VERSION_TASKS`. Project tasks replace `RELEASE_VERSION_EXTRA` shell text
and may depend on their own version files. The metadata helper requires Python
3.10+. Existing `VERSION` and `package.json` destinations must be singly linked
regular files with no symlinked parents. Both destinations and package JSON are
validated before all writes are staged; replacements are atomic per file and
preserve existing permission bits, not a multi-file transaction or concurrent-editor
guarantee. Preflight checks metadata without creating directories or rewriting files.
Automatic commits and `RELEASE_COMMIT_FILES` are not used; review and commit
release changes manually.

Complete any needed `deps` and `setup` work before release. The gates use the
existing checkout and tools without provisioning them. Run `release` with a
full `RELEASE_REVISION` matching a clean `HEAD`, configured
`RELEASE_REMOTE` and `RELEASE_DEPLOY_URI`. Preflight, `check`, `test` and `dist`
run in order; final validation precedes tag, push and deploy.
`RELEASE_DEPLOY_FILES` defaults to the sorted, deduplicated `DIST_FILES`
manifest, not a recursive directory. Direct
`release-deploy` uses the same gates without tagging. Existing tags fail; bump
and review the version manually.

Keep `.kame/` untracked so holding an engine lock cannot dirty the release tree.
Release commands do not exempt user changes from validation.

## Archives

Add `archive` to `SDK_MODULES` alongside your producers and run `kame package`.
Neither `dist` nor `release` requests archives. `ARCHIVE_FORMATS` selects
`gz`, `bz2` and/or `xz` (all by default); `ARCHIVE_GZ_LEVEL`,
`ARCHIVE_BZ2_LEVEL` and `ARCHIVE_XZ_LEVEL` select compression levels as text.
Archives sort explicit members in byte order, ignore inherited
`TAR_OPTIONS`, normalize timestamp and ownership, preserve file modes, and
disable variable gzip headers. Publication is
atomic; empty distributions fail. `ARCHIVE_NAME` defaults to `PROJECT` with
an optional `-ARCHIVE_REVISION` suffix. Outputs go under `PATH_DIST_ARCHIVE`.

Archives contain only `DIST_FILES` members; stale unlisted files are excluded, not
automatically deleted. Native `kame do clean` may preserve all outputs when the
SDK's computed graph is `context-unverifiable`; it is not a way to guarantee a
fresh directory. Publish declared archives, or build a directory distribution
under a new, unused `PATH_DIST`. Review existing stale paths before manual
removal. [Python pruning](ref-distribution.md#copy-ownership-and-pruning) is
separate and does not adopt historical files.
