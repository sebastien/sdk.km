# Porting TODO

## Goal and completion rule

Close the useful behavior gaps between `../sdk.mk` and this SDK without porting
Make metaprogramming, unsafe loading effects, or known bugs. Preserve high-level
workflows and vendor CLI boundaries; command spelling and implementation may
change.

This is an implementation backlog, not a record of completed work. It complements:

- [PORTING_NOTES.md](PORTING_NOTES.md): consumer-visible changes and decisions.
- [VALIDATION.md](VALIDATION.md): executable coverage and remaining limitations.
- [KAME_SURPRISES.md](KAME_SURPRISES.md): verified language/runtime findings.

The historical `KAME_IMPROVEMENTS.md` and `KASH_IMPROVEMENTS.md` are absent from
this working tree. Their removal is not a feature retirement or completion claim.

All boxes remain open until implementation and representative validation exist.
An intentional retirement closes a scope decision only after explicit agreement,
replacement/migration guidance, and updated documentation; it is not restored
feature parity. Do not infer that an old feature works merely because a Make
target exists. Several old installer targets, aliases, and error paths are broken.

Priorities: **P0** protects publication, credentials, and user files; **P1** restores
correct workflows; **P2** completes migration guidance and optional conveniences.
Prefer existing Kame features or an explicit external script over blocking the
port on speculative language extensions. Bash is an acceptable authored boundary,
not a silent fallback for unsupported Kash.

Checked items below have implementation and representative acceptance evidence
in `automation/acceptance.sh` (native C 0.3.4, `a86ae89fa6ed`; earlier evidence
used 0.3.3 `96c318a358ad` and 0.3.2 `8b2c2fba4410`/`e947f018b8a5`, the latter
also reported as 0.3.1). Unchecked items
include incomplete validation, not only missing code. No whole-module parity or
retirement is inferred from an individual checkmark; see `VALIDATION.md` for scope.

## Parity map

The Make reference for each module is `../sdk.mk/src/mk/sdk/<module>/`; the Kame
implementation is `src/km/sdk/<module>.kmk`. This map summarizes remaining work;
the linked validation document distinguishes fake-tool checks from live workflows.

| Area | Current gap or verification needed | Work items |
| --- | --- | --- |
| Bootstrap / consumer API | Compatible Kame installation, honest overrides, project extension migration | PT-04, PT-05, PT-20 |
| `std` | Module path and prerequisite audit, prep-created config freshness, terminal cancellation/platform recovery | PT-02, PT-05, PT-06, PT-18 |
| `tools` | Whitelist and manifest SDK protocol validated with fakes; real git-deps, installer/platform and integrity matrix remains | PT-07 |
| `mise` | Local config inventory, explicit trust calls and atomic installer boundary validated with fakes; real platform/vendor security behavior remains | PT-07 |
| `github` | Fake provisioning and real local revision/preservation fixtures validated; manifest-driven cases remain | PT-07 |
| `py` | Declared copies, source links and explicit receipt-based stale-file pruning validated; real package interoperability and broader recovery remain | PT-08 |
| `js` | Explicit sidecar groups and fail-closed staged emission validated with fakes; dynamic names and real package/compiler validation remain | PT-09 |
| `cljs` | Outputs/config reuse and source/extension overrides validated with fake compiler; config selection is a recorded retirement, real compiler interoperability remains | PT-10 |
| `sh` | Selection, prep ordering and fail-fast policy validated with fake tools; real tool interoperability remains | PT-11 |
| `www` | Runtime/categories, collisions, production/debug pages, declared CSS/project-style links and Tidy statuses validated; standalone CSS/vendor closure and lifecycle remain | PT-12 |
| `tf` | Typed operations, ordered context, private exports and opt-in logs validated with fakes; backend generation is retired, vendor interoperability and concurrency remain | PT-13 |
| `aws` | Credential/endpoint contexts and Linux installer boundaries validated with fakes; real vendor/macOS/recovery remain | PT-14 |
| `cloudflare` | Command overrides, prep and deploy inputs validated with fakes; service lifecycle remains | PT-15 |
| `opencode` | Dependency assets and owned-link reconciliation validated; broader permission/platform/live-loading cases remain | PT-16 |
| `appdeploy` | Selected membership, missing scripts, roots and permissions validated | PT-17 |
| `release` | Core gates/revision/version policy validated; broader mutation/cancellation cases remain | PT-01 |
| `secrets` | Typed fake-value transport and private Bash export validated; real retrieval intentionally untested | PT-03 |
| Standalone helpers / examples | Explicit migration or retirement of public deliverables; old `src/sh` libraries audited and deferred | PT-19, PT-20 |

Only PT-04, PT-07, PT-08, PT-09, PT-12, PT-14, PT-15 and PT-18 still have open
boxes. Other rows name the owning work item for reference; their remaining
limitations are validation-only and recorded in `VALIDATION.md`.

## P0 — Restore safety before publication or destructive preparation

### PT-01 — Release the validated revision and artifacts

Reference: Make `release/config.mk`, `release/rules.mk`; Kame `release.kmk`.

