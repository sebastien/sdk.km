# Port validation

## Mise installer Kash recipe (2026-11-09)

`bash automation/acceptance.sh` passed on native C Kame 0.4.0
(`b6d050b3a7e2`; development; release; C) after moving the managed mise
installer orchestration into its artifact recipe and deleting
`mise/install-mise.sh`. Fake upstream installers verify successful publication,
version changes, failed/empty/nonexecutable/linked results, interrupted
downloads, preservation of an existing good binary, and refusal of a
symlinked output parent. The vendor installer remains external `sh` code.
No live mise installer, Node/WASM, or other platform result is claimed.

## GitHub Kash provisioning (2026-11-09)

`bash automation/acceptance.sh` passed on native C Kame 0.4.0
(`b6d050b3a7e2`; development; release; C) after replacing
`github/github-install.sh` with the included `github/install.kash` function.
The suite covers fake-tool preparation and real local Git repositories, including
repeated dirty-checkout preservation, revision mismatch, conflicting origins,
linked development checkouts, missing revisions, and nested checkout refusal.
Focused invalid-spec, direct local clone/repeat, plan and dry-run probes also
passed. No live GitHub/network or Node/WASM result is claimed.

## Kash helper consolidation (2026-11-09)

`bash automation/acceptance.sh` passed on native C Kame 0.4.0
(`b6d050b3a7e2`; development; release; C) after deleting five `std` shell
adapters and `js/bundle-check.py`. Their callers invoke the shared Kash
libraries directly; bundle membership and NUL-framed archive filenames are
handled without Python. Focused disposable checks additionally covered archive
filenames with spaces/newlines/leading dashes, nested bundle sidecars, unsafe
emissions, and preservation of an existing bundle on failed validation.
This does not validate Node/WASM or live vendor integrations.

## Kash 0.4.0 (2026-11-08)

`bash automation/acceptance.sh` passed on native C Kame 0.4.0
(`18987c06f7f0`; development; release; C). Recipes call Kash for output guards,
archives, tool versions, distribution checks, config links, bundle publication,
whitelist install, and Terraform sequencing. Bash remains for env grants,
`export %q`, terminal `exec`, and the mise/AWS installer protocols. This is not
a Node/WASM or live-vendor result.

## Structure cleanup (2026-11-07)

Static checks pass for all 19 SDK `.kmk` files, 18 SDK shell helpers, the existing
acceptance harness and five Python helpers. `bin/*` is unchanged. Focused
disposable checks pass for:

- OpenCode executable overrides, disabled dependency manifests and multiline
  source-only `help-vars` diagnostics.
- Kame literal-over-template precedence and duplicate-literal `TGT_AMBIG` errors.
- Terraform unowned/hard-linked destination refusal, failed-copy preservation,
  regular singly-linked manifest checks and source-only cleanup.
- Pages validation of a separate publication subtree, and prior-output
  preservation/temporary-file cleanup after failed XML/CSS transforms.
- Release metadata staging, malformed JSON, symlinks, hard links, nonregular
  destinations, permission preservation and optional package absence.

These checks use the installed native C Kame 0.3.5 development build reporting
`500cda95f326`; its uncommitted upstream fixes are described in
`KAME_SURPRISES.md`, so this is not evidence for an unmodified released revision.
The adapted full disposable acceptance suite **passed** on this build on
2026-11-07. The harness uses the new canonical settings/task names and verifies
literal bundle-sidecar precedence without the removed SDK collision registry.
An earlier run exposed an incorrect inspection-option order in the updated
harness; that invocation was corrected before the passing full run. Timeout and
server-restart interruptions are not counted as passing runs.
No live vendor operations, servers, credentials or commits are involved.

## Earlier migration baseline

The subsequent imported-library/rule-local refactor is **not validated** on native
C 0.3.5 (`27f8c5089970`). A retry of the unchanged acceptance suite still fails its
first no-op compiler-count assertion. Both `$()` and `capture!` now pass focused
reuse probes, but nonempty Kash `for` loops prevent reuse directly and inside
shared callables. The imported output guard reuses for a project-root output
(empty ancestry), but nested outputs exercise the failing ancestry loop.
The global-callable-value reuse defect also remains; expression-function wrappers
avoid that separate issue. See `KAME_SURPRISES.md`. The passing first-batch result
below predates this refactor.

## Reproduce

```sh
kame --version
bash automation/acceptance.sh
```

