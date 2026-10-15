# Kash improvements

## Scope and assessment

This document captures the Bash-versus-Kash critique of `../sdk.mk` and this
repository. Build-graph, configuration, and SDK-parity issues are covered in
[KAME_IMPROVEMENTS.md](KAME_IMPROVEMENTS.md). Proposed capabilities below are not
new syntax specifications or claims of implemented support.

**Kash is promising process orchestration, not yet a universal Bash replacement.**
Its strongest advantages are typed argv, direct use of Kame values, explicit
process context, executable tracking, and invocation-owned process lifetimes.
Bash remains more complete for stream routing, temporary-resource cleanup,
mutable shell initialization, and existing operational tooling.

Judge Kash against correctly written Bash arrays and explicit error handling,
not only fragile command strings. Do not require interactive shell features,
Bash compatibility, or removal of Bash from every workflow as a success criterion.

### Evidence and classification

- Baseline executable: `kame 0.3.0 (e8c214f00fd0; development; release; C)`.
- The comparison reviewed source and the Kame/Kash references and performed parser
  and graph probes. Async cleanup, logging, authentication, deployment, and service
  execution were not exercised.
- **Language** means an API/semantic design concern; **implementation** means a
  documented feature is unavailable or needs execution evidence;
  **documentation** means the contract is unclear; **SDK** means recipe policy or
  usage must change without expanding the language.
- Priorities: **P0** protects credentials and user data; **P1** covers reliable
  operational execution; **P2** covers ergonomics and adoption.

## KASH-01 — Support arbitrary argv prefixes without serialization

**P1 · Implementation / ergonomics.** The SDK repeats:

```kash
$CMD.0 $CMD.1 $CMD.2 $UV run ruff check $SOURCES_PY
```

This hardcodes three prefix words. Correct Bash can already represent a prefix
of arbitrary length with an array and `"${cmd[@]}"`.

The reference documents `$...CMD`, including executable-position spreading, but
the baseline binary rejects this read-only probe:

```sh
kame do parse --lang kash --check -c '$...CMD uv run ruff check $SOURCES_PY'
```

Observed result: `PARSE_ERR: expected Kame reference after $`. This is a
reference/implementation mismatch, not proof that the intended language lacks
argv-prefix composition.

**Improvement:** Ship the documented direct-list invocation or an equally simple
supported equivalent. Validate executable and argument shapes before launch. Do
not replace indexed expansion with joined shell strings or another wrapper DSL.

**Acceptance:** Prefixes of one, three, and more words work unchanged. Empty or
nested command lists fail clearly. An empty optional prefix has a documented
composition pattern. Spaces, quotes, newlines, and empty arguments retain their
boundaries; values are never reparsed as source. CLI configuration of a command
list is addressed by KAME-02 rather than implicit string splitting.

## KASH-02 — Complete practical stream routing

**P1 · Language.** The reference supports stdin/stdout redirection and streaming
pipelines, but not stderr redirection, descriptor duplication, or heredocs.
Terraform's existing `2>&1 | tee "$log"` is a concrete operational requirement,
not a request for the entire Bash descriptor language.

**Improvement:** Provide explicit supported routing for stderr, merged output,
and simultaneous live output plus logging. Preserve streaming/backpressure rather
than buffering entire logs into values. Specify overwrite/append behavior and
whether merged ordering is guaranteed. Bash descriptor spelling is not required.

**Acceptance:** A failing producer can stream both channels to a terminal/log
without losing failure status. Large logs stay bounded in memory. Redirection
setup failures and cancellation close descriptors and reap processes. Separate
stdout and stderr remain available when merging is not requested.

## KASH-03 — Own temporary resources, not only processes

**P1 · Language / runtime.** Bash's `mktemp` plus an EXIT trap provides a familiar
cleanup mechanism for archive/install workflows. It is not perfect rollback and
cannot handle every termination, but it covers useful normal-exit and failure
paths. Kash's process cancellation/reaping contract does not clean temporary
directories or partially written files.

**Improvement:** Define a minimal structured cleanup/resource-scope contract for
resources created by the invocation. It should handle successful completion,
failure, and cancellation without mutable global shell traps. Separate temporary
cleanup from atomic output publication and from remote rollback.

**Acceptance:** Cleanup runs for owned temporary resources on normal completion
and supported failure/cancellation paths, preserves the primary failure, and does
not remove preexisting/unowned files. Interrupted outputs are not accepted as
successful artifacts. Crash/SIGKILL limitations are explicit; killed processes do
not imply that remote operations were reversed.

## KASH-04 — Make exit-status policy precise

**P1 · Language ergonomics / SDK.** Strict process failure and explicit recovery
are preferable to Bash's contextual `set -e` behavior. However, `CMD ?` accepts
all recoverable nonzero statuses, not a selected warning status.