- [x] Restore ordered version synchronization, `check`, `test`, and `dist` gates
  before tagging, pushing, or deployment. Keep the validated tree, tagged revision,
  artifact version, and deployment selection consistent.
- [x] Replace unconditional whole-working-copy commits with an explicit policy for
  release files and existing project changes. Preserve unrelated pending work.
- [x] Restore the useful extension points represented by `RELEASE_VERSION_FILES`,
  `RELEASE_VERSION_EXTRA`, and `RELEASE_COMMIT_FILES`, or document supported typed
  replacements. Keep `VERSION` as the version source if desired.
- [x] Reconcile the old default deploy selection (`DIST_ALL`) with the new
  `[./dist/]` default. Do not silently publish stale or unrelated files.
- [x] Preserve configured remote, version, paths, and environment across nested
  orchestration; a bare `kame release-deploy` must not reset effective settings.
- [x] Validate destination and tool requirements before irreversible operations.
  Keep duplicate-tag failure/manual version bump as a documented policy if desired.

**Done when:** Fake check/test/build failures prevent all publication. A disposable
VCS fixture proves which files and revision are committed/tagged. The deployed
set contains the validated outputs and version. No real push/deploy is needed.

**Evidence:** `update-version` synchronizes metadata before typed project tasks;
release requires that users review/commit first and never commits itself. Fake
gate failures prevent publication, direct deploy preserves settings, and a local
clone tags an existing validated revision with push/rsync intercepted. This
repository's historical tracked `.kame/outputs/lock` must be untracked before a
real release; validation is not weakened to exempt it.

### PT-02 — Preserve consumer-owned configuration and files

Reference: Make `std/rules.mk` (`prep-link`); Kame `std.kmk`, `opencode.kmk`.

- [x] Preserve existing nonsymlink project configuration instead of unconditionally
  replacing it with `ln -sfr`. Define how an SDK-owned link is refreshed.
- [x] Make config/skill/agent selection explicit; do not delete unmanaged files,
  follow arbitrary links for cleanup, or reconcile files while loading includes.
- [x] Make cleanup honor configured roots and ownership. Reject unsafe removal
  targets; preserve unrelated files outside managed output areas.

**Done when:** Repeated prep and cleanup preserve regular user config files,
unmanaged OpenCode content, external checkouts, and protected paths. Conflicts
produce useful diagnostics without silently claiming a managed output was built.

### PT-03 — Restore usable secrets without shell injection or leakage

Reference: Make `secrets/`; Kame `secrets.kmk`; KASH-07.

- [x] Replace concatenated `sh!` secret commands with typed argv/capture; honor
  `SECRETS_BIN` and handle retrieval failure before launching a consumer.
- [x] Preserve secret contents rather than applying general whitespace trimming.
  Validate environment names and define the producer's terminal-newline contract.
- [x] Provide explicit secret-bearing environment context to recipes that need it.
  Do not claim that writing a file makes later recipe processes inherit exports.
- [x] If a shell environment file remains necessary, implement correct quoting,
  private permissions, safe publication, cleanup, and an actual documented shell
  consumer. Kash cannot source Bash assignments as a mutable shell session.
- [x] Resolve the dependency on `tools` when only `secrets` is selected; either
  prepare the needed binary or clearly require a supplied executable.

**Done when:** Fake secret values containing whitespace, newlines, quotes, dollar
signs, and shell operators remain data. Failed retrieval aborts the consumer;
diagnostics/argv do not disclose values. No real secrets are fetched for validation.

## P1 — Establish a reliable consumer and execution contract

### PT-04 — Pin an executable baseline and remove accidental language blockers

- [x] State the acceptance-validated native C builds: the full suite now passes
  with `0.3.3 (96c318a358ad; development; release; C)` and previously passed with
  `0.3.2 (8b2c2fba4410; development; release; C)` and `e947f018b8a5` (reported
  as 0.3.1 and 0.3.2).
  README links upstream installation instructions and states host requirements.
  Consumer setup now uses a separately installed Kame and `Makefile.kmk`;
  no Make bootstrap is shipped. The exact README consumer has a disposable
  smoke check on `8b2c2fba4410`; neither acceptance run verifies a fresh
  installation.
- [ ] Independently verify reproducible installation of the selected native build;
  released APE/npm/WASM builds are not validated by the native acceptance run.
- [x] Replace three-index `CMD` expansion with arbitrary argv-prefix composition
  supported by that baseline, or explicitly pin a build implementing the documented
  `$...CMD` form. The historical 0.3.0 binary rejected it; current acceptance
  exercises one-, three- and default-length command prefixes.
- [x] Use correct per-rule metadata placement, `target : ; [...]`, where needed.
  Per-rule environment metadata executes in acceptance. Avoid carrying the earlier
  incorrect before-colon syntax as a blocker.
- [x] Keep argv, environment, and document generation typed. Where logging/cleanup
  needs an external script today, author that boundary explicitly and track it.

**Done when:** A consumer can install the stated toolchain and run the documented
examples. Prefixes of different lengths work without shell serialization or
indexed assumptions. No SDK correction waits unnecessarily for a new language.

### PT-05 — Make configuration, module selection, and environment honest

Reference: Make `sdk.mk`, `std/config.mk`, `std/lib.mk`; Kame `sdk.kmk`, `std.kmk`.