The full disposable suite passed on Linux with native C Kame **0.3.5
(`d7623a7ed098`; development; release; C)** on 2026-11-06, both on
unmodified HEAD and after the first Kash helper migration batch. The Bash
acceptance harness was unchanged. Focused disposable comparisons additionally
checked output guards (including nested/dangling symlinks, Unicode, spaces,
newlines, traversal and 90-directory ancestry), download success/failure with
prior-output preservation, Tidy success/warning/fatal/empty/signal outcomes,
and git-deps unsupported/failed probes and failed checkout. Status, stdout and
filesystem effects matched the Bash helpers; guard diagnostics also matched.
Unhandled external failures can additionally emit Kame runtime diagnostics.
This does not establish other backends or live vendor interoperability.

The full disposable suite previously passed with native C Kame **0.3.4
(`a86ae89fa6ed`; development; release; C)** on 2026-11-01, and previously with
0.3.3 (`96c318a358ad`) on 2026-10-27. Earlier full runs
passed with native C 0.3.2 (`8b2c2fba4410` and `e947f018b8a5`); earlier evidence
reported 0.3.1 with the latter revision. This does not validate a fresh Kame
installation or its released APE/npm/WASM builds. The current binary's
`-C` plus absolute `-f` crash is worked around by running examples from a subshell
working directory; see `KAME_SURPRISES.md`. 0.3.4 also rejects a repeated
`NAME = ...` definition in one project file, so the legacy-selection fixture keeps
one declaration and covers override precedence through the CLI. No example checks
are skipped.
At that validated revision the pure supported-module catalogue was restored and
the complete suite passed directly from the checkout. Filesystem discovery must not select modules
inside include conditions; see `KAME_SURPRISES.md` for the earlier failed approach.
The script creates disposable consumers beneath `/tmp/opencode`, keeps failing
fixtures for diagnosis, and removes successful fixtures. It does not install
packages, fetch secrets, authenticate, start a server, commit, or deploy.
Language/cloud/provisioning CLIs are fake; Bash, file/archive utilities and the
Python example execute normally. A local Git clone reuses an existing commit;
only a lightweight tag is real, inside that clone. Push and rsync are intercepted.
The historical tracked Kame lock is marked skip-worktree **only in the fixture**.

## Verified behavior

- Nondefault-root diagnostics report configured distribution/archive paths, JS
  entry candidates under `PATH_SRC`, and the configured `TF_SOURCE_PATH`.
  Disposable missing-entry/source fixtures verify these messages.
- The README's exact `Makefile.kmk` example runs `kame help` and
  `kame project-prep` in a disposable consumer with the SDK linked at `deps/sdk`,
  using native C 0.3.2 (`8b2c2fba4410`). This checks filename discovery and the
  explicit include, not fresh Kame installation or network cloning.
- Parallel clean build/dist/runtime/test with nondefault roots and a dependency
  Python package; shell tests import both project and dependency packages.
- Individual JS/TS distributions without bundle entries; concrete nested Squint
  outputs; HTML/XML, authored/compiled CSS, JSON, data and static distribution.
  Runtime files include compiled TS and XSLT; unselected runtime paths fail.
- Fake bundle/server builds use the declared distribution outputs, prefer TS
  when both entries exist, support scalar entry/output/path overrides, and produce
  matching bundle-page URLs without competing HTML ownership.
- Fake browser/debug/server builds emit declared native output groups containing
  CSS, maps and assets. Archives contain minified/server companions, not default
  debug outputs or removed sidecars; physical stale copies remain untouched.
  Missing CSS regenerates even when only the primary is requested. Same-config
  repeats reuse; unchanged-byte CSS touches do not rebuild, while preserved-
  timestamp CSS edits do. Missing/extra/nonregular emissions and post-emission
  compiler failures preserve prior group files without staging leaks. Outside-root
  companions and known web/module producer collisions fail before Bun runs.
  Plans and dry-runs invoke no compiler. This is SDK-boundary evidence, not actual
  Bun CSS/map/server emission or hash-naming validation.
- Generated bundle pages link both default emitted CSS and explicit published
  project styles using configured relative locations. Undeclared styles fail;
  fake Pages deploy includes declared companions and refuses selected styles
  outside its root. No real server, compiler, login or deployment is run.
- The `serve.sh` boundary was invoked with a fake interpreter in both standard
  `http.server` and `extra` modes. Spaced `WWW_SERVE_PATH`/interpreter paths, port
  arguments/environment, and project/dependency Python import paths were observed.
  No server was started; service readiness, cancellation and cleanup remain open.
