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
in `automation/acceptance.sh` (native C 0.3.1, `e947f018b8a5`). Unchecked items
include incomplete validation, not only missing code. No whole-module parity or
retirement is inferred from an individual checkmark; see `VALIDATION.md` for scope.

## Parity map

The Make reference for each module is `../sdk.mk/src/mk/sdk/<module>/`; the Kame
implementation is `src/km/sdk/<module>.kmk`. This map summarizes remaining work;
the linked validation document distinguishes fake-tool checks from live workflows.

| Area | Current gap or verification needed | Work items |
| --- | --- | --- |
| Bootstrap / consumer API | Compatible Kame installation, honest overrides, project extension migration | PT-04, PT-05, PT-20 |
| `std` | Preparation ordering, environment composition, help/config discovery, archive and cleanup contracts | PT-02, PT-05, PT-06, PT-18 |
| `tools` | Whitelist prep validated; manifest, installer/platform and integrity matrix remains | PT-07 |
| `mise` | Managed invocation validated; installer, trust and config-selection matrix remains | PT-07 |
| `github` | Prep and preservation validated with fake Git; real revision fixtures remain | PT-07 |
| `py` | Import paths and declared copies restored; installation, symlinks and stale-file reconciliation remain | PT-08 |
| `js` | Module/bundle membership restored; emitted sidecars and real package/compiler validation remain | PT-09 |
| `cljs` | Outputs/config reuse and source/extension overrides validated with fake compiler; arbitrary config selection remains | PT-10 |
| `sh` | Source override migration, tool prerequisites, explicit failure-reporting policy | PT-11 |
| `www` | Runtime/categories, collisions, bundle pages and Tidy statuses validated; complete bundle/styles and lifecycle remain | PT-12 |
| `tf` | Fresh workspace sources, backend/variables/authentication, operational targets | PT-13 |
| `aws` | SSO/static shell behavior, credential/endpoint context, installer completeness | PT-14 |
| `cloudflare` | Actual command override, tool preparation and deploy-input contract | PT-15 |
| `opencode` | Dependency skills, rules, prep/setup behavior and owned-link reconciliation | PT-16 |
| `appdeploy` | Selected membership, missing scripts, roots and permissions validated | PT-17 |
| `release` | Core gates/revision/version policy validated; broader mutation/cancellation cases remain | PT-01 |
| `secrets` | Typed fake-value transport and private Bash export validated; real retrieval intentionally untested | PT-03 |
| Standalone helpers / examples | Explicit migration or retirement of public deliverables | PT-19, PT-20 |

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

- [ ] State the supported Kame build/backend and bootstrap instructions. The
  reviewed baseline is `0.3.0 (e8c214f00fd0; development; release; C)`.
- [x] Replace three-index `CMD` expansion with arbitrary argv-prefix composition
  supported by that baseline, or explicitly pin a build implementing the documented
  `$...CMD` form. Do not assume it works: the reviewed binary rejects it.
- [x] Use correct per-rule metadata placement, `target : ; [...]`, where needed.
  Parser support is verified; environment and shell behavior still need execution
  validation. Avoid carrying the earlier incorrect before-colon syntax as a blocker.
- [x] Keep argv, environment, and document generation typed. Where logging/cleanup
  needs an external script today, author that boundary explicitly and track it.

**Done when:** A consumer can install the stated toolchain and run the documented
examples. Prefixes of different lengths work without shell serialization or
indexed assumptions. No SDK correction waits unnecessarily for a new language.

### PT-05 — Make configuration, module selection, and environment honest

Reference: Make `sdk.mk`, `std/config.mk`, `std/lib.mk`; Kame `sdk.kmk`, `std.kmk`.

- [ ] Honor `PATH_SRC`, `PATH_TESTS`, `PATH_DEPS`, `PATH_BUILD`, `PATH_RUN`, and
  `PATH_DIST` in discovery, producers, commands, and cleanup, or retire each setting
  explicitly. Reconcile package/archive/module-specific path settings as well.
- [ ] Audit every public symbol: use `?=` for source-configurable defaults, document
  derived values, remove inert options, and explain literal-string CLI overrides.
