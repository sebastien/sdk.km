# Kame improvements

## Scope and assessment

This document captures the Make-versus-Kame critique of `../sdk.mk` and this
repository. Process-language concerns are covered in
[KASH_IMPROVEMENTS.md](KASH_IMPROVEMENTS.md). These are proposals and acceptance
criteria, not a claim that the changes have been implemented.

**Kame is a better foundation; the current port is not yet an equivalent SDK.**
Typed values, declarative contributions, named captures, tracked globs,
content-based freshness, and native graph inspection replace genuine Make
complexity. Preserve those strengths without treating removed behavior as an
abstraction improvement.

The comparison counted 35 core Make files / 3,193 lines / 2,055 nonblank,
noncomment lines against 17 Kame files / 1,764 lines / 630 nonblank, noncomment
lines. These are source-size measurements, not performance results or proof of
feature parity. Some simplifications could also have been made while retaining
Make. Persistent multiline recipes are not a new advantage: sdk.mk already uses
`.ONESHELL`.

### Evidence and classification

- Baseline executable: `kame 0.3.0 (e8c214f00fd0; development; release; C)`.
- Evidence consists of source review, read-only graph inspection, and parser
  probes. Installation, deployment, secret retrieval, and service lifecycles were
  not exercised.
- **Language** means a language/API design concern; **implementation** means a
  documented feature is unavailable or needs runtime verification;
  **documentation** means guidance or diagnostics are misleading; **SDK** means
  the port must change without requiring a language extension.
- Priorities: **P0** protects publication, credentials, and user files; **P1**
  establishes correct builds and supported capabilities; **P2** improves authoring.

## KAME-01 — Preserve effect-free composition and inspection

**P1 · Language contract / SDK.** The Make bootstrap can clone during expansion
(`../sdk.mk/Makefile.template`), and its OpenCode module can unlink files during
loading (`../sdk.mk/src/mk/sdk/opencode/rules.mk`). Kame's separation of loading,
planning, rendering, and execution is a major improvement.

**Improvement:** Keep installation, credentials, writes, and cleanup in explicit
execution steps. Do not reintroduce parse-time effects to emulate Make hooks.
Document the distinction between inspection and materialization: `do cat` can
materialize a resource and is not interchangeable with a read-only graph query.

**Acceptance:** Parse, format-check, plan, inputs, and outputs inspection neither
launch recipes nor alter artifacts/cache records. Dry-run executes no processes
or deferred writes. Diagnostics identify the forbidden effect and its phase.

## KAME-02 — Carry types across the configuration boundary

**P1 · Language.** `--define` and `KAME_<NAME>` supply literal strings, even when
the authored setting is a boolean or list. `SDK_MODULES`, `USE_TOOLS`, and
`DIST_FORMATS` consequently use whitespace protocols; color flags compare text.
List-valued command and flag settings have no equally natural CLI representation.

**Improvement:** Provide an explicit typed configuration channel for inert data
without changing existing literal-string overrides or evaluating arbitrary source.
Specify type validation, aggregate replacement versus contribution, and precedence
across authored defaults, environment configuration, and CLI settings.

**Acceptance:** A caller can distinguish false from the string `":false"`, pass an
empty list, and pass a list element containing spaces. Invalid types fail at the
setting with a useful diagnostic. Payloads cannot execute commands or expressions.
Existing literal overrides remain literal and compatible.

## KAME-03 — Make environment configuration deliberate but usable

**P2 · Language / documentation / SDK.** The SDK cannot honor ordinary `NO_COLOR`
through a language-level environment read under default build grants. It instead
requires a Kame assignment or `KAME_NO_COLOR`. Definition configuration, child
environment overrides, and authorized environment reads are different mechanisms.

**Improvement:** Document those mechanisms together and provide a narrow, explicit
way to opt into conventional environment settings. Do not grant unrestricted
environment access just to read a color flag. SDK diagnostics and help should
honor the same color policy.

**Acceptance:** The documented invocation honors `NO_COLOR` with only the needed
authority. Relevant reads participate in freshness; unrelated environment values
are not exposed in diagnostics. Capability checks are not advertised as a sandbox
for the internals of launched programs.