- Explicit `WWW_BUNDLE_DEBUG` generates `index.debug.html` from the shared source
  index, links the configured unminified JS/CSS and includes the complete debug
  group in archives. Fake tools cover simultaneous production/debug modes, removal
  of inline import/module scripts, normal authored debug pages when disabled,
  unchanged reuse, missing-map regeneration and failed-compiler page preservation.
  Undeclared styles and outside-Pages-root debug bundles/styles fail before fake
  deployment. Deselecting debug excludes its group from archives without deleting
  stale physical files. This does not establish real compiler/browser behavior.
- No-op repeats skip compilation; missing Squint output regenerates. Source
  content changes with preserved timestamps and source additions are observed;
  removed sources and unrelated stale files are excluded from archives.
- All three archive formats repeat byte-for-byte with the declared manifest and
  executable member modes. Format/level/archive-root/revision overrides work;
  empty inputs and a failing compressor preserve the prior output without temp leaks.
  Mode-only source changes update copied permissions and archive headers, while
  timestamp-only touches reuse outputs. Stable metadata is observed in source-ready
  prerequisite sequence groups, not inside effectful copy recipes.
- Regular user config and symlinked-parent conflicts are preserved/rejected.
  Tidy warning status succeeds; fatal status cannot succeed with nonempty output.
  HTML/XML and authored/compiled CSS destination collisions fail explicitly.
  Native ownership cleanup preserves modified outputs, user config/content,
  external dependency checkouts and Terraform state.
- Secret whitespace, quotes, newlines and operators remain environment data;
  retrieval failure (even after partial stdout) prevents the consumer without
  disclosing the value. Invalid environment names fail before retrieval. Optional
  Bash export has mode 0600, round-trips exactly, and refuses a symlinked parent.
- Fake check/test/dist failures prevent tag/push/deploy. The real VCS fixture
  rejects unrelated pending files without modification, tags exactly the supplied
  existing commit, preserves HEAD, and produces matching version content.
  Version extension tasks run after built-in metadata synchronization. Direct
  deploy retains configured remote/destination settings without tagging.
  A gate that actually mutates tracked `VERSION` prevents tagging/publication.
- Whitelist preparation selects the fake package manager and alias. Vendored
  downloads reuse outputs, and pin changes trigger a new fake download.
- Direct whitelist installation now shares `TOOLS_MANAGER` defaults with prep;
  configured/CLI defaults, explicit manager override, explicit `auto` detection,
  nondefault runtime alias roots and invalid-manager failure are checked with
  preinstalled fake binaries. Dry-run creates no alias, and no actual package
  manager or download is invoked by these fixtures.
- Manifest prep uses a fake git-deps downloader/CLI to validate `.gitdeps` before
  `.jjdeps`, explicit file/executable overrides, disabled/absent manifests, edits,
  removal and dependency discovery in the first parallel distribution invocation.
  Repeats do not redownload or reprovision existing paths. Fake preservation
  fixtures include user-work/detached markers and development/dangling symlinks;
  these are not real Git/JJ vendor-interoperability evidence. Unsupported legacy
  help, failed capability probes, failed checkout and missing manifests block
  downstream distribution. Probe uses `/dev/null`; checkout gets explicit vendor
  file/source context despite conflicting inherited environment. Plans/dry-runs
  never invoke the downloader or CLI. Removing a manifest preserves checkouts.
- Missing GitHub dependency provisioning is visible to Python distribution in
  the first invocation; repeated prep never switches a checkout, and conflicting
  remotes fail. Fake Git covers first-invocation discovery. Additional real local
  Git fixtures verify tag pinning on a fresh clone, dirty/detached and symlinked
  checkout preservation, mismatched pins/remotes, and failed-clone cleanup.
  A nested ordinary directory cannot impersonate its enclosing repository root.
- Python requirements (including extras/version constraints), interpreter and
  command overrides reach fake uv intact; venv creation and pip installation
  precede tests. Failed prep prevents consumers, and symlinked `.venv` paths fail
  before uv runs. Bun package specs/scoped names likewise reach fake Bun before
  checks, with failure propagation. Direct empty package prep invokes neither CLI.
- Symbol names follow one rule: every source-configurable default is a documented
  `?=` with a `# Symbol:` header, and the remaining `=` values are derived or
  engine-owned. `help-vars` lists `PY_VERSION`, `PY_BANDIT_OPTS` and `CLJS_CONFIG`
  and lists no `PYTHON_VERSION`; those settings reach fake uv as `3.13` and
  `-ll/--skip/B101`. `CLJS_CONFIG` defaults to `./squint.edn`, so the existing
  Squint config-tracking fixtures observe edits through that symbol.