`src/km/sdk/www.kmk` suppresses Tidy failure and then tests whether output exists.
That is not equivalent to accepting only Tidy's warning status; a fatal invocation
can leave nonempty output. Terraform's old script also disables pipefail around
logging, demonstrating why log plumbing must not obscure producer failures.

**Improvement:** Make the supported process-result/status inspection path easy to
use for allowed statuses, conditions, and bounded recovery. Retain fail-fast
defaults, structured results, and unsuppressible cancellation/capability denial.
Explain process tests versus Kame truth and the different roles of `?` and `??`.

**Acceptance:** A caller accepts status 1 but rejects status 2, missing tools,
signals, and denied capabilities as appropriate. Failing pipeline stages and
fallback failures remain observable. Conditions do not swallow unrelated failures.
Do not add a second error-handling framework when existing result APIs suffice.

## KASH-05 — Preserve strict pipelines while explaining SIGPIPE

**P2 · Language contract / documentation.** The reference treats any failed stage,
including SIGPIPE, as pipeline failure. This is more predictable than Bash's
default last-stage status, but a producer piped to `head` can fail intentionally.

**Improvement:** Document expected early termination and provide a deliberate
policy where needed without globally weakening pipeline checks. Report per-stage
status and distinguish truncating a stream from ignoring arbitrary upstream errors.

**Acceptance:** Examples cover an upstream failure, downstream failure, expected
early-close/SIGPIPE, and cancellation. A reader can predict the aggregate result.
Strict defaults still catch a failed downloader piped into an installer.

## KASH-06 — Cover useful control flow without cloning Bash

**P2 · Language / SDK policy.** Kash has conditionals, matching, value transforms,
and process APIs, but not Bash's full loops, mutable sessions, `&&`/`||`, or shell
grouping syntax. The port replaces a whitelist parsing loop with value operations
and omits the release auto-bump loop.

**Improvement:** Show idiomatic finite iteration and bounded retry using existing
Kame operations first. Consider small arithmetic/control primitives only where
real workflows cannot be expressed clearly; do not add `while` solely to restore
automatic release bumping. Explain lazy definitions, branch scope, and when
effectful operations are demanded so procedural-looking code is not misleading.

**Acceptance:** Finite per-file work, fail-fast execution, optional collection of
failures, and bounded retry have clear supported forms. Repeated effects are not
accidentally memoized or replayed. Retry policies cannot accidentally repeat
non-idempotent deployment operations without explicit author intent.

Requiring an explicit version bump is reasonable SDK policy. Missing release
validation gates are a separate SDK defect, not a consequence of lacking loops.

## KASH-07 — Pass secrets and environments as values

**P0 · SDK / runtime contract.** Per-stage setup and typed `:env` records can avoid
the old AWS workflow's generated exports and `eval`. Bash exports also do not
mutate later independent Make recipe processes; that limitation is not unique
to Kash.

The current port reintroduces shell interpretation in `secrets-value` through
`sh!` plus string concatenation. It then applies `strip` and writes unquoted
`VAR=value` lines to a file consumers are told to source
(`src/km/sdk/secrets.kmk`). Kash itself does not provide Bash sourcing semantics.

**Improvement:** Retrieve secrets through typed argv/capture, preserve their
contents, and pass validated environment records directly to the process that
needs them. Do not require mutable global exports or persistent shell files.
If an external shell needs a file, define its format, quoting, permissions,
ownership, atomic publication, expiry, and cleanup explicitly.

**Acceptance:** Values with whitespace, quotes, newlines, dollar signs, and shell
operators remain data. Names are validated; invalid/NUL environment values fail
without disclosure. Diagnostics, traces, and argv do not expose credentials.
Any persisted credential file is private and safe for its declared consumer.
Stage overrides neither leak into siblings nor mutate the parent Kame session.

Process environment delivery is not a universal secrecy guarantee: authorized
processes and OS-level observers may still see it. Document that trust boundary.

## KASH-08 — Clarify environment lookup, tool lookup, and shell initialization

**P1 · Documentation / SDK interoperability.** `$NAME` is a Kame binding, not an
implicit environment read. Bare tool names resolve through the driver's startup
PATH and tool overrides; stage-local PATH changes affect the child, not that
resolver. A child of mise or Bash may perform another lookup with different rules.

**Improvement:** Explain all three boundaries together. Support explicit tool
paths/resolution and scoped environment records without pretending they are a
mutable shell session. For vendor initialization scripts that genuinely require
sourcing, use an explicitly authored external-shell boundary rather than parsing
their output as code in Kash.

**Acceptance:** A user can predict which executable starts after PATH/cwd changes.
Tool installation and invocation use a consistent documented strategy. Missing
tools and denied environment reads have distinct diagnostics. Interactive AWS or
Terraform shells remain explicit Bash launches when that is the intended UX.