- [x] Honor `PATH_SRC`, `PATH_TESTS`, `PATH_DEPS`, `PATH_BUILD`, `PATH_RUN`, and
  `PATH_DIST` in discovery, producers, commands, and cleanup, or retire each setting
  explicitly. Reconcile package/archive/module-specific path settings as well.
  Every module reads the configured roots through `std` inventories or derived
  paths; the audit found no recipe assuming a default layout. Module paths
  (`JS_BUILD_PATH`, `JS_DIST_PATH`, `WWW_DIST_PATH`, `CLJS_BUILD_PATH`,
  `CLJS_SOURCE_PATH`, `TF_SOURCE_PATH`, `TF_RUN_PATH`, `CLOUDFLARE_PAGES_PATH`,
  `PATH_DIST_ARCHIVE`) derive from those roots and remain overridable;
  `PY_DIST_OWNERSHIP` is project-private state by design.
- [x] Audit every public symbol: use `?=` for source-configurable defaults, document
  derived values, remove inert options, and explain literal-string CLI overrides.
  Every `?=` now carries a `# Symbol:` header; the remaining bare `=` are derived
  or engine values. The module-prefix rule is applied rather than preserved:
  `PYTHON_VERSION`→`PY_VERSION`, `BANDIT_OPTS`→`PY_BANDIT_OPTS`. Legacy names are
  renames or retirements with no aliases; see
  `docs/ref-sdk-interface.md#legacy-settings`.
- [x] Honor `TOOLS_MANAGER` for direct whitelist installation as well as prep,
  preserving explicit manager/auto overrides. Let the default Pages root follow
  selected `WWW_DIST_PATH`, retaining explicit override and standalone fallback.
  Fake-manager/Wrangler fixtures cover configured/CLI defaults, nondefault roots,
  invalid managers, no-effect dry-runs and stale-member refusal.
- [x] Provide dependency executable/Python/Node path composition through the typed
  default `CMD` and authored `with-env.sh` boundary. Document explicit shell
  identity exports versus ordinary child inheritance; import paths have acceptance
  evidence. Interactive shell checks remain under PT-18.
- [x] Define required module dependencies and usable standalone configurations:
  std-only, Python, JS, www without JS, cljs without JS, mise without tools, and
  secrets with an explicitly supplied binary. Diagnose unknown module names.
- [x] Preserve explicit source-relative includes and a simple consumer extension
  path. Document replacements for project config/rules, local overrides, and old
  pre/post hooks without recreating Make's dynamic include machinery.
- [x] Explain supported `NO_COLOR`, noninteractive, command, and tool overrides;
  require only the narrow environment grants actually needed.

**Done when:** A consumer using nondefault roots and a dependency package gets the
expected discovered sources, executable/import paths, outputs, and cleanup. Every
advertised option either works or has an explicit migration/retirement entry.

### PT-06 — Fix phase ordering and incremental dependencies

- [x] Give direct JS/TS bundle/server/module, Squint and web transformation outputs
  selected tool prerequisites; Bun producers also wait for selected JS package
  preparation. Python/JS package tasks wait for selected tool/runtime setup.
  Order-only edges preserve artifact reuse without depending on all of `PREP_ALL`.
- [x] Finish the module-wide prerequisite/config audit, including remaining
  prep-generated configuration outside the covered Bun pipeline. Bun, Tidy,
  `xsltproc`, and archive utility snapshots fingerprint reported version text.
  Trailing order-only prep guarantees recipe ordering, not deferred source/config
  discovery; the audit maps every file producer to file-level config barriers
  (see `docs/ref-runtime.md`).
- [x] Observe JS package/compiler configuration after package prep for direct TS
  build/dist, browser/debug/server, CSS-as-JS and Squint producers. A shared private
  path/digest artifact separates intentional prep tasks from compiler freshness.
  Parallel fake-package fixtures cover clean config creation, unchanged repeats,
  preserved-timestamp edits, additions/removals, Squint-only changes, failed prep
  and missing/linked state. No unrelated `PREP_ALL` action is demanded.
- [x] Make source/dependency discovery happen after prerequisite provisioning where
  needed; a first clean invocation must not require a second run to find new inputs.
  Fake GitHub provisioning confirms both Python distribution membership and default
  OpenCode skill discovery observe a newly cloned dependency in the same invocation.
- [x] Track relevant manifests, lockfiles, configuration, scripts, source membership,
  and produced siblings. The default JS inventory tracks `bunfig.toml`, `.npmrc`,
  and root `tsconfig*.json`/`jsconfig*.json`; standalone Squint/CSS-as-JS also track
  Bun project settings; Squint tracks `CLJS_CONFIG`; the AWS install artifact groups
  its CLI/completer links; archives track the manifest and member modes. Source
  membership recomputes from the typed inventories on every invocation. Bun, Tidy,
  `xsltproc`, and archive utilities are fingerprinted by reported version text, not
  executable bytes; managed downloads/installations continue to use explicit pins.
- [x] Replace remaining opaque bulk copies or stamps with declared artifacts where
  practical. The audit found no recursive tree copy or success stamp: copies are
  per-file declared artifacts, version snapshots record probe output rather than
  success, and private ownership records are bookkeeping. Vendor-owned checkouts
  and installer trees stay vendor-managed by design.
