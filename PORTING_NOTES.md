# Porting notes

Port of `sdk.mk` onto Kame. High-level phases and vendor CLIs are kept. Make metaprogramming is not.

## Layout

- `Makefile.kmk` is this repository. `src/km/sdk.kmk` is the library front door.
- One `.kmk` per module. Make's `config.mk` / `rules.mk` / `lib.mk` split is gone.
- `etc/` stays installed data. It is not Kame source.
- No `.ktmpl` or `.kash` file. Recipes are vendor CLI invocations. A template or Kash script appears when a module has a real document or process graph, not to fill the sketch.
- Standalone helper and shell-library dispositions are listed individually in [HELPERS.md](HELPERS.md). Items not explicitly marked available remain deferred public deliverables, not retired merely because modules do not call them.
- `bin/sdk-font-anonymize` is now available independently of Kame/sdk.mk, with the existing CLI/name hashes and WOFF2 discovery. It retains originals and rewrites staged CSS tokens in place, not font metadata. Conflicting anonymous files and unsafe links fail instead of silently reusing/following them. Copy the executable to a chosen bin directory or run it from the SDK; prep does not globally install it.
- `bin/sdk-typecheck` is also standalone (Python/Bun/installed TypeScript): no fixed checkout layout or old shell loader. Selected files use one private temporary config and one `EOK`/`EFAIL` batch marker; failed compilers return their actual status instead of a successful `EFAIL` print. `--project` selects the base config, `--bun`/`BUN` select one executable (not a shell prefix), and `--no-install --package typescript` prevents implicit installation/wrong-package selection. Missing configuration now fails; `js-typecheck` remains the Kame project-wide task.
- `bin/sdk-symbols` now uses Python plus installed JSON-capable Universal Ctags, not the Node/usage/mise shebang bootstrap. The sorted `PATH;TYPE;NAME` format and basic import/export supplement remain; missing tools, malformed output and failed ctags now fail without a partial stdout list. `--ctags`/`SDK_CTAGS` select one executable path. Recursive scans skip hidden entries/nested links; explicit missing/linked paths fail.
- `bin/sdk-symbols.sh` is restored as a thin compatibility entry point installed
  beside `sdk-symbols`, sharing its selection, output and failure policy rather
  than duplicating parsing. Legacy `CTAGS` is a single executable-path fallback
  behind `SDK_CTAGS`/`--ctags`; serialized mise/shell prefixes are not executed.
  Use an explicit mise wrapper when needed. Copy both executables together.
- `bin/sdk-collate` is standalone Python with the old XML/JSON/template and CSV
  defaults, plus explicit caller-relative input-path overrides. Multiple CSVs
  merge into one JSON object instead of concatenating documents. Malformed inputs
  now fail without partial stdout rather than silently dropping records. Extraction
  is deterministic and preserves the five-column CSV contract; inputs are read-only.
- `bin/sdk-meta` no longer loads legacy shell libraries. Standalone Python/Git
  preserves recognized source metadata and committed dates, adds Kame/Kash
  extensions and literal Kame `LICENSE` settings, and provides `--check` and
  `--license`. It never evaluates project configuration or commits. Source links,
  hardlinks and changed snapshots fail before replacement; ordinary publication
  is per-file atomic, not a multi-file or concurrent-editor transaction.
- `bin/sdk-font-web` is restored with the existing directory-conversion versus
  explicit-file CSS modes, configurable roots and an optional format list. Native
  FontForge argv replaces interpolated filenames, conversion fails closed and
  complete staged batches precede publication. CSS supports existing EOT/WOFF2
  and files across directories. The old unsupported EOT conversion default is
  corrected to WOFF/SVG/TTF; optional WOFF2 needs vendor support. No automatic
  installation, real font conversion or rendering guarantee is claimed.
- Empty NaturalDocs sections are omitted. A module with only rules does not grow blank SYMBOLS and ARTIFACTS banners.

## Consumer model