## KASH-09 — Preserve capture fidelity without pervasive trimming

**P2 · Documentation / SDK.** Bash command substitution removes trailing newlines;
Kash's documented capture preserves UTF-8 output exactly and has a bounded capture
limit. The port repeatedly calls `strip`, including on secrets. Faithful capture
is an advantage only if callers do not immediately erase meaningful bytes.

**Improvement:** Distinguish identifier normalization, removal of one producer LF,
and lossless data capture. Document empty output, encoding errors, capture limits,
live stderr, and streaming alternatives. If a convenience operation is warranted,
make its byte-removal contract narrower than general whitespace trimming.

**Acceptance:** Empty strings, multiple trailing newlines, CRLF, and whitespace in
paths/secrets survive unless explicitly normalized. Exceeding a capture limit
fails clearly instead of truncating silently. Large data uses streaming rather
than a forced capture. No claim of arbitrary binary capture follows from UTF-8
string support.

## KASH-10 — Use document/value operations without generating command source

**P2 · Authoring / SDK.** Bash heredocs are convenient for configuration documents.
Kame templates and structured JSON writes may be better equivalents, but they are
another explicit authoring surface, not missing work that can be ignored.

**Improvement:** Provide compact examples for literal text, interpolated documents,
structured JSON, and file inputs to commands. Prefer existing Kame rendering and
atomic-write facilities over a second template language. Reserve `sh!`, generated
Kash, and external-language snippets for deliberate boundaries, not ordinary argv.

**Acceptance:** Configuration generation handles quotes/newlines without code
injection. Authors know when interpolation occurs and which dependencies are
tracked. Neither data nor captured stdout is implicitly reparsed. Existing uses
of `sh!` in tools/secrets helpers are reviewed as SDK issues, not evidence that
typed command execution inherently requires a system shell.

## KASH-11 — Deliver executable tracking and process ownership honestly

**P1 · Runtime verification / documentation.** The reference describes executable
tracking, bounded streaming, joined asynchronous work, failure propagation, and
cancellation that reaps owned processes. These are major advantages over ad hoc
Bash `&`/`wait`/trap composition, but were not runtime-validated in the comparison.

**Improvement:** Establish backend-specific evidence for those guarantees and make
deferred/opaque boundaries visible in inspection. Do not claim that tracking mise
tracks Bun, or that tracking Bun reveals every compiler/package/file it uses.
Declare scripts, package inputs, and relevant configuration explicitly; see KAME-08.

**Acceptance:** Normal completion joins background work; unobserved background
failure fails the invocation. Interrupting a nested pipeline reaps owned children
and closes streams. Slow consumers produce bounded backpressure. Explicitly
detached/external work is not claimed as owned. Missing executable provenance and
opaque subprocess I/O remain visible limitations, not claims of hermeticity.

## KASH-12 — Make adoption proportional to the benefit

**P2 · Documentation / SDK policy.** Bash has mature debugging, ShellCheck,
formatting, CI support, and vendor examples. Kash has different quoting,
substitution, control, environment, and failure semantics despite familiar command
syntax. Direct Kash recipes also differ from template-expanded shell recipes.

**Improvement:** Publish a small translation guide for real SDK cases, including
supported examples and deliberate non-equivalences. Explain raw versus expression
globs, scalar/list expansion, double quotes, unsupported single quotes,
`${name}.suffix` versus field lookup, and value pipes versus process pipes.
Source-positioned diagnostics should identify accidental Bash syntax, malformed
flag/expression composition, and unsupported documented features.

Keep external Bash scripts or explicitly selected Bash recipes where operational
plumbing is clearer and safer. That is not a silent fallback and does not require
Bash aliases, prompts, sourcing, mutable sessions, or descriptor syntax in Kash.
Likewise, GNU-specific external commands remain GNU-specific when launched by Kash.

**Acceptance:** Examples work against a stated compatible build/backend. A user
can reproduce a failing command with intact argv, cwd, and nonsecret environment
context. Runtime evidence is distinct from parser success. No recipe is forced
into Kash solely to meet an all-Kash rule, and unsupported syntax never executes
through an implicit system-shell fallback.

## Validation standard and boundaries

Use disposable workspaces and harmless fixture commands to check argv fidelity,
allowed/fatal statuses, logging, capture limits, environment scope, cancellation,
temporary cleanup, and preservation of preexisting files. These are acceptance
scenarios, not tests created by this documentation change. Do not fetch secrets,
start servers, install tools, publish artifacts, or add unit tests without the
appropriate explicit authorization.

The goal is not to make Kash a Bash superset. It is to make common process graphs
safer and simpler while leaving honest escape boundaries for workflows that need
another language. Correct Bash arrays remain a valid baseline; less shell text is
valuable only when equivalent behavior and operational guarantees survive.