- [ ] Provide the useful equivalent of dependency bin/Python/module path composition
  (`DEPS_*`, `ENV_PATH`, `ENV_PYTHONPATH`) for consumers that rely on it. Define which
  identity/context values child commands and interactive shells receive.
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

- [ ] Encode real tool/config prerequisites directly, and use sequence groups for
  true prep-before-work barriers. Flat sibling prerequisites do not imply order.
- [x] Make source/dependency discovery happen after prerequisite provisioning where
  needed; a first clean invocation must not require a second run to find new inputs.
- [ ] Track relevant manifests, lockfiles, configuration, scripts, source membership,
  and produced siblings. Do not treat mise/Bun subprocesses as automatically tracked.
- [ ] Replace opaque bulk copies or stamps with declared artifacts where practical.
  Verify managed downloads/installations react to pin changes and do not needlessly
  repeat on every prep under the chosen freshness contract.
- [x] Keep loading, graph inspection, and dry-run free of install, deletion, secret,
  and publication effects.

**Done when:** Parallel execution respects prerequisites. Clean builds, no-op
repeats, metadata-only touches, content changes with preserved timestamps, source
addition/removal, config changes, and missing sibling outputs behave predictably.

### PT-07 — Restore tool, mise, GitHub, and manifest-driven preparation

Reference: Make `tools/`, `mise/`, `github/`; Kame matching modules.

- [x] Make `USE_TOOLS` prepare requested whitelist packages as well as the three
  vendored binaries; preserve package-manager and alias selection with useful errors.
- [ ] Restore manifest-triggered git-deps provisioning and missing-dependency
  checkout for `.gitdeps` / `.jjdeps`. Preserve dirty, detached, symlinked, or
  development checkouts instead of forcing revision changes.
- [x] Restore automatic GitHub provisioning through `USE_GITHUB` or a documented
  replacement contribution. Keep the explicit `github-install spec=...` command.
- [x] Define safe revision pinning for new and existing GitHub checkouts. The old
  rule parsed revisions without applying them; do not copy that bug or force a
  checkout over user work. Diagnose conflicting repositories sharing a destination.
- [ ] Make the managed mise binary discoverable by actual recipe invocation; separate
  installing mise from trusting/installing project-configured tools. Cover supported
  config filenames and document any explicit trust step.
- [ ] Honor version settings and supported command overrides. Check downloads,
  failures, aliases, executable permissions, and platform support without pretending
  that a pin alone is an integrity check.

**Done when:** Harmless fake installers prove prep selects the requested tools,
honors pins, and resolves aliases. Disposable checkout fixtures prove repeat prep
preserves user work and provisions only missing dependencies.

## P1 — Complete language and asset modules

### PT-08 — Python

- [x] Restore the useful `USE_PYTHON` installation workflow with supported package
  and version syntax, not the old broken stamp/parser details.
- [x] Preserve source/dependency import paths for tests, checks, and shells.
- [ ] Replace `py-dist-deps`' untracked tree copy with complete dependency-file
  inventory/output ownership, collision policy, and handling of removed sources.
- [ ] Reconcile symlink semantics: Make's Python copies dereference sources, while
  `cp -a` can preserve links into an unavailable development checkout.
- [x] Retain Ruff, ty, Bandit, pytest, and the corrected formatting behavior; ensure
  supported options/interpreter settings actually control commands.

**Done when:** A project imports its own and dependency packages during tests and
ships a usable distribution outside the checkout. Dependency edits/removals are
reflected, and an empty Python project does not install/run irrelevant tooling.

### PT-09 — JavaScript and TypeScript

- [x] Restore individual module contributions to build and distribution phases,
  including the missing plain-JS distribution producer. Do not require a bundle
  entry to distribute a module library.
- [ ] Add bundle/server outputs to the intended distribution set. Preserve debug
  bundle commands and external-module flags; declare or discover emitted sidecars.
- [ ] Restore useful npm/Bun package preparation (`USE_NODE` or a documented
  replacement). Correct old mismatched installer target names rather than copying
  them; decide whether standalone Bun installation remains supported.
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

