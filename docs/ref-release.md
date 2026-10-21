# Release and archives

The release module coordinates validation, version updates, tagging, publishing
and deployment. Review release changes and commit them yourself; SDK release
commands do not create commits.

## Version and release flow

`VERSION` is the version source. Set `PROJECT_VERSION` for `kame update-version`,
which synchronizes `VERSION`, `package.json`, then typed
`RELEASE_VERSION_TASKS`. Project tasks replace `RELEASE_VERSION_EXTRA` shell text
and may depend on their own version files. `VERSION` and `package.json` must not
be symlinks; both destinations are checked before synchronization to avoid
overwriting a shared external file.
Automatic commits and `RELEASE_COMMIT_FILES` are not used; review and commit
release changes manually.

Run `release` with a full `RELEASE_REVISION` matching a clean `HEAD`, configured
`RELEASE_REMOTE` and `RELEASE_DEPLOY_URI`. Preflight, `check`, `test` and `dist`
run in order; final validation precedes tag, push and deploy.
`RELEASE_DEPLOY_FILES` defaults to `DIST_ALL`, not a recursive directory. Direct
`release-deploy` uses the same gates without tagging. Existing tags fail; bump
and review the version manually.

Never track `.kame/`. This repository historically tracked
`.kame/outputs/lock`; untrack that generated entry before releasing, or preflight
can observe a dirty tree while Kame holds the lock. Ignoring it does not untrack
it. Release commands do not exempt user changes from validation.

## Archives

`DIST_FORMATS` selects `gz`, `bz2` and/or `xz`; `COMPRESS_*_LEVEL` selects each
compression level. Archives sort explicit members, normalize timestamp and
ownership, preserve file modes, and disable variable gzip headers. Publication is
atomic; empty distributions fail. Names default to `DIST_NAME=PROJECT`, with an
optional pure `REVISION` suffix.

Archives contain only `DIST_ALL` members; stale unlisted files are excluded, not
automatically deleted. Native `kame do clean` may preserve all outputs when the
SDK's computed graph is `context-unverifiable`; it is not a way to guarantee a
fresh directory. Publish declared archives, or build a directory distribution
under a new, unused `PATH_DIST`. Review existing stale paths before manual
removal. [Python pruning](ref-distribution.md#copy-ownership-and-pruning) is
separate and does not adopt historical files.