- Real Python copy/import fixtures cover final file-link chains, package-directory
  links and external development-checkout links. No links remain in the produced
  tree; imports and package data work after all source checkouts are moved away.
  Hidden/empty package files are included; bytecode caches are excluded. File-link
  copies reuse on repeat, observe preserved-timestamp target edits, and preserve
  executable target modes. Collisions preserve the destination and fail; dangling,
  nonregular and cyclic source links fail rather than silently omitting inputs.
  Removed dependency files and stale/unmanaged members are excluded from archives.
  Modified/unmanaged physical files are preserved, but even unchanged stale copies
  remain under `do clean` with `context-unverifiable`; native removal is not claimed.
- Authored `py-dist-prune` now independently proves deletion of unchanged stale
  Python copies with creation receipts. Parallel copy/prune protects selected
  members; prune never rebuilds a selected user-modified output. User content/mode
  changes, same-byte inode replacements, unmanaged files, final/parent symlinks
  and other output roots are preserved. Conflicts return nonzero, and missing
  outputs retire their records. Corrupt/forged/outside-project/link receipts fail
  before any deletion. State root overrides and directory-link rejection are
  covered, along with graph/dry-run non-effects and absence of staging leaks.
  Legacy unrecorded and modified selected outputs are refused by copy as well.
  These checks execute the real POSIX Python helper, not a fake cleanup CLI;
  native clean's `context-unverifiable` behavior remains a separate limitation.
- Shell source-only, tests-only, explicit audit-source and empty selections honor
  command/option overrides. Direct audit/format tasks wait for project prep;
  formatter/auditor failures propagate. These tool invocations are fake.
- Managed mise command overrides are used for both install and actual execution.
- A fake mise matrix checks 22 local config filename/layout cases, including
  environment/local/directory/fragment files and `.tool-versions`, with inherited
  `MISE_ENV`. Explicit trust/failure and prep alias, disabled inventory and binary-
  only prep are covered; prep never invokes the `trust` subcommand itself. These
  checks do not establish vendor config precedence or enforce its trust policy.
  Directory/environment config content edits invalidate a TS producer even with
  preserved timestamps; unchanged-byte touches reuse compilation.
- Managed mise installation stages output with the requested version environment.
  Fake pin changes reinstall; repeats reuse the binary. Download/partial-installer
  failures and empty/nonexecutable/symlink outputs preserve the previous binary
  without temp leaks; a fresh failed install leaves no binary. Symlinked parents
  block the authored installer before download, but Kame may already have created
  an empty external output-parent directory; see `KAME_SURPRISES.md`.
- Literal bundle/debug/server, TS build/dist, Squint, HTML/XML and CSS outputs
  prepare selected tools and managed mise in a fresh nondefault-root consumer.
  JS/Python package prep waits for mise; Bun producers wait for JS packages.
  Parallel requests share preparation; unchanged repeats skip all compiler/
  transformation invocations and downloads with existing package configuration.
  Fake runtime-install, package-install and download failures block consumers
  and leave no successful artifact. An intentionally failing unrelated prep task
  is never reached. Standalone Squint/web producers work without the JS module.
- Parallel direct TS build/dist, browser/debug/server, CSS-as-JS and Squint
  requests share a post-prep configuration digest file under nondefault runtime
  roots. Fake `bun add` creates package/compiler config on the first invocation;
  the immediate repeat performs prep but no compilation. Preserved-timestamp
  config edits and config additions/removals rebuild affected consumers in the
  same invocation. A Squint-only config change rebuilds Squint, not unrelated
  JS/CSS. Snapshot records contain paths and SHA-256 digests, not config contents.
  Failed prep preserves the prior snapshot/artifacts, a missing snapshot regenerates
  without needless compilation, and linked state preserves its external target.
   Plans/dry-runs invoke no vendor or preparation process. This fixes SDK scheduling
   with fake packages, not real Bun/mise interoperability or all tool-version cases.
   The default `JS_BUILD_CONFIGS` inventory also includes project `bunfig.toml`,
   `.npmrc`, and root `tsconfig*.json`/`jsconfig*.json`. Fake Bun confirms config
   addition, preserved-timestamp edits (including an extended `tsconfig.base.json`)
   and removal invalidate TS outputs while unchanged repeats reuse them. In
   standalone cljs/www selections without `js`, editing `package.json` with its
   timestamp preserved rebuilds each Bun transform; unchanged repeats reuse.
   Private Bun-version snapshots are refreshed after prep; fake `--version` changes
   invalidate all seven JS fixture outputs and standalone cljs/www outputs, while
   same-version repeats reuse them. Separate Tidy and `xsltproc` fixtures verify
   same-version reuse and respective HTML/XML invalidation. Archive wrappers delegate
   to the real host tools: same-version repeats reuse all formats, a gzip version
   change rebuilds only gzip, and a tar version change rebuilds all three. These
   checks model bzip2's version on stderr with non-version stdout, and fingerprint
   reported text rather than executable bytes. An empty version probe fails without
   leaving state or temp files. Real Bun/mise/Tidy/`xsltproc` behavior and binaries
   that change without changing their report remain unverified.