## KAME-04 — Make path utilities compatible with file-rule identity

**P2 · Language / standard library.** Rule paths require `./`, `../`, or `/`, but
the SDK's `std-sdk-file` uses string concatenation because `joinpath` loses the
explicit `./` prefix. A normal path operation should not produce a value that
silently changes from a file resource into a logical name.

**Improvement:** Establish a consistent path-preserving join or resource-path
conversion contract. Retain explicit file/task classification and pure output
resolution; do not solve this by guessing that every slash-containing string is
a file.

**Acceptance:** Joining relative SDK paths yields usable file-rule operands,
including paths with spaces. Absolute and parent-relative paths remain correct.
Diagnostics explain how to convert an ambiguous value rather than requiring
SDK-specific string concatenation.

## KAME-05 — Reduce value-language friction without changing truth silently

**P2 · Standard library / documentation.** `std-blank?`, `std-words`, and
`sdk-enabled?` cover recurring operations. Empty strings are truthy; splitting
`""` currently produces a singleton empty string. Zero-argument function values
also differ from function calls, and field access on a computed result needs a
binding in the observed syntax.

**Improvement:** Supply or clearly document blank checks, word tokenization, and
exact list membership. Distinguish tokenization from delimiter-preserving split;
do not change `split` globally just to remove one helper. Explain zero-argument
calls and computed-record access with diagnostics that show the intended form.

**Acceptance:** Empty collections, blank strings, nil, and false have explicit
examples. Module membership is exact, not substring matching. Interpolating a
function value reports a missing call rather than an unrelated conversion error.
Avoid adding general arithmetic or other primitives solely to copy SDK policy;
any addition needs a concrete use case, also discussed under KASH-06.

## KAME-06 — Clarify defaults, contributions, and composition boundaries

**P2 · Language / documentation / SDK.** Includes are source-relative and literal;
the SDK enumerates modules explicitly. `+=` is list contribution, not mutable
assignment. Named argument defaults are text, which explains Terraform's `auto`
sentinel. Some apparently configurable definitions use `=` rather than `?=`.

**Improvement:** Make the consumer extension contract explicit: configurable
defaults before inclusion, phase contributions afterward, and named entry points
for extra rules. Use `?=` for intended SDK defaults or label a definition derived
and non-overridable in source. Document literal argument defaults; consider pure
computed defaults only if they materially remove recurring sentinel logic.

Keep module selection deterministic. Do not add filesystem-driven includes,
Make-style `eval`, generated declarations, or pre/post hook machinery without a
demonstrated consumer need. Patterns and argument tasks cover the current cases.

**Acceptance:** A consumer can configure documented defaults without duplicate
definition errors, append a phase, and load a chosen module set predictably.
Repeated includes and unsupported overrides produce actionable diagnostics.
Computed configuration cannot launch processes during output registration.

## KAME-07 — Express scheduling requirements rather than describing them

**P1 · SDK; language support already exists.** `src/km/sdk/std.kmk` describes
checks, builds, tests, and distribution as running after preparation, but places
both lists in the same prerequisite group. The inspected graph permits overlap.
This defect is inherited from Make, not caused by Kame.

**Improvement:** Prefer direct prerequisite edges for the tools/configuration a
producer requires. Where an aggregate really requires phase ordering, use sequence
groups, for example `check : @(PREP_ALL), @(CHECK_ALL)`.

**Acceptance:** Graph inspection shows the required ordering under parallel jobs.
Checks cannot race installation or config creation; independent work remains
parallel. A phase comment never promises a barrier absent from the graph.

## KAME-08 — Make incremental correctness depend on the real graph

**P1 · SDK / documentation; engine extensions only where necessary.** Bundle
rules in `src/km/sdk/js.kmk` do not declare the full package, lockfile,
configuration, and dependency inputs. `py-dist-deps` copies dependency trees
without declaring the copied files as outputs. Known bundler sidecars also need
an ownership strategy. Content hashing cannot discover opaque subprocess reads.

**Improvement:** Declare relevant configuration and dependency inputs, discovered
membership, and actual output files. Use grouped outputs for known siblings and
an explicit supported discovery/manifest strategy for variable outputs. Reuse
existing discovery facilities before requesting new declarations. Describe wrapper
tool limitations precisely; launching mise does not reveal every tool it launches.

