# Kame execution findings

[X] Native C metadata reads in execution can demand registered producers: an
    `exists?` inside `std-show-dist` built a missing distribution member during
    `dist-info`. Keep diagnostics observational by inspecting disk in the authored
    `dist-info.sh` boundary instead. The preserved `std-show-dist` helper uses the
    same boundary, so direct consumers do not retain the producer-triggering read.
[X] Native C recipe processes did not inherit redirected CLI stdin: piping a probe
    script to `kame shell` let Bash exit successfully without running the script.
    The default project shell now explicitly attaches `/dev/tty`, transfers its
    foreground process group and restores it on normal exit through an authored
    Python helper; Bash otherwise stops on SIGTTIN in the task's background group.
    It fails usefully without a terminal. Scripted PROJECT_SHELL overrides bypass
    that interactive-only boundary. Broader cancellation/job recovery is unverified.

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
[X]  Native C `0.3.2 (e947f018b8a5)` aborts with `free(): invalid pointer` when
     combining `-C CONSUMER` and `-f ABSOLUTE_EXAMPLE` for the shipped Python
     example, even for `help`. Reproduced against an unchanged HEAD SDK snapshot
     under `/tmp/opencode`; running from the consumer directory with the same
     absolute `-f` and `SDK_PATH` succeeds. Acceptance examples use a subshell
     `cd` instead of `-C`; this is a CLI workaround, not SDK workflow validation
     being skipped. This binary reports 0.3.2 despite the prior 0.3.1 evidence
     carrying the same revision; record both version and backend, not just the hash.
[X]  Order-only mode after `|` persists across comma-separated sequence groups:
     `output : | prep, source` excludes `source` from normal `inputs` too.
     A TypeScript producer using `(first inputs)` consequently received nil on
     native C 0.3.2. Do not use that form to put only prep before tracked sources.
[X]  Normal `js-prep` prerequisites in an artifact's first sequence group caused
     every Bun producer to rerun on unchanged repeats. Trailing order-only prep
     alone can also reuse stale compiler config: on native C 0.3.2 (`8b2c2fba4410`),
     a first TS build recompiled on repeat, then failed to recompile when fake
     `bun add` changed `tsconfig.json`. Config was observed before prep.
     The SDK now publishes a normal file containing post-prep config digests,
     then discovers compiler inputs in a later sequence group. That intermediate
     file may rebuild while byte-identical consumers reuse. Direct TS build/dist,
     bundle/debug/server, CSS and Squint fixtures cover this with fake package prep;
     this does not resolve every module's tool/config freshness contract.
[X]  A glob or existence probe below a nondirectory prefix can fail `FS_ERR`
     rather than return no matches: `./mise/config.*.toml` broke configuration
     discovery when `./mise` was a symlink to a CLI executable. Enumerate `dirs`
     at each optional tree level before probing children. The existing executable
     override fixture covers this on native C 0.3.2.
[X]  Native C 0.3.2 can create a file output's parent directories before its
     recipe guard runs, even through a symlinked parent. Requesting mise under
     `PATH_RUN=./out/linked` created an empty external `bin/` before the authored
     installer rejected the link; no installer ran or binary was written. Direct
     invocation of the Bash helper rejects the link without creating directories.
     Recipe-level path checks do not imply an engine-wide no-directory-effects
     guarantee for rejected outputs.
[X]  Prefix subtraction `(- depth 1)` is rejected as `PARSE_ERR: invalid number`
     on native C 0.3.2; it is not a portable recursion-counter expression. An
     ancestry list with `count` works for simple bounded recursion instead.
[X]  Recursing through every Python source directory hit `EVAL_DEPTH` before a
     proposed 64-level guard could run; 16 and 8 also failed before an actionable
     custom guard in the build context. Inventory now uses native recursive globs
     for ordinary directories and recursively follows directory links. Cyclic/deep
     link graphs fail at the evaluator/host limit (`EVAL_DEPTH`/`FS_ERR`), not with
     a claimed SDK depth guarantee or successful partial inventory.
[X]  A Python copy whose normal input remained a final-component file symlink
     rewrote its output on unchanged repeats. Resolving the final link chain to
     a regular-file prerequisite restored reuse and observed target content edits
     with preserved timestamps. Keep authored alias paths for output mapping and
     track readlink observations for retargeting.
[X]  `kame do clean` preserved even unchanged stale Python outputs in a disposable
     std/py consumer: `context-unverifiable`, blocked by computed std prerequisites.
     Existing acceptance proved preservation, not successful stale-file removal.
     Native clean is not currently a fresh-directory guarantee for this SDK graph.
[X]  Bundle reuse checks must repeat the same CLI configuration. Returning to a
     default build after Pages-specific Wrangler/path overrides reran Bun producers;
     a subsequent identical build/configuration reused them. Warm that context
     before comparing invocation counts across build/deploy checks. A minimal rule
     reproduced this generally: an unrelated CLI assignment reran an output whose
     recipe never read it, and returning to the default reran it again, while an
     identical invocation reused it. Reuse therefore keys on the invocation
     configuration, not only file prerequisites, which is also why a changed
     pin/installer version invalidates a managed download without a pin file.
[X]  A clean `-n dist-archive` reached source-ready permission observations for
     simulated (not materialized) generated outputs and failed `FS_ERR` on `stat`.
     `std-mode-inputs` now observes metadata only for existing files but returns
     the full original prerequisite set. Real missing-input checks are unchanged;
     clean bundle-group dry-runs now succeed without invoking tools.
[X]  Native C 0.3.2 reparses named-target argument values containing spaces and
     rejects an import address/ID as `TGT_ARGUMENT: malformed target argument
     assignment`, despite host-shell quoting; quotes inside the value did not
     help in the probe. Use a closed typed `--set TF_IMPORT=[address: ... id: ...]`
     record or source configuration for rich values, rather than serializing them
     into a logical target identifier.
[X]  A single-quoted inline `bash -c` body containing `&&` and `"$@"` was rejected
     by native C 0.3.2 as unsupported Kash process/reserved syntax in `tf-shell`.
     Shell startup now uses the explicitly authored `tf-run.sh` shell mode, with
     cwd and command argv passed as typed data, instead of relying on that parser
     surface or pretending Bash code is Kash.
[X]  Native C `0.3.4 (a86ae89fa6ed)` rejects a repeated `NAME = ...` definition in
     the same project file as `DEF_INVALID: duplicate definition`. A consumer that
     redefined a legacy selection (`SOURCES_CLJS`) twice now fails at include time;
     the acceptance fixture keeps one declaration and covers override precedence
     through the CLI instead. Earlier evidence was recorded on 0.3.3, so re-check a
     recorded suite against the installed binary before trusting its status.