- `js-check` and `js-typecheck` explicitly select the `typescript` package and
  `tsc --noEmit`; the fake Bun rejects unqualified `x tsc`. A spaced executable
  override and typed `CMD` context reach the compiler. Fixtures cover Biome before
  typecheck, Biome/TypeScript/prep failure propagation, a blocked downstream check
  gate, prep-created `tsconfig.json`, configless/empty no-ops and pure plan/dry-run.
  No real TypeScript resolution, package installation or compiler run is exercised.
- SDK/dependency skills, agents and rules link into selected destinations, with
  missing/colliding selections rejected and assets-only CLI policy validated.
  Ownership records permit deselection cleanup of SDK-created links; pre-existing
  matching links and user replacements remain untouched. Listing includes the
  configured source roots and available assets. A fake GitHub clone that creates a
  skill confirms default skill discovery and both links happen in the same prep.
- Fake AWS verifies static session/profile/endpoint context, SSO clearing of
  inherited static credentials, and profile-based login selection.
  Fake uname/curl/unzip/vendor-installer checks cover Linux x86_64/aarch64 URLs,
  managed CLI/completer links, version verification, cached installation reuse and
  explicit `aws-update`. Partial/empty downloads and invalid ZIP validation preserve
  the cached archive; extraction/installer/version failures propagate and temporary
  extraction directories are removed. Unmanaged links are preserved. Unsupported
  hosts/architectures and whitespace install paths fail before downloading; an
  external CLI bypasses managed installation and cannot be updated by the SDK. A
  disposable fixture deleting `aws_completer` confirmed the grouped managed outputs
  trigger reinstall and restore the missing companion.
  Plan/dry-run do not download/extract/install. No actual archive or vendor binary
  is downloaded or executed; vendor partial-update rollback is not established.
- Terraform sees synchronized additions/removals and actual workspace selection;
  source cleanup preserves state, provider directories and unrelated files.
  Fake CLI coverage includes init/workspace/reinit, destroy-plan, import, explicit
  unlock confirmation, refresh-only apply, schema/info, JSON output and shell cwd/
  argv/environment. Ordered absolute backend/variable files, missing backend files,
  flags, formatter context and clearing wrapper-provided `TF_WORKSPACE` are checked.
  Initialization/selection/operation failures propagate without retry or approval;
  plan inspection and dry-run do not invoke Terraform or mise. This is command
  boundary evidence, not real Terraform/backend/provider interoperability.
  Explicit `tf-export` checks cover private output JSON/shell and provider-schema
  files, literal shell quoting (including newlines and command-looking text),
  prefixed names, sensitive-value omission from shell, reserved source filenames,
  repeat execution and preservation through cleanup. Malformed/duplicate JSON,
  invalid output records/names/NULs, nonfinite or lossy numbers, selection/producer
  failure and destination links fail without replacing previous files. Fresh
  dry-run creates no export workspace and invokes no vendor command. Publication
  remains per-file atomic, not a multi-file transaction or concurrency guarantee.
  Opt-in operation-log checks cover private permissions/tightening, append reuse,
  stdout/stderr streaming, initialization, selection/operation failure statuses and
  no retries. Symlink/hardlink/directory/FIFO log targets fail before the CLI;
  default-off execution and dry-run do not create logs. Even with logging enabled,
  exports leave the operation log unchanged and do not copy sensitive fake JSON
  values into it; source sync/clean preserve the reserved log. SIGTERM interrupts
  the streamed producer, exits 130 and records no success status; the interrupted
  file still accepts a later phase. A SIGKILLed producer is recorded as
  `status=137`. Two concurrent invocations append both phases with mode 0600.
  Rotation and retention remain consumer-managed; large-chunk interleaving and
  cross-host filesystems are not guaranteed.