Do not replace Make stamp files with opaque always-run bulk-copy tasks and call
the result incremental. Use cached tasks only when the complete result identity
is known; file outputs remain preferable when the work produces files.

**Acceptance:** Repeat builds reuse correct results. Changed bytes invalidate
despite preserved timestamps; touching unchanged bytes does not. Adding/removing
sources, changing lockfiles/configuration, and losing a sibling output cause the
appropriate work. Unchanged consumer artifacts do not trigger needless rebuilds.
No claim of complete directory ownership follows from a directory path alone.

## KAME-09 — Align references, formatter behavior, and shipped capabilities

**P1 · Implementation / documentation.** Two parser probes establish different
facts on the baseline binary:

```sh
# Parses successfully; runtime environment behavior is not established by this.
kame do parse --lang kmk --check -c 'show : ; [shell: kash env: [MODE: "release"]]'

# Rejected with PARSE_ERR: expected Kame reference after $.
kame do parse --lang kash --check -c '$...CMD uv run ruff check $SOURCES_PY'
```

The earlier metadata example put `; [...]` before the colon. That is incorrect
syntax, not evidence that metadata is unavailable. `SHELL = kash` is already used
by the SDK. The reference documents argv spread, but the installed binary rejects
it; KASH-01 covers that implementation gap.

**Improvement:** Identify supported behavior by version/build/backend, pin the SDK
to a compatible executable, and distinguish syntax checks from execution evidence.
Explain parser boundaries, lazy definitions, selectors, and quoting in a compact
authoring guide. Formatting should be stable and predictable, including whether
value pipes are canonicalized into nested calls.

**Acceptance:** Advertised examples match the supported binary. Invalid metadata
placement suggests the correct placement. A second formatting pass is stable.
Literal `@0` in direct Kash data is not confused with a template recipe selector.
Unsupported functionality is reported as such, not silently sent to Bash.

## KAME-10 — Verify services and ownership instead of assuming them

**P1 · Implementation verification / SDK.** `www-run` and `cloudflare-dev` are
declared services, but readiness, health, restart, and cleanup were not exercised.
The SDK's `clean` is a broad authored removal recipe, not evidence that automatic
output-ownership cleanup works on this backend.

**Improvement:** State the supported service lifecycle and required readiness
contract. Use ownership-aware cleanup where implemented and appropriate; otherwise
document and constrain authored cleanup. Do not treat a service as a bare task
without explicitly changing its contract.

**Acceptance:** Service dependents wait for readiness, cancellation reaps owned
processes, and service failure is observable. Cleanup preserves unmanaged files
and configured protections. Configured output removal does not imply arbitrary
file deletion. Filesystem rollback is not inferred from process cancellation.

## SDK corrections that must not become language feature requests

### SDK-01 — Restore release gates

**P0 · SDK.** `src/km/sdk/release.kmk` commits, tags, pushes, and deploys without
the `check`, `test`, and `dist` gates present in the Make implementation.

Restore the gates before publication, preserve configuration across orchestration,
and make the tagged revision and published artifact identity explicit. Decide
which files may be committed rather than silently including unrelated work.
Requiring an explicit version bump instead of automatic bumping is acceptable.

**Acceptance:** A failed check/test/build prevents tagging, pushing, and deploying.
Version metadata and artifacts agree with the released revision; unrelated work
is not silently committed. Validation uses fake commands, not real publication.

### SDK-02 — Keep Terraform's executed configuration current

**P1 · SDK.** `tf-init` copies sources once; `tf-plan` and `tf-apply` subsequently
operate on that copy without synchronization (`src/km/sdk/tf.kmk`). Declaring the
original sources as prerequisites does not update the copied workspace.

Restore a source synchronization dependency, including additions/removals without
deleting state or provider data. Enumerate the old backend, tfvars, workspace,
AWS endpoint/authentication, output/schema, import/unlock, and logging behavior as
supported, replaced, or intentionally removed. A workspace directory name is not
proof that an equivalent Terraform workspace/backend was selected. Vendor policy
belongs in the SDK, not Kame's standard library.