- Includes are relative to the file that contains them. The SDK cannot search the consumer tree for `src/mk/config.mk`, `*.pre.mk`, or `*.post.mk`.
- Set symbols before `(include ./deps/sdk/src/km/sdk.kmk)`, then append to phase lists.
- Project config/rules are ordinary explicit source-relative includes: include `./project/config.kmk` before the SDK and `./project/rules.kmk` afterward. Developer-local changes can use CLI/`KAME_*` overrides; no filesystem-probing optional include hook is implied.
- `SDK_PATH` is required and must be an explicit path. This repo sets `SDK_PATH = ./`.
- `SDK_MODULES` accepts typed lists or space-separated strings. Use `--set` for a typed list; `--define` replaces a definition with literal text.
- `PATH_SRC`, `PATH_DEPS`, `PATH_BUILD`, `PATH_RUN`, `PATH_DIST`, and `PATH_TESTS` configure roots. Output roots are restricted to explicit project-local paths outside source/dependency/test/VCS trees. Specific module settings remain available.
- There is no git clone while loading. Clone `deps/sdk` yourself.
- The old `setup.mk`/`Makefile.template` bootstrap is replaced by a separately
  installed Kame executable and a consumer `Makefile.kmk` with an explicit SDK
  include. No SDK `Makefile` symlink or automatic Kame download is provided.

## CLI

- `tf-plan@staging` is `kame tf-plan workspace=staging`.
- AWS managed installation is Linux x86_64/aarch64 only; other hosts supply an installed `AWS_BIN`. `aws-install` reuses the cached archive/CLI, while explicit `aws-update` fetches the unpinned latest archive and runs vendor `--update`. Downloads are staged/ZIP-tested and extraction cleaned; vendor tree mutation itself is not transactional. No automatic authentication is added.
- `aws-sso-auth--role@account` is `kame aws-sso-auth account=... role=...`.
- `workspace=auto` means `PROJECT-COMPONENT-ENVIRONMENT-DEPLOYMENT`. Argument defaults are literal text, not references, so the computed name cannot be the default itself.
- `print-%`, `list-%`, `def-%`, and `live-%` are not ported. Use native graph/watch commands and `help-vars` for SDK definition locations. `kame do cat NAME` evaluates a value: never use it to inspect secret-bearing definitions.
- `help-vars` prints selected SDK source expressions, not effective consumer/CLI values. `dist-info` is observational: its authored metadata helper never demands missing producers, unlike a Kame `exists?` check reached during execution. It labels missing/link/non-file members rather than building them.
- `shell` now honors `CMD` and typed `PROJECT_SHELL`, including configured mise, but does not run prep. Default interactive Bash uses a POSIX Python terminal boundary because native task stdin is closed and task process groups start in the background. It requires a controlling terminal and restores the foreground group on normal exit; scripted overrides bypass this boundary. Broader terminal cancellation/job recovery remains unverified.

## Phases

- `PREP_ALL` and the other phase lists are Kame contributions (`+=`), not mutated Make variables.
- `DIST_ALL` contains only explicit files beneath `PATH_DIST`, outside `PATH_DIST_ARCHIVE`. Additional actions use `DIST_TASKS`. Python dependency files have individual artifact rules; archive recipes never recursively package the distribution tree.
- `CLEAN_ALL` is retired. Use `kame do clean` for conservative historical ownership cleanup, not recursive directory deletion.
- Phase names are bare tasks. Reusable work is a file rule. `task` (cached) is unused: the expensive steps already have file outputs.
- `www-run` and `cloudflare-dev` are services. `kame run` does not start them. Make's `run` did not start the server either; it built `RUN_ALL` links.
- Catch-all `run/%` and `%.gz` rules are not ported. They matched too much.
- Direct compiler/transform artifacts prepare selected tools/mise; with JS enabled,
  a shared `PATH_RUN/.sdk/js-config.json` file records post-package-prep configuration
  digests before compiler input discovery. This fixes first-created/changed/removed
  package/compiler configs without making unchanged compilation task-stale. Squint
  and CSS-as-JS share the barrier; standalone no-JS transforms keep order-only tool
  prep. Python/JS package tasks prepare tools before invoking them. These edges
  never pull in unrelated `PREP_ALL` actions. Broader module/tool-version freshness
  and project-specific setup remain explicit prerequisite work under PT-06.

## Corrections