- Fake Wrangler receives the configured Pages path; undeclared stale members
  prevent deployment. Generated bundle indexes deploy with their bundle inside
  the Pages root; an outside-root bundle fails before deployment.
  One-, three- and default-length command prefixes work.
- Default Pages paths follow nondefault `WWW_DIST_PATH` with `www` selected;
  an explicit Pages root wins, and a Cloudflare-only consumer retains the
  `PATH_DIST/www` fallback. Fake deployments verify actual paths and preserve/
  reject stale unmanaged members; dry-run invokes neither Wrangler nor Tidy.
  Empty Python/module sets do not invoke unrelated tools; unknown modules fail;
  per-rule environment metadata executes with the documented placement.
- Config addition/content edits and unchanged-byte touches affect Squint reuse
  correctly; configured extensions and separate source/build roots work.
  Invocation explicitly selects package `squint-cljs` and binary `squint` through
  Bun's `--package` flag; this is fake-CLI validation backed by upstream docs,
  not a real package installation or compiler run.
- ClojureScript compatibility fixtures use a source root named `code` (not the
  conventional `cljs` suffix), configured output roots, and an explicit
  `SOURCES_CLJS` selection. Dotted/bare
  extensions map to single-dot outputs and compiler flags; nested/spaced selectors
  and empty sets work. Selected preserved-timestamp edits rebuild, while unrelated
  excluded edits and unchanged repeats reuse. Invalid source membership and
  empty/path-like/nonstring extensions fail before fake compiler execution;
  plans/dry-runs remain non-effectful. This does not establish real Squint or
  arbitrary config-file/JSX interoperability.
  Std-only shell tests propagate failure. Graph inspection and dry-run never
  retrieve secrets, run installers, or publish.
- Appdeploy selection additions/removals, skipped missing scripts, unselected
  scripts, nondefault roots and executable/nonexecutable permissions are checked.
- Shipped example sources execute against disposable roots: Python distribution
  runs outside its source tree, web build/dist/run produces referenced assets,
  and the infrastructure example invokes only fake Terraform.
- Diagnostics fixtures check std/selected typed and text module `help-vars`
  source locations without evaluating consumer overrides or lazy secret/provider
  records. `dist-info` reports present/spaced/missing/link/directory entries and
  deduplicates them without invoking prep or registered producers; direct
  `std-show-dist!` shares the same observational helper. Invalid manifests fail.
  Shell probes verify literal argv, identity overrides, inherited/project/runtime/
  dependency executable and import paths, CMD replacement, mise wrapping without
  installation, nonzero statuses, empty command rejection and pure plan/dry-run.
  Real Bash starts/exits in an isolated pseudo-terminal with a fixture HOME/rcfile;
  the default terminal helper also rejects a detached session without a terminal.
  The same terminal also proves Ctrl-C cancels a foreground command without
  completing it, Ctrl-Z stops the job with Bash reporting it, `fg` resumes it, a
  second interrupt returns the prompt and `exit 0` ends the task successfully.
  These checks use no service or real secret producer; non-POSIX platforms and
  longer job-control lifecycles remain unverified.
- Standalone `sdk-font-anonymize` runs from a copied executable with spaced and
  command-looking file paths, no Kame or sibling SDK dependency. Fixed legacy
  hashes, opaque binary font bytes, WOFF2/nonrecursive discovery, repeated CLI
  groups, CSS aliases/CRLF/Unicode, token boundaries, ordinary permissions and
  no-op repeat mtimes are checked. Conflicting copies, linked inputs/parents/
  destinations, modified hard-linked stylesheets, missing files and invalid UTF-8
  fail without rewriting fixture CSS or leaving temporary files. These are CLI/
  file-rewriting checks, not font parsing, internal metadata anonymization or
  browser-rendering evidence.
- Standalone `sdk-typecheck` runs from a copied executable against a fake Bun/
  TypeScript boundary. Checks cover default/explicit file/directory project paths,
  caller-relative selected roots, duplicates, TSX/MTS/CTS and leading-dash/quoted/
  command-looking filenames, executable overrides and private JSON generation.
  Original JSONC stays byte-identical. Compiler statuses and signalled returns
  propagate, batch markers match results, and temporary configs are removed on
  success/failure. Missing config/input/executable and invalid extensions fail
  before compiler invocation. The recorded command includes `--no-install`,
  explicit `typescript` package selection and `--noEmit`; no real compiler,
  package install or network operation is exercised.