- [x] Verify managed downloads/installations react to pin changes without
  needlessly repeating on prep: fake mise/tool fixtures cover pin changes and
  unchanged reuse; AWS updates remain explicitly requested.
- [x] Keep loading, graph inspection, and dry-run free of install, deletion, secret,
  and publication effects.

**Done when:** Parallel execution respects prerequisites. Clean builds, no-op
repeats, metadata-only touches, content changes with preserved timestamps, source
addition/removal, config changes, and missing sibling outputs behave predictably.

### PT-07 — Restore tool, mise, GitHub, and manifest-driven preparation

Reference: Make `tools/`, `mise/`, `github/`; Kame matching modules.

- [x] Make `USE_TOOLS` prepare requested whitelist packages as well as the three
  vendored binaries; preserve package-manager and alias selection with useful errors.
- [x] Wire manifest-triggered `checkout --missing` through a compatible pin and
  fail-closed capability check. Fake tools cover `.gitdeps`/`.jjdeps` precedence,
  explicit manifest/binary overrides, edits/removal, first-invocation discovery,
  no-op download reuse, preservation of existing paths, and failure propagation.
  The help probe uses an empty manifest; never fall back to ordinary checkout.
- [ ] Validate real pinned git-deps Git/JJ interoperability and dirty, detached,
  symlinked/development checkout preservation. Fake path fixtures validate the SDK
  boundary, not actual vendor checkout semantics.
- [x] Restore automatic GitHub provisioning through `USE_GITHUB` or a documented
  replacement contribution. Keep the explicit `github-install spec=...` command.
- [x] Define safe revision pinning for new and existing GitHub checkouts. The old
  rule parsed revisions without applying them; do not copy that bug or force a
  checkout over user work. Diagnose conflicting repositories sharing a destination.
- [x] Use managed/overridden mise for actual recipes; separate binary installation,
  project tool installation and explicit `mise-trust`. Fake managed installation
  and direct-artifact execution validate ordering and reuse.
- [x] Cover project-local root/dot/local/environment/directory/fragment config and
  `.tool-versions` discovery, inherited environment selection, disabled inventory,
  explicit trust calls/failures, and prep alias with fake mise. Compiler inputs
  track inventoried config content, including preserved-timestamp edits.
- [x] Stage managed mise installation before atomic publication. Fake installers
  cover pin forwarding/change/reuse, failed download/partial installer, empty,
  nonexecutable and symlink output while preserving a good binary without temp leaks.
- [ ] Validate real mise configuration precedence/trust, interpreter/platform
  installers and downloaded binary versions/integrity independently of fake CLI
  evidence. Newer mise may trust implicitly during install/exec; the SDK's lack
  of an automatic `trust` call is not an enforced vendor security policy.
- [x] Honor version settings and supported command overrides. Check downloads,
  failures, aliases, executable permissions, and platform support without pretending
  that a pin alone is an integrity check. Fake fixtures cover pin forwarding/change,
  unchanged reuse, download/partial failures, configured and explicit managers,
  alias linking, and executable modes. Vendor installer/platform behavior and true
  integrity remain in the open items above; a pin identifies content, not trust.

**Done when:** Harmless fake installers prove prep selects the requested tools,
honors pins, and resolves aliases. Disposable checkout fixtures prove repeat prep
preserves user work and provisions only missing dependencies.

**Existing evidence:** Real local Git fixtures cover fresh tag pinning, dirty,
detached and symlinked checkout preservation, remote/pin mismatch, failed clones,
and nested directories that are not repository roots. Manifest-driven git-deps
coverage is separate: SDK protocol fixtures are fake; real vendor integration
remains open. The published pin's source was inspected for `--missing` support;
pinning and source inspection are not download-integrity verification.

## P1 — Complete language and asset modules

### PT-08 — Python

- [x] Restore the useful `USE_PYTHON` installation workflow with supported package
  and version syntax, not the old broken stamp/parser details.
- [x] Preserve source/dependency import paths for tests, checks, and shells.
- [x] Inventory dependency files/package data as declared artifacts; reject
  project/dependency destination collisions. Removed files leave `DIST_ALL` and
  archives; no untracked recursive tree copy is used by `py-dist-deps`.
- [x] Provide explicit `py-dist-prune` using receipts recorded at copy creation.
  Unchanged stale files are removed; modified/replaced/unmanaged files, links,
  linked parents and other roots are preserved. Conflicts return nonzero;
  malformed records prevent all pruning. Native `do clean` is unchanged and
  historical copies without receipts are never adopted automatically.
- [ ] Extend crash/interruption, concurrent non-SDK edits and platform recovery
  coverage; validate real uv/pytest/package-install interoperability. Quarantined
  user changes and interrupted unrecorded outputs require explicit review.
- [x] Dereference file/link-chain, package-directory and development-checkout
  sources into regular copies. Real Python imports/data work with source trees
  unavailable; no-op copies reuse and target content/mode edits are observed.
  Dangling/nonregular links fail; cyclic/deep directory links fail at Kame/host
  limits rather than yielding a successful incomplete inventory.