- Archives default to `PATH_DIST_ARCHIVE/PROJECT.tar.*`. A supplied pure `REVISION` adds a suffix; Git/date never run during registration. The Bash boundary normalizes member order, timestamp, numeric ownership and compressor metadata, preserves modes, and atomically publishes successful output.
- Secrets are fetched only by a reached `:env $SECRETS_ENV` consumer. The fake-producer acceptance check preserves whitespace, shell operators and terminal newlines. Optional `secrets-export` writes a private Bash-only file; later recipes do not inherit its exports, and Kash cannot source it. Only one producer framing LF is removed.
- `py-fmt` runs `ruff check --fix` and `uv fmt`. Make defined `uv fmt` and never called it.
- Python inventories dependency package data/hidden files and source file/directory
  links, including linked development checkouts, while excluding bytecode caches.
  Copies are regular files; final link-chain targets are concrete prerequisites
  so no-op reuse and target edits work. Missing/nonregular links fail; cyclic/deep
  directory links fail at Kame/host limits. Output aliases retain authored paths.
  Removing a source excludes its artifact from publication but does not delete
  its old physical copy automatically. Native cleanup still preserves these
  outputs as `context-unverifiable`. Explicit `py-dist-prune` now uses creation
  receipts from the authored POSIX Python 3.11+ helper to remove unchanged stale
  copies. Modified/replaced/unmanaged files and links remain untouched; conflicts
  return nonzero. Copies likewise refuse unmanaged/modified destinations rather
  than adopting pre-receipt outputs. `PY_DIST_OWNERSHIP` defaults to persistent
  `./.sdk/py-dist`, separate from transient runtime roots and publication; consumers
  should ignore it in VCS. `PY_DIST_BIN` selects the system helper interpreter,
  not uv's project interpreter. Records are project-path-bound; relocation,
  interrupted publication or missing records require review, not automatic adoption.
