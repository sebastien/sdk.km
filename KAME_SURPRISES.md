# Kame execution findings

Verified with `kame 0.3.1 (e947f018b8a5; development; release; C)`.

[X]  Include conditions cannot use filesystem discovery, including a lazy `wildcard`
    reached through `SDK_MODULES_AVAILABLE`: `CAP_DENIED`, “configuration conditions
    cannot use host capabilities or execute processes”. Keep the supported module
    catalogue pure; a source-relative include does not grant discovery authority.
[X]  Expression matchers need `{name:*}` or `{name:**}`, not the rule-header shorthand
    `{name}`. Computed expression paths retain authored groups with
    `@{root}/{name:*}`; quoting that entire matcher makes it string data instead.
[X] A prerequisite token combining a computed root and a rule capture, such as
    `@{PATH_SRC}/js/{path}.js`, reached execution with literal `{path}` on this build.
    Use `@(str PATH_SRC "/js/" path ".js")` for computed-root prerequisites.
[x] Nested patterns are not fallback producers: `www/{path:**}.html` overlaps
    `www/xml/{path:**}.html` and fails `TGT_AMBIG` regardless of source existence.
    Select the source explicitly behind one producer per output namespace.
[X]  `abspath` inside an include condition normalizes `./` to `.` rather than the
    runtime working directory. Root validation must not assume it is absolute in
    configuration evaluation; use explicit lexical path checks there.
[x]  A historically tracked `.kame/outputs/lock` changes while Kame runs, making an
    otherwise clean repository fail release preflight (the file may look clean
    again after exit). Resolved by untracking the generated lock while preserving
    its local copy; `/.kame/` is ignored. Commit the index removal before releasing;
    release validation remains strict, with no working-copy exemptions.
[X]   Enumerating an external SDK helper directory with `files` requires a read
    grant even when its Kame files were included. Declaring the helper files as
    explicit prerequisite paths works without broad directory enumeration grants.
[X]   A content-only copy rule reused an output after a source-only `chmod`, leaving
    stale executable permissions. Copies and archives observe `stat` metadata in a
    source-ready prerequisite sequence group, before recipe effects. This placement
    preserves mode changes while keeping timestamp-only touches reusable; observing
    metadata only inside an effectful copy function caused needless recopying here.