- [x] Retain Ruff, ty, Bandit, pytest, and the corrected formatting behavior; ensure
  supported options/interpreter settings actually control commands.

**Done when:** A project imports its own and dependency packages during tests and
ships a usable distribution outside the checkout. Dependency edits/removals are
reflected, and an empty Python project does not install/run irrelevant tooling.

### PT-09 — JavaScript and TypeScript

- [x] Restore individual module contributions to build and distribution phases,
  including the missing plain-JS distribution producer. Do not require a bundle
  entry to distribute a module library.
- [x] Include bundle/server outputs in distribution and retain direct debug bundle
  commands/external flags. Fake tools validate all three direct producers.
- [x] Declare bundle/debug/server sidecars as grouped outputs. Fake CLI fixtures
  cover CSS/maps/assets, archive membership, missing-sibling regeneration, reuse,
  asset input edits, collisions and failed/extra/missing/nonregular staged output.
  Exact declared-set validation precedes publication; unknown emitted files fail.
- [ ] Validate real Bun emission/naming/source-map/server interoperability and
  dynamic hash-named output workflows. Extend publication I/O/cancellation cases;
  staging validation is not a transactional whole-group replacement. Physical
  stale sidecars remain until reviewed; archive exclusion is not deletion.
- [x] Provide `USE_NODE` Bun package preparation with typed scoped/versioned specs,
  empty-selection no-op and failure propagation before consumers.
- [ ] Validate real Bun package interoperability; the standalone Bun disposition is
  documented (no SDK installation; use mise, `PATH`, or `JS_BIN`).
- [x] Select the actual `typescript` package for both project typecheck entry
  points instead of an unqualified `bun x tsc`. Strict fake CLI fixtures cover
  wrappers, Biome ordering/failure, compiler failure blocking a check gate,
  prep-created config, failed prep, empty/configless cases and pure inspection.
- [x] Make entry/output/build/dist-path overrides usable; choose entry precedence
  deliberately when both TS and JS conventional entries exist.
- [x] Clarify actual `JS_RUNTIME` support and command aliases. Do not advertise
  runtime switching when commands always invoke Bun. Preserve useful configuration
  introspection formerly exposed through `js-info` or document its replacement.

**Done when:** Clean module-only, bundle, debug, and server consumers produce the
declared artifacts through the relevant phase. JS, TS, package/config changes and
missing sidecars invalidate the right work; dist does not depend on a prior build.

### PT-10 — ClojureScript

Reference: Make `cljs/config.mk`, `cljs/rules.mk` use declared grouped outputs.

- [x] Restore legacy `SOURCES_CLJS` selection alongside shared `SOURCES_CLJS`, with
  configured source/build roots and one mapping for dotted/bare extensions.
  Fake CLI fixtures cover selection precedence, spaced/nested inputs, empty sets,
  selected/unselected edits, invalid roots/extensions and unchanged reuse.
- [x] Retire arbitrary `CLJS_CONFIG` selection with an agreed equivalent:
  `CLJS_CONFIG` now names the tracked Squint configuration (default `./squint.edn`)
  while Squint itself reads the project-root file. Selecting a different file is
  a Squint concern, not an SDK path setting.
- [x] Track `squint.edn` (or the selected configuration) and actual output files.
  The current always-run `cljs-check`/`cljs-build` task does not replace Make's
  grouped outputs or checks for missing emitted files.
- [x] Resolve the intended JS/tool runtime dependency rather than hardcoding an
  unrelated Bun invocation or requiring every module to be loaded.

**Done when:** Changed config and missing `.mjs`/configured-extension outputs
trigger compilation; unchanged builds reuse outputs. Downstream JS/web work can
depend on concrete compiled artifacts, and empty source sets are harmless.

### PT-11 — Shell

- [x] Preserve source-set override capability (`SOURCES_SH` / `SH_AUDIT_SOURCES` or
  equivalents), formatter/auditor options, and correct tool preparation.
- [x] Keep shell tests runnable independently of selecting the source-linting
  module, or document that migration explicitly: Make's std test recipe ran them.
- [x] Decide whether test execution remains fail-fast or collects failures. Preserve
  the chosen behavior and summary without losing a nonzero final result.

**Done when:** Source-only, tests-only, empty, and failing shell consumers behave
as documented; tool failures cannot produce a successful check/test result.

### PT-12 — Web assets, runtime tree, and bundles

- [x] Restore deliberate runtime-tree contributions for HTML, XML, XSLT, CSS,
  JS/compiled TS, and JSON without bringing back overly broad `run/%` rules.
- [x] Restore distribution membership/producers for JS modules, JSON, data, static
  files, compiled CSS, and XML-derived pages. Define HTML/XML and authored/compiled
  CSS collision policy explicitly rather than dropping an entire source category.
- [x] Link declared bundle CSS and explicit published project styles into bundle
  pages. `WWW_BUNDLE_STYLES` rejects undeclared files; minified/server sidecars
  join distribution, while debug bundles stay explicitly requested.
