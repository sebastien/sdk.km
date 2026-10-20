# Porting notes

Port of `sdk.mk` onto Kame. High-level phases and vendor CLIs are kept. Make metaprogramming is not.

## Layout

- `Makefile.kmk` is this repository. `src/km/sdk.kmk` is the library front door.
- One `.kmk` per module. Make's `config.mk` / `rules.mk` / `lib.mk` split is gone.
- `etc/` stays installed data. It is not Kame source.
- No `.ktmpl` or `.kash` file. Recipes are vendor CLI invocations. A template or Kash script appears when a module has a real document or process graph, not to fill the sketch.
- Standalone helper and shell-library dispositions are listed individually in [HELPERS.md](HELPERS.md). They remain deferred public deliverables, not retired merely because modules do not call them.
- Empty NaturalDocs sections are omitted. A module with only rules does not grow blank SYMBOLS and ARTIFACTS banners.

## Consumer model

- Includes are relative to the file that contains them. The SDK cannot search the consumer tree for `src/mk/config.mk`, `*.pre.mk`, or `*.post.mk`.
- Set symbols before `(include ./deps/sdk/src/km/sdk.kmk)`, then append to phase lists.
- Project config/rules are ordinary explicit source-relative includes: include `./project/config.kmk` before the SDK and `./project/rules.kmk` afterward. Developer-local changes can use CLI/`KAME_*` overrides; no filesystem-probing optional include hook is implied.
- `SDK_PATH` is required and must be an explicit path. This repo sets `SDK_PATH = ./`.
- `SDK_MODULES` accepts typed lists or space-separated strings. Use `--set` for a typed list; `--define` replaces a definition with literal text.
- `PATH_SRC`, `PATH_DEPS`, `PATH_BUILD`, `PATH_RUN`, `PATH_DIST`, and `PATH_TESTS` configure roots. Output roots are restricted to explicit project-local paths outside source/dependency/test/VCS trees. Specific module settings remain available.
- There is no git clone while loading. Clone `deps/sdk` yourself.

## CLI

- `tf-plan@staging` is `kame tf-plan workspace=staging`.
- `aws-sso-auth--role@account` is `kame aws-sso-auth account=... role=...`.
- `workspace=auto` means `PROJECT-COMPONENT-ENVIRONMENT-DEPLOYMENT`. Argument defaults are literal text, not references, so the computed name cannot be the default itself.
- `print-%`, `list-%`, `def-%`, and `live-%` are not ported. Use native graph/watch commands and `help-vars` for SDK definition locations. `kame do cat NAME` evaluates a value: never use it to inspect secret-bearing definitions.

## Phases

- `PREP_ALL` and the other phase lists are Kame contributions (`+=`), not mutated Make variables.
- `DIST_ALL` contains only explicit files beneath `PATH_DIST`, outside `PATH_DIST_ARCHIVE`. Additional actions use `DIST_TASKS`. Python dependency files have individual artifact rules; archive recipes never recursively package the distribution tree.
- `CLEAN_ALL` is retired. Use `kame do clean` for conservative historical ownership cleanup, not recursive directory deletion.
- Phase names are bare tasks. Reusable work is a file rule. `task` (cached) is unused: the expensive steps already have file outputs.
- `www-run` and `cloudflare-dev` are services. `kame run` does not start them. Make's `run` did not start the server either; it built `RUN_ALL` links.
- Catch-all `run/%` and `%.gz` rules are not ported. They matched too much.

## Corrections