- Standalone `sdk-symbols` runs from a copied executable against fake Universal
  Ctags. CLI fixtures cover sorted/deduplicated row shape, tag filtering, default/
  explicit recursive input selection, hidden/extensionless entries, symlink loops,
  spaced/command-looking paths and executable overrides. Common multiline/named/
  type/default/namespace import/export aliases supplement the fake tags. Failed/
  signalled ctags, late-file failure, malformed JSON/records, unsafe row delimiters,
  missing/linked inputs and invalid UTF-8 fail without partial stdout; no tags
  file is written. This does not validate a real ctags build or arbitrary JS/TS
  syntax, and no Node/usage/mise/package installation is performed.
- The restored `sdk-symbols.sh` compatibility name runs from a copied pair and
  via a symlink, sharing primary output/help and failure statuses (including late
  failure, malformed Ctags output and signal status 143). CLI/SDK/legacy executable
  precedence and spaced paths work; serialized command-looking `CTAGS` is data,
  not executable shell text. Missing companions fail without partial stdout or
  fallback to another PATH binary. Real Ctags/platform limitations remain shared.

- Standalone `sdk-collate` runs from a copied executable using real standard-library
  Python only. Fixtures cover conventional and overridden source/config/template
  paths, XML text/tails and XML-shaped `.xml.paml`, JSON wildcard/index/key/current-
  value selectors, root arrays, template IDs, deterministic first-value deduplication
  and unchanged inputs. CSV checks cover multiline/quoted/Unicode text, multiple-
  file merging, default/empty fallback and leading-dash/command-looking filenames.
  Missing/invalid configuration, malformed late XML/JSON/CSV, invalid list indices,
  unknown template groups and invalid UTF-8 fail with empty stdout. No vendor,
  package installation, Kame or sibling SDK runtime dependency is exercised.

- Standalone `sdk-meta` runs from a copied executable with real Git in disposable
  repositories, without creating commits. Staged files in an unborn repository
  and a local clone of existing history cover literal path selection (including
  brackets, spaces and command-looking names), Kame license settings, explicit
  overrides, MIT/Apache text inference and committed creation/update dates.
  Non-writing checks, no-op mtimes, executable modes, shebangs, CRLF and exact body
  bytes are checked; untracked, unsupported and headerless files stay unchanged.
  Invalid UTF-8, late invalid inputs, source/parent links, hardlinks, out-of-root
  paths and failed Git commands prevent unsafe rewriting without staging leaks.
  A simulated edit during history retrieval is preserved and reported, not
  replaced. This is not a complete concurrent-editor or abrupt-crash guarantee.

- Standalone `sdk-font-web` runs from a copied executable with fake native-script
  FontForge and opaque font bytes. Fixtures cover empty/default and overridden
  layouts, OTF precedence, CSS-only EOT/WOFF2 and cross-directory files, selected-
  only CSS, basename style/weight, quoted/command-looking filenames, CSS escaping
  and encoded URLs. The vendor receives constant script text plus typed positional
  paths; its stdout cannot pollute CSS. Complete staging rejects missing/empty/
  linked/extra products and preserves prior outputs on early/late/signal failure.
  Input bytes, unrelated fonts/AFM files, output modes/no-op mtimes and staging
  cleanup are checked, along with symlink/hardlink/source-output collision refusal.
  Optional WOFF2 is fake-boundary evidence, not real vendor-format/font/browser
  validation. EOT generation is rejected explicitly, not reported as successful.

## Remaining gaps (not retired)