- [x] Restore an explicit `www-bundle-debug` page mode, reusing the source index,
  unminified group and selected styles. Fake tools cover opt-in distribution/
  archive membership, simultaneous page modes, missing sidecar regeneration,
  unchanged reuse, compiler failure, authored-page preservation and Pages roots.
- [ ] Complete real standalone CSS/bundle compiler integration. The legacy
  `WWW_DIST_MODE` is retired for the typed `WWW_BUNDLE` / `WWW_BUNDLE_DEBUG` flags
  and the replacement is documented; real compiler output (hashed names, maps,
  vendor CSS) remains under the Bun integration item in PT-09.
- [x] Derive bundle/style page URLs from configured artifacts with one index
  producer. Fake Pages checks require all selected styles inside the deployment
  root; source category/group collisions fail rather than override ownership.
- [x] Accept only Tidy's documented warning status; reject fatal output even if it
  is nonempty. Preserve safe output publication/cleanup for failed transformations.
- [x] Prepare server assets before serving; honor `WWW_SERVE_PATH`, `WWW_PORT`,
  interpreter, and import context in both extra and standard-server branches.
  `service www-run : run` prepares the runtime tree, and fake interpreters observe
  spaced paths, port arguments/environment and project/dependency import paths.
  The helper's declaration is not a readiness claim; live service
  readiness/cancellation stays under PT-15.

**Done when:** A clean representative web distribution contains every referenced
asset and supported category. A runtime plan contains the required files. Fake
tools cover warning/fatal statuses; actual server lifecycle checks require separate
authorization and must not be started as part of this documentation task.

## P1 — Complete infrastructure and integration modules

### PT-13 — Terraform

- [x] Synchronize source/variable files before every operation that uses the copied
  workspace. Include additions/removals while preserving state and provider data.
- [x] Support ordered tracked backend files/raw configuration, variable-file
  layering, actual workspace creation/selection and explicit AWS environment
  context through `TF_ENV`, without automatic tenancy mapping or login.
- [x] Record the retirement of backend generation/provisioning parity. Consumers
  declare backend blocks and provide configuration explicitly through
  `TF_BACKEND_FILES`/`TF_BACKEND_CONFIG`; the generated `backend.hcl` and its
  identity-derived bucket/lock-table names are not ported. `TF_DYNAMODB_NAME`
  remains only as a compatibility value.
- [x] Implement `tf-workspace`, `tf-reinit`, `tf-unlock`, `tf-import`, destroy-plan,
  schema/info and JSON output mode. Do not port `td-*` typos.
- [x] Provide explicit always-refresh `tf-export` for private output JSON/quoted
  shell files and `kind=schema` for provider JSON. Sensitive outputs are omitted
  from shell exports; JSON retains them. Per-file publication is not transactional.
- [x] Preserve noninteractive policy, explicit unlock confirmation, actionable
  missing-init errors and failure statuses; no implicit retries or approvals.
- [x] Provide private opt-in operation logging with phase/status metadata, streamed
  stdout/stderr and preserved producer failure. Reject invalid log destinations;
  never log export-file payloads. Default behavior remains unlogged.
- [x] Complete broader logging I/O/cancellation/recovery/concurrency validation.
  Invalid destinations fail before the CLI; SIGTERM interrupts the streamed
  producer with no success status and an appendable file; a killed producer is
  recorded as `status=137`; concurrent invocations append both phases. Log
  retention/rotation is consumer-managed, not an SDK guarantee.
- [x] Clarify `TF_FLAGS` placement/meaning and keep backend state separate from
  source cleanup. `tf-clean` removes only manifest-owned copied sources, preserving
  state, providers and unrelated files.

**Done when:** A fake Terraform CLI records current copied sources, selected
workspace/backend, variables, endpoint context, flags, and statuses for each
operation. State survives source reconciliation. No real plan/apply/destroy runs
are necessary for these checks.

### PT-14 — AWS

- [x] Preserve usable SSO and static/compatible-provider shell contexts, including
  session token, profile, region, endpoint, and intended identity exports.
- [x] Provide a clear migration from `AWS_ENV_<tenancy>_<environment>` mappings to
  explicit account/region/role settings or a supported structured mapping.
- [x] Connect authentication and installed CLI prerequisites where required. An
  `aws-sso-auth` task that invokes `run/bin/aws` must not assume it was installed.
- [x] Prefer supported CLI credential/profile mechanisms over parsing cache JSON
  or evaluating generated exports. Do not reproduce the old static-login branch's
  early exit from the enclosing shell workflow.
- [x] Fake-check Linux x86_64/aarch64 installation, explicit `aws-update`, command
  links/version checks, staged archive failure preservation and extraction cleanup.
  Reject unsupported hosts/architectures before download and preserve unmanaged
  executable paths. External `AWS_BIN` paths remain user-managed.
- [ ] Validate real vendor installation/runtime/integrity, broader partial-update
  recovery/concurrency, and managed macOS installation. Current macOS use requires
  an externally installed `AWS_BIN`; it never downloads a Linux installer.

**Done when:** Fake AWS commands verify both authentication modes, exported
nonsecret context, and tool preparation. Real credential/cache contents are neither
read nor logged; any live authentication check requires separate authorization.

### PT-15 — Cloudflare