- [ ] Restore `CLJS_CONFIG`, source selection, extension/output mapping, and useful
  build-path settings, or document explicit equivalents.
- [x] Track `squint.edn` (or the selected configuration) and actual output files.
  The current always-run `cljs-check`/`cljs-build` task does not replace Make's
  grouped outputs or checks for missing emitted files.
- [x] Resolve the intended JS/tool runtime dependency rather than hardcoding an
  unrelated Bun invocation or requiring every module to be loaded.

**Done when:** Changed config and missing `.mjs`/configured-extension outputs
trigger compilation; unchanged builds reuse outputs. Downstream JS/web work can
depend on concrete compiled artifacts, and empty source sets are harmless.

### PT-11 — Shell

- [x] Preserve source-set override capability (`SH_SOURCES` / `SH_AUDIT_SOURCES` or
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
- [ ] Restore useful module/bundle distribution modes, standalone CSS generation,
  project styles, and debug page generation, or document agreed replacements.
- [ ] Make generated page URLs match bundle/style locations. Reconcile the special
  `index.html` producer with ordinary tidied HTML ownership.
- [x] Accept only Tidy's documented warning status; reject fatal output even if it
  is nonempty. Preserve safe output publication/cleanup for failed transformations.
- [ ] Prepare server assets before serving; honor `WWW_PATH`, `PORT`, interpreter,
  and import context in both extra and standard-server branches. Verify actual
  service readiness/cancellation separately from parsing its declaration.

**Done when:** A clean representative web distribution contains every referenced
asset and supported category. A runtime plan contains the required files. Fake
tools cover warning/fatal statuses; actual server lifecycle checks require separate
authorization and must not be started as part of this documentation task.

## P1 — Complete infrastructure and integration modules

### PT-13 — Terraform

- [x] Synchronize source/variable files before every operation that uses the copied
  workspace. Include additions/removals while preserving state and provider data.
- [ ] Restore useful backend generation/configuration, variable-file layering,
  workspace creation/selection, and AWS endpoint/authentication context. Directory
  naming alone is not Terraform workspace selection.
- [ ] Account for `tf-workspace`, `tf-reinit`, `tf-unlock`, `tf-import`, destroy-plan,
  schema/info, and generated JSON/shell outputs: implement supported equivalents
  or record explicit retirements. Do not port `td-*` typos.
- [ ] Preserve controlled logging, noninteractive policy, actionable missing-init
  errors, and bounded deliberate recovery. Logging must preserve producer failure.
- [x] Clarify `TF_FLAGS` placement/meaning and keep backend state separate from
  source cleanup. Current `tf-clean` removes the whole workspace; old cleanup was
  narrower, so destructive behavior needs an explicit documented contract.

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
- [ ] Verify supported Linux/macOS installation, update behavior, command path,
  cleanup, and failure reporting; unsupported hosts should not download an
  unrelated installer before reporting the problem.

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
- [ ] Restore useful config discovery (`help-vars` replacement), source/value
  inspection, distribution summaries, and shell runtime context. Keep native graph
  inspection/watch rather than reimplementing `print-%`, `def-%`, or `live-%`.
- [x] Preserve the distinction between `run` preparing files and explicit services
  starting servers. Describe authored cleanup versus engine ownership cleanup.

**Done when:** Each supported archive contains the expected files and permissions,
fails cleanly, and meets the stated identity/reproducibility contract. Help and
shell context match real supported configuration, not inert or removed settings.

### PT-19 — Audit standalone public helpers and installed data

- [ ] Inventory `bin/sdk-meta`, `sdk-symbols`, `sdk-symbols.sh`, `sdk-typecheck`,
  `sdk-font-anonymize`, `sdk-font-web`, and `sdk-collate`. Decide separately whether
  to ship them unchanged, adapt them, or explicitly retire them.
- [ ] Inspect documented consumer usage before declaring a helper unnecessary
  merely because the module graph does not call it. Do the same for public shell
  libraries/prompt/install support under the old `src/sh` tree.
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