| Backlog | Remaining work / limitation |
| --- | --- |
| PT-01 | Broader package metadata drift, artifact mutation and cancellation fixtures. Real publication is intentionally not exercised. Untrack the historical `.kame/outputs/lock` before releasing this repository. |
| PT-02 | Broader protected-path and concurrent-edit fixtures. Recipe guards preserve files but cannot prevent Kame's eager empty output-parent directory creation through a symlink. Source relocation conflicts deliberately require manual review rather than adoption. |
| PT-03 | Default managed binary preparation and broader producer/transport edge cases. Real secret retrieval is intentionally untested. |
| PT-04 | Released APE/npm/WASM toolchains are not validated by the native C result; validate the selected upstream install independently. |
| PT-05/06 | Version snapshots fingerprint reported text, not executable bytes: replacing a binary without changing its version report is not detected. Standalone no-JS Squint/CSS-as-JS edges install tools order-only while their configs are file-tracked. `PY_DIST_OWNERSHIP` is project-private state rather than a derived output root. Child identity is explicit, not an automatic Make export emulation. The path and module-producer audits are complete and documented in `docs/ref-sdk-interface.md` and `docs/ref-runtime.md`. |
| PT-07 | Real pinned git-deps Git/JJ interoperability/checkout preservation, platform installers, downloaded versions/integrity and mise config precedence/vendor trust behavior. SDK manifest/config/trust-call and installer publication/failure boundaries have fake-tool coverage. Parent/home config, directory symlinks and newer layouts need explicit mise inventory. Published git-deps source was inspected for missing-only support, not installed or integrity-verified. No network provisioning is exercised. |
| PT-08 | Real uv/pytest/package-install interoperability and broader crash/concurrent-edit/platform recovery. Explicit Python receipt-based pruning is covered on POSIX Python 3.14.8; the helper requires 3.11+. Native clean still preserves this computed graph, and legacy unrecorded files require review. Interrupted/quarantined outputs are not automatically adopted. Cyclic/deep source links fail at Kame/host limits; external final file-link targets may need explicit read authority. |
| PT-09 | Real Bun emission/naming/maps/server and package preparation interoperability, dynamic hash-named output workflows and broader publication I/O/cancellation. Explicit sidecar groups/staged exact-set validation are covered with fakes; publication is per-file, not whole-group transactional. Physical removed sidecars are not pruned. Bun remains the only supported compiler/runtime. |
| PT-10 | Real Squint compiler/config interoperability, raw JSX and downstream web integration. Squint reads the project-root `squint.edn`; `CLJS_CONFIG` only declares the tracked file, so alternate config selection is upstream's concern. Extension and source/build roots are configurable. |
| PT-11 | Core selection/options/prep/failure matrix is covered with fake tools; real formatter/auditor integration remains unverified. Shell tests are std-only capable and fail fast. |
| PT-12 | Real standalone CSS/vendor bundle integration and broader failed-transform cleanup. The legacy distribution-mode setting is retired and documented; production/debug pages, declared emitted/project stylesheet links and publication-root checks have fake-tool coverage, not arbitrary HTML/JS URL crawling or dynamic asset discovery. The serve helper prepares the runtime tree and has fake-interpreter command/context coverage; live readiness/cancellation is tracked under PT-15. |
| PT-13 | Real Terraform/backend/provider interoperability remains unverified. Backend generation is a recorded retirement: consumers declare backend blocks or pass `TF_BACKEND_FILES`/`TF_BACKEND_CONFIG`, and `TF_DYNAMODB_NAME` configures nothing. Explicit private exports and opt-in logging have fake-tool coverage; publication/logging remain non-transactional and log rotation/retention is consumer-managed. Ordered backend/variable configuration and explicit `TF_ENV` context are not automatic tenancy mappings or authentication. |
| PT-14 | Real vendor installation/runtime compatibility, version pinning/signature verification, broader partial-update/concurrency recovery, managed macOS installer, inherited identity matrix and live authentication. Linux installer command/failure boundaries have fake-tool coverage; non-Linux hosts must supply `AWS_BIN`. |
| PT-15 | Tool-preparation failure and service lifecycle/port fixtures; no real login or deployment was attempted. |
| PT-16 | Broader permission/concurrent-edit and live application-loading cases remain unverified. Legacy links without this SDK's ownership record are intentionally unmanaged, not adopted for cleanup. CLI installation is explicit. |
| PT-18 | Broader permission/symlink cases and platform portability. POSIX pty startup, normal exit, Ctrl-C cancellation, Ctrl-Z stop and `fg` recovery are covered; non-POSIX platforms and longer job-control lifecycles remain unverified. Native ownership cleanup preserves this SDK's unverifiable computed graph and cannot guarantee a fresh directory. Explicit Python receipt-based prune is separate and never removes unmanaged/modified files or empty directories. |
| PT-19 | All seven inventoried bin helpers are available (the symbols shell entry point requires its colocated primary). The old `src/sh` libraries/prompt/install support were surveyed and remain deferred public deliverables with no in-tree consumer; the shipped `review-sh` skill was corrected to stop documenting the absent loader. See [HELPERS.md](HELPERS.md). Real FontForge conversion/rendering, Bun/TypeScript/project-reference and ctags/complex-JS interoperability, font internal metadata, large collation corpora, broader platform and metadata/publication crash/concurrent-edit recovery remain unverified. No helper is retired by absence from the graph. |
| PT-20 | Examples and this evidence are available, but the complete migration matrix remains open until the rows above are validated. |

Language findings are in [KAME_SURPRISES.md](KAME_SURPRISES.md). The older
improvement documents are absent from this working tree; their removal is not
evidence that the associated SDK behavior has been restored or retired.