- [x] Implement the advertised Wrangler command override and consistent tool
  preparation, with an explicit mapping for `cloudflare-start-wrangler` to
  `cloudflare-dev`.
- [x] Define login as an explicit interactive operation rather than silently
  assuming a missing old login stamp means users must authenticate on every run.
- [x] Define whether deploy builds its inputs or requires an already prepared
  directory, validate that contract, and honor the configured Pages path.
- [ ] Verify service readiness/cleanup and port handling independently of syntax.

**Done when:** A fake Wrangler command proves overrides, paths, prerequisite
selection, and failure propagation. No real login, server, or deployment is used
for routine parity validation. Do not recreate stale deployment-success stamps.

### PT-16 — OpenCode

- [x] Restore selected dependency-provided skills (`deps/*/docs/skills/*`) as well
  as SDK skills, including `.opencode` and `.agents` destinations and collision
  policy. Decide how dependency skills are selected by default.
- [x] Account for `OPENCODE_RULES`, agents, available-item listing, and configured
  source roots. Validate missing selections instead of leaving dangling links.
- [x] Reconcile prep's old install/setup verification with the new explicit install
  task. If automatic installation is intentionally removed, document the migration
  and check the selected contract clearly.
- [x] Reconcile obsolete managed links only during explicit execution and only
  with ownership evidence; never restore deletion during module loading.

**Done when:** Disposable SDK/dependency assets produce complete selected trees,
missing selections fail usefully, and deselection leaves unrelated user content
untouched. Repeated prep is safe and CLI availability follows the declared policy.

### PT-17 — Application deployment scripts

- [x] Derive sources/distribution outputs from `APPDEPLOY_SCRIPTS` rather than the
  hardcoded env/run/check list, honoring configured source/dist roots.
- [x] Define missing-script and executable-permission behavior; preserve the useful
  convention without automatically distributing every shell script.

**Done when:** Adding/removing a selected script changes the declared artifact set,
copies the intended file, and never silently includes an unselected script.

## P1/P2 — Finish core distribution and consumer deliverables

### PT-18 — Archives, diagnostics, shell context, and cleanup

- [x] Restore useful gzip/bzip2/xz archive selection and compression-level behavior,
  including direct-format commands or documented replacements. Honor archive paths.
- [x] Reconcile revision-bearing archive names with stable output paths. Allow an
  explicitly supplied pure revision/version value if needed; do not run Git/date
  during output registration.
- [x] Archive only the intended distribution set, exclude archives themselves,
  preserve required permissions/link semantics, and define reproducibility beyond
  `--mtime=@0` (ordering, ownership, compression metadata). Handle empty/failing
  archive cases without accepting partial outputs or leaking temporary resources.
- [x] Validate `help-vars` source/default listing across std, selected typed/text
  module lists and CLI overrides without evaluating consumer/secret definitions.
- [x] Make `dist-info` observe current files/missing/link/non-file members without
  prep or producer demand. Validate literal project/dependency/import shell paths,
  identity overrides, CMD/mise wrapping, failure propagation and real Bash startup
  in an isolated pseudo-terminal. The default terminal boundary needs POSIX Python;
  scripted `PROJECT_SHELL` overrides remain possible without a controlling terminal.
- [ ] Broaden platform coverage for the terminal checks. POSIX pty Ctrl-C
  cancellation, Ctrl-Z stop, `fg` recovery and `exit 0` completion are covered;
  macOS/other platforms and longer job-control lifecycles remain unverified.
  Native graph/value inspection/watch is retained rather than reimplemented, and
  diagnostics never evaluate secret-bearing definitions.
- [x] Preserve the distinction between `run` preparing files and explicit services
  starting servers. Describe authored cleanup versus engine ownership cleanup.

**Done when:** Each supported archive contains the expected files and permissions,
fails cleanly, and meets the stated identity/reproducibility contract. Help and
shell context match real supported configuration, not inert or removed settings.

### PT-19 — Audit standalone public helpers and installed data

- [x] Restore standalone `bin/sdk-font-web` with configured source/destination/CSS
  paths, explicit-file CSS mode and a native-argv FontForge boundary. Fake-vendor
  fixtures cover complete batch staging, CSS formats/escaping/URLs, selected-only
  membership, failures, links/collisions, no-op publication and independent use.
  Existing EOT CSS is retained; unsupported EOT generation is not copied as a
  successful default. Real conversion/rendering/platform recovery remains open.
- [x] Restore standalone `bin/sdk-meta` without the old shell loader, retaining
  license/committed-date headers and literal Make settings while adding Kame/Kash
  source/settings support and a non-writing check. Real local Git fixtures cover
  staged/unborn and existing history, path selection, preserved bodies/modes,
  idempotence, unsafe/invalid inputs, failures and simulated source edits. No
  commits are created; broader crash/concurrency/platform recovery stays open.
- [x] Restore standalone `bin/sdk-collate` with XML/JSON/template extraction,
  configurable caller-relative paths and one merged JSON result for CSV inputs.
  Real Python CLI fixtures cover Unicode/quoting, selectors, template IDs, stable
  deduplication, malformed/late inputs, source preservation and copied use.
  Large corpora, concurrent edits and non-POSIX platforms remain unverified.