**Acceptance:** A source edit reaches the configuration used by the next plan or
apply. Missing initialization is diagnosed. Supported variable layers, endpoints,
and workspace identity are explicit. Retry is bounded and deliberate, not an
accidental recursive build or an excuse to drop synchronization.

### SDK-03 — Restore distribution and runtime closure

**P1 · SDK.** JS contributes outputs to `BUILD_ALL` but not `DIST_ALL`. Web
distribution omits former JS-module, JSON, data, static, and runtime-file
contributions. Compiled CSS has a rule but needs deliberate aggregate membership.

Define each phase's complete artifact set and producer ownership. Resolve HTML/XML
collisions through explicit output policy rather than silently omitting a class of
pages. Check paths referenced by generated HTML against where bundles/styles are
actually emitted. Do not restore overly broad catch-all rules just for parity.

**Acceptance:** A representative JS/web project can distribute from a clean tree
without first running build manually. Referenced assets exist, expected runtime
files are prepared, and supported source categories are accounted for. Any removed
features, installers, or deferred helper binaries are documented as scope changes.

### SDK-04 — Protect consumer files and credentials

**P0 · SDK.** Unconditional config-link recipes in `src/km/sdk/std.kmk` can replace
consumer-owned files. The old Make helper explicitly preserved nonsymlinks.
`src/km/sdk/secrets.kmk` writes raw shell assignments without explicit private
permissions; KASH-07 covers secret transport and quoting.

Require explicit ownership/replacement policy, preserve unmanaged regular files,
and make generated credentials private and short-lived when persistence is needed.

**Acceptance:** Preparation preserves existing project configs and unrelated
OpenCode content. Secret retrieval never occurs during loading/planning. Secret
payloads are neither exposed nor executed, including values containing shell syntax.

### SDK-05 — Remove inert configuration and improve discovery

**P1 · SDK.** `PATH_SRC`, `PATH_BUILD`, `PATH_RUN`, `PATH_DIST`, `PATH_DEPS`, and
`PATH_TESTS` are declared while module implementations hardcode their paths.
`APPDEPLOY_SCRIPTS` and `SECRETS_BIN` also do not control the corresponding behavior.

Honor documented settings throughout source discovery, rule headers, recipes, and
cleanup, or remove them from the public API. Keep help accurate without replacing
comment-grepping with excessive duplicated metadata: use existing inspection
metadata where available, and retain manual summaries only where needed.

**Acceptance:** Every advertised option demonstrably affects behavior or is
explicitly informational. Help lists supported commands and relevant configuration,
and examples show working overrides. No runtime environment reconstruction is
promised unless actually implemented.

### SDK-06 — Establish an honest platform and installation contract

**P1 · SDK / documentation.** Replacing Bash does not eliminate GNU dependencies:
recipes still use commands such as `ln -sfr`, `stat -c`, and GNU tar options.
Pinned installer inputs do not by themselves establish installed-tool integrity,
PATH discoverability, or complete mise environment preparation.

Document the supported OS/toolchain matrix and bootstrap path, including a
compatible Kame build. Retain clear vendor CLI boundaries, verify downloads where
appropriate, and distinguish installing a binary from preparing configured tools.
For archives, specify ordering, ownership, permissions, timestamps, and compression
metadata before claiming reproducibility; `--mtime=@0` alone is insufficient.

**Acceptance:** Supported consumers can install and locate their declared tools.
Unsupported platforms fail clearly. Reproducibility claims are checked against
identical declared inputs rather than inferred from one tar flag.

## Validation standard

Parsing and graph inspection establish syntax and declared relationships, not
successful workflows. Both SDKs currently have weak evidence: the Make repository's
single trivial shell test is not meaningful workflow coverage, and this port has
no corresponding consumer workflow suite.

Validate representative consumers in disposable workspaces with harmless/fake
vendor commands: clean preparation, parallel execution, repeated builds, changed
and removed inputs, failure propagation, artifact closure, and preservation of
user-owned files. Do not use real credentials, start servers, publish releases, or
write unit tests without the appropriate explicit authorization.

The outcome should be a smaller, correct SDK with explicit scope, not a line-count
victory or an attempt to reproduce every Make macro in a new language.