- Archives default to `PATH_DIST_ARCHIVE/PROJECT.tar.*`. A supplied pure `REVISION` adds a suffix; Git/date never run during registration. The Bash boundary normalizes member order, timestamp, numeric ownership and compressor metadata, preserves modes, and atomically publishes successful output.
- Secrets are fetched only by a reached `:env $SECRETS_ENV` consumer. The fake-producer acceptance check preserves whitespace, shell operators and terminal newlines. Optional `secrets-export` writes a private Bash-only file; later recipes do not inherit its exports, and Kash cannot source it. Only one producer framing LF is removed.
- `py-fmt` runs `ruff check --fix` and `uv fmt`. Make defined `uv fmt` and never called it.
- `td-init` / `td-unlock` typos are not ported.
- Help reads a contributed `HELP` list. It does not grep `##` comments.
- Terraform plan does not retry init. Run `tf-init` yourself. The Make retry lived inside a shell macro and called Make again.
- Terraform operations synchronize regular files from `TF_SOURCE_PATH` before invoking the CLI. A workspace-local `.sdk-sources.json` manifest permits removal of previously copied sources without deleting state, provider caches, or unrelated files. Pre-manifest stale copies remain untouched; failed copies may remain untracked until a successful retry. Source symlinks and destination directory conflicts are rejected. Workspace arguments must be simple names; init selects/creates the actual workspace, and subsequent operations select it. `tf-clean` removes only manifest-owned sources.
- AWS identity is `AWS_ACCOUNT`, `AWS_REGION`, and `AWS_ROLE`. There is no generated `AWS_ENV_<tenancy>_<environment>` variable.
- OpenCode prep links selected SDK/dependency skills, agents and rules, checks CLI availability by default, and never installs automatically. Assets-only prep can disable the check explicitly. Its private runtime manifest records only newly created links in this project. Explicit prep removes deselected recorded links only when their exact target is unchanged; existing matching links and user replacements are not adopted or deleted. Loading never reconciles files.
- Dotfiles are an explicit list, not a scan of `SDK_PATH`. `.ruff.toml` is requested only when Python sources exist.
- `file_find`'s 10-level cap is `**`.
- Distribution identity for appdeploy follows `APPDEPLOY_SCRIPTS` (default `env`, `run`, `check`), restricted to existing selected scripts. The copy rule is still a pattern; `DIST_ALL` is the declared set.
- Squint compilation declares `.mjs` artifacts under `./build/lib/cljs`, separate from copied JavaScript and compiled TypeScript. `cljs-check` aggregates compilation rather than hiding undeclared outputs.
- XML-derived pages distribute under `www/xml/`; authored HTML remains under `www/`. One producer resolves the selected category and rejects actual destination collisions. Compiled CSS uses `lib/css/compiled/` with the same collision rule.
- JS and TS modules have distinct build/distribution trees (`lib/js` and `lib/ts`) and contribute without bundle entries. Conventional entry precedence is TS then JS. With `www`, bundles default inside the web distribution. Ordinary authored HTML is retained unless typed `WWW_BUNDLE=:true` reserves the index; `www-bundle` requires that explicit mode, with one HTML producer rather than a competing reserved filename.
- `curl | sh` for mise, and the OpenCode installer, stay explicit process pipes. They are not wrapped.
- Recipes are Kash (`SHELL = kash`), not Bash. `CMD` is a nonempty argv prefix, spread as `$...CMD`. The default authored Bash environment boundary composes dependency paths, and optionally invokes selected managed mise. Lists splice; strings do not split. No shell fallback is hidden inside Kash.
- `release` never commits. Synchronize `VERSION`/package metadata and typed `RELEASE_VERSION_TASKS` using `update-version`, review/commit yourself, then supply a full clean `RELEASE_REVISION`. Ordered check/test/dist gates and final validation precede tag/push/deploy. The publication manifest defaults to `DIST_ALL`; nested Kame invocations are gone. Existing tags fail rather than silently bumping.
- `package.json` is rewritten with Kame `json`, not tab-indented Node.
- `sh-test` fails on the first failing test instead of counting them.

## What a module may assume

- `std` is always loaded. Other modules are not. `USE_TOOLS` lives in `std` so `mise` can read it when `tools` is disabled.
- `www` defines fallback `BUN` and `JS_BUNDLE_OUTPUT` when `js` is off.
- Secrets works alone with an explicit executable-path `SECRETS_BIN`; the managed default requires `tools` or a pre-existing binary.

## Evidence and outstanding scope

[VALIDATION.md](VALIDATION.md) records the executable acceptance coverage and
remaining workflow gaps. Parser success is not vendor execution evidence. Live
authentication, server lifecycle, deployment, and non-Linux installation remain
unverified; no retirement is inferred from these deferrals.