- [x] Restore standalone `bin/sdk-symbols` with stable sorted rows, explicit ctags
  execution, common import/export aliases and fail-closed publication. Disposable
  CLI fixtures cover recursive/deduplicated selection, links and failures; real
  ctags/complex-syntax interoperability stays open.
- [x] Restore `bin/sdk-symbols.sh` as a compatibility entry point colocated with
  `sdk-symbols`, without a second parser or legacy shell loader. Copied-pair and
  symlink fixtures cover identical argv/output/status, missing companions, legacy
  executable overrides and rejection of serialized shell prefixes. The primary
  helper's selection and unverified vendor/platform limits apply to both names.
- [x] Restore standalone `bin/sdk-typecheck` with caller-relative inputs, explicit
  project/Bun overrides, private selected-root configuration and preserved compiler
  failures. Fake-compiler checks cover quoting, cleanup and independent copied use;
  real Bun/TypeScript/project-reference interoperability remains unverified.
- [x] Restore standalone `bin/sdk-font-anonymize` with legacy naming/CLI behavior,
  WOFF2 discovery, disposable binary-font/CSS fixtures, conflict/link preservation
  and no sibling-checkout runtime dependency. Font internals/rendering and broader
  platform/concurrent-edit behavior remain unverified; other helpers stay deferred.
- [x] Inventory `bin/sdk-meta`, `sdk-symbols`, `sdk-symbols.sh`, `sdk-typecheck`,
  `sdk-font-anonymize`, `sdk-font-web`, and `sdk-collate`. Decide separately whether
  to ship them unchanged, adapt them, or explicitly retire them. All seven are
  available adaptations in `bin/`; the symbols wrapper installs with its primary.
- [x] Inspect documented consumer usage before declaring a helper unnecessary
  merely because the module graph does not call it. Do the same for public shell
  libraries/prompt/install support under the old `src/sh` tree. The survey found
  internal Make uses, a rewritten standalone entry point, and one shipped skill
  that documented the absent loader; that skill is corrected. No helper is retired
  for lack of a graph reference, and the shell libraries stay deferred.
- [x] Compare installed `etc` configuration, agents, skills, and other shipped
  data; port intentional defaults without recreating recursive accidental copying.

**Done when:** Each public deliverable has a known compatibility/replacement/
retirement outcome and installation path. No hidden dependency on the sdk.mk
checkout remains in a supposedly standalone consumer.

### PT-20 — Publish migration guidance and representative validation

- [x] Add a minimal Kame consumer example equivalent to the old hello-python
  example, plus JS/web and infrastructure command examples where supported.
- [x] Reconcile README and porting notes with actual behavior: SDK_PATH defaults,
  source-relative includes, source/CLI overrides, named arguments, version policy,
  Bash boundaries, secret consumption, and platform/tool requirements.
- [x] Maintain an explicit feature disposition list: restored, replaced, retired,
  deferred, or unverified. Link deferred language work to the improvement docs;
  do not confuse a parser failure with an intended SDK scope change.
- [x] Run agreed consumer acceptance checks in disposable workspaces. Add no unit
  tests without explicit authorization; parser success and graph plans are not
  evidence that vendor workflows work.

**Done when:** A consumer can migrate from the documented sdk.mk conventions without
guessing at missing behavior. All retained capabilities have recorded outcome
checks, and deferred/retired features are visible before adoption.

## Suggested execution order and final acceptance

1. **Safety:** PT-01 through PT-03 before any real release, secrets, or destructive
   preparation operation.
2. **Foundation:** PT-04 through PT-07 so module work shares a stable configuration,
   tool, environment, scheduling, and artifact contract.
3. **Vertical workflows:** PT-08 through PT-17, starting with the actual consuming
   projects rather than adding unused abstractions.
4. **Delivery:** PT-18 through PT-20, with migration evidence recorded alongside the
   corresponding implementation rather than postponed until the end.

Validate at least these scenarios with harmless/fake tools where possible:

| Scenario | Required outcome |
| --- | --- |
| Fresh checkout, selected modules, nondefault roots | One invocation prepares required tools/files and produces complete declared outputs |
| Repeat invocation | Reusable work skips; intentional tasks rerun; no repeated destructive preparation |
| Parallel jobs | No check/build races tool installation, configuration, or source synchronization |
| Source/config/dependency edit, addition, removal | Correct producers rerun; no silently stale packaged/runtime files |
| Missing sibling output or external dependency | Regeneration or actionable failure, not a false cache hit |
| Tool failure, allowed warning, cancelled pipeline | Correct status policy; no successful partial artifact or orphaned owned process |
| User configs, unrelated VCS changes, development dependency checkout | Preserved unless explicitly selected for modification |
| Clean distribution and simulated release | Closed asset set, matching version/revision, gates before publication |
| Module subset or empty source set | No undefined cross-module assumptions or unrelated tooling work |

This document authorizes no execution: do not read real secrets, install packages,
start a web server, commit changes, push tags, or deploy during documentation work.
Use existing automation for any later authorized secret operation; ask the user to
start servers and supply their URL for live checks. Finishing this port means
validated, explicitly scoped workflow equivalence, not identical syntax or counts.