- `td-init` / `td-unlock` typos are not ported.
- Symbols are refactored once, never aliased. `PYTHON_VERSION`→`PY_VERSION` and `BANDIT_OPTS`→`PY_BANDIT_OPTS` complete the module-prefix rule; [the interface reference](docs/ref-sdk-interface.md#legacy-settings) lists every legacy name as a rename or a retirement. Setting a retired name has no effect and no compatibility shim is defined.
- `CLJS_CONFIG` declares the tracked Squint configuration (default `./squint.edn`) instead of a literal rule input. Squint still reads the project-root file, so this is dependency tracking, not arbitrary config selection.
- `WWW_DIST_MODE` is retired in favour of typed `WWW_BUNDLE` / `WWW_BUNDLE_DEBUG`; JS modules always distribute. `WWW_BUNDLE_UICSS` / `WWW_BUNDLE_CSS` become `WWW_BUNDLE_STYLES`, and the index-name settings become the two flags plus the configured bundle outputs.
- The generated Terraform `backend.hcl` is retired rather than ported: it created state infrastructure from project identity without review. Declare a backend block or pass `TF_BACKEND_FILES` / `TF_BACKEND_CONFIG`; `TF_DYNAMODB_NAME` is a compatibility value that configures nothing.
- The SDK does not install or pin Bun, and neither did `sdk.mk`. Supply it through `mise`, `PATH`, or an installed `JS_BIN`; `USE_NODE` only prepares packages.
- The shipped `review-sh` skill now describes the real boundary: no `lib.sh`, no `sdk_lib_load`, and `NO_COLOR`. The old `src/sh` libraries stay deferred public deliverables after a document-level usage survey found no in-tree consumer.
- Help reads a contributed `HELP` list. It does not grep `##` comments.
- Terraform plan does not retry init. Run `tf-init` yourself. The Make retry lived inside a shell macro and called Make again.
- Terraform operational targets now include workspace/reinit/import/unlock/destroy-plan/schema/info. `tf-reinit` uses `-reconfigure` (no implicit migration); `tf-refresh` uses `apply -refresh-only` without automatic approval. `TF_BACKEND_FILES` precede raw backend entries, and `TF_VAR_FILES` preserve declared order. Wrappers cannot override the selected workspace through `TF_WORKSPACE`; `tf-shell` sets it explicitly after selection. Rich import operands use typed `TF_IMPORT`; noninteractive unlock requires `force=yes`. See [integration reference](docs/ref-integrations.md).
- Generated Terraform files now require explicit `tf-export` (`outputs.json` and `outputs.sh`) or `tf-export kind=schema` (`providers.json`). Unlike the old human-readable `outputs.sh`, shell exports are quoted, prefixed `TF_OUTPUT_`, and omit sensitive outputs; the private JSON still includes sensitive values. These are always-refresh tasks, not state stamps or implicit apply side effects. Source cleanup preserves them.
- Terraform operation logging is opt-in with `TF_LOG_OPERATIONS=1`: private `.sdk-operations.log` records phase/status plus merged stdout/stderr, without recording argv/environment itself or masking producer failure. Vendor output is not redacted. `tf-export` always bypasses this log; default execution remains unlogged, and cleanup preserves logs. SIGTERM is converted to an interrupted exit (130) so no success status is written and the streamed producer is killed; a killed producer is recorded with its signal status, and the file stays appendable. Concurrent invocations append; consumers manage retention and must not assume chunk interleaving or cross-host atomicity.
- Terraform operations synchronize regular files from `TF_SOURCE_PATH` before invoking the CLI. A workspace-local `.sdk-sources.json` manifest permits removal of previously copied sources without deleting state, provider caches, or unrelated files. Pre-manifest stale copies remain untouched; failed copies may remain untracked until a successful retry. Source symlinks and destination directory conflicts are rejected. Workspace arguments must be simple names; init selects/creates the actual workspace, and subsequent operations select it. `tf-clean` removes only manifest-owned sources.
- AWS identity is `AWS_ACCOUNT`, `AWS_REGION`, and `AWS_ROLE`. There is no generated `AWS_ENV_<tenancy>_<environment>` variable.
- OpenCode prep links selected SDK/dependency skills, agents and rules, checks CLI availability by default, and never installs automatically. Assets-only prep can disable the check explicitly. Its private runtime manifest records only newly created links in this project. Explicit prep removes deselected recorded links only when their exact target is unchanged; existing matching links and user replacements are not adopted or deleted. Loading never reconciles files.
- Dotfiles are an explicit list, not a scan of `SDK_PATH`. `.ruff.toml` is requested only when Python sources exist.
- `file_find`'s 10-level cap is `**`.
- Distribution identity for appdeploy follows `APPDEPLOY_SCRIPTS` (default `env`, `run`, `check`), restricted to existing selected scripts. The copy rule is still a pattern; `DIST_ALL` is the declared set.
- Squint compilation declares `.mjs` artifacts under `./build/lib/cljs`, separate from copied JavaScript and compiled TypeScript. `cljs-check` aggregates compilation rather than hiding undeclared outputs.
- `SOURCES_CLJS` is the only ClojureScript inventory. Selected files
  must be beneath `CLJS_SOURCE_PATH`, and `CLJS_BUILD_PATH` controls their mapped
  outputs. `CLJS_EXTENSION` accepts legacy dotted and newer bare spellings,
  normalizing output declarations and compiler argv together rather than producing
  double-dot filenames. Arbitrary Squint configuration-file selection remains open.
- XML-derived pages distribute under `www/xml/`; authored HTML remains under `www/`. One producer resolves the selected category and rejects actual destination collisions. Compiled CSS uses `lib/css/compiled/` with the same collision rule.
- JS and TS modules have distinct build/distribution trees (`lib/js` and `lib/ts`) and contribute without bundle entries. Conventional entry precedence is TS then JS. With `www`, bundles default inside the web distribution. Ordinary authored HTML is retained unless typed `WWW_BUNDLE=:true` reserves the index; `www-bundle` requires that explicit mode, with one HTML producer rather than a competing reserved filename.
- `js-check` and `js-typecheck` select `--package typescript` explicitly when
  invoking `tsc`; they no longer rely on Bun guessing a package from the binary
  name. The existing conditional `tsconfig.json`, preparation, `CMD`/`JS_BIN`,
  `--noEmit` and failure policies remain. Module tasks retain vendor package
  resolution; the standalone helper's explicit `--no-install` contract is separate.
- Bundle/debug/server primaries and explicit `*_SIDECARS` form native grouped
  outputs (`JS_BUNDLE_FILES`, `JS_BUNDLE_DEBUG_FILES`, `JS_SERVER_FILES`). The
  authored `js-bundle.sh` boundary invokes the original Bun CLI in private staging
  and requires exactly the declared regular files before publishing. Extra/missing
  files, links and compiler failures cannot replace a prior successful group.
  Missing siblings regenerate; configured asset inputs invalidate compilation.
  Hash-based dynamic output discovery and whole-group transactional publication
  are not claimed. Removed declarations do not delete old physical files.
- Bundle pages link declared emitted CSS and explicit published project styles via
  `WWW_BUNDLE_STYLES`, with URLs derived from artifact locations. Unknown styles
  fail instead of leaving dangling references. Pages requires selected styles
  inside its root. Group literals reject collisions with known module/web pattern
  producers rather than silently overriding authored asset categories.
- `www-bundle-debug` is restored with explicit typed `WWW_BUNDLE_DEBUG=:true`.
  It generates `index.debug.html` from the ordinary source index and uses the
  unminified JS group plus `WWW_BUNDLE_DEBUG_STYLES`. The mode contributes that
  complete group to `DIST_ALL`; ordinary distributions still exclude it. Both
  page modes share one producer and can coexist. Disabling the mode preserves
  authored debug pages and does not delete old physical bundle files.
- The mise `curl | sh` installer protocol now lives in authored Bash
  `src/km/sdk/mise/install-mise.sh`: pipe failures propagate, a regular executable is
  required, and staged publication preserves a good binary on failure. No success
  stamp or installer-script integrity claim is introduced. OpenCode's installer
  remains an explicit recipe pipe.
- Direct `tool-install` now honors `TOOLS_MANAGER` when `manager` is omitted,
  matching whitelist prep. Explicit `manager=auto` retains host detection and
  explicit concrete managers override the configured default.
- Pages deployment defaults to selected `WWW_DIST_PATH` instead of independently
  assuming `PATH_DIST/www`; an explicit `CLOUDFLARE_PAGES_PATH` still wins. Without
  `www`, the conventional `PATH_DIST/www` fallback is unchanged.
- Mise discovery inventories root/dot/local/environment TOML, directory configs,
  fragments and `.tool-versions` without reading `MISE_ENV`; mise owns active
  config selection and precedence. Directory symlinks and parent/home configs
  require explicit `MISE_CONFIGS` inventory. Compiler/transform producers track
  that inventory's contents. The SDK never runs `trust` automatically, but vendor
  versions/security settings may trust implicitly during install/exec; explicit
  SDK invocation is not an enforced vendor trust policy.
- Manifest prep selects `.gitdeps` before `.jjdeps`, or explicit `GITDEPS_FILE`;
  empty disables it. `GITDEPS_BIN` is an explicit executable-path override.
  The old git-deps pin treated `--missing` as a path filter and could silently
  provision nothing. The new pin implements the missing-only protocol. A Bash
  boundary probes help with an empty `/dev/null` manifest, rejects unsupported
  binaries and invokes checkout with explicit `GIT_DEPS_FILE`/`GIT_DEPS_SOURCE`.
  No legacy checkout fallback, manifest rewrite, or checkout deletion is provided.
- Recipes are Kash (`SHELL = kash`), not Bash. `CMD` is a nonempty argv prefix, spread as `$...CMD`. The default authored Bash environment boundary composes dependency paths, and optionally invokes selected managed mise. Lists splice; strings do not split. No shell fallback is hidden inside Kash.
- `release` never commits. Synchronize `VERSION`/package metadata and typed `RELEASE_VERSION_TASKS` using `update-version`, review/commit yourself, then supply a full clean `RELEASE_REVISION`. Ordered check/test/dist gates and final validation precede tag/push/deploy. The publication manifest defaults to `DIST_ALL`; nested Kame invocations are gone. Existing tags fail rather than silently bumping.
- `package.json` is rewritten with Kame `json`, not tab-indented Node.
- `sh-test` fails on the first failing test instead of counting them.

## What a module may assume

- `std` is always loaded. Other modules are not. `USE_TOOLS` lives in `std` so `mise` can read it when `tools` is disabled.
- `www` defines fallback `JS_BIN` and `JS_BUNDLE_OUTPUT` when `js` is off.
- Secrets works alone with an explicit executable-path `SECRETS_BIN`; the managed default requires `tools` or a pre-existing binary.

## Evidence and outstanding scope

[VALIDATION.md](VALIDATION.md) records the executable acceptance coverage and
remaining workflow gaps. Parser success is not vendor execution evidence. Live
authentication, server lifecycle, deployment, and non-Linux installation remain
unverified; no retirement is inferred from these deferrals.
