# SDK interface

The SDK exposes a common command and configuration surface through
`src/km/sdk.km`. Select only the modules a project needs; modules contribute
targets and phase tasks to the shared interface. Names follow
[the conventions](ref-conventions.md).

## Include and module selection

`SDK_PATH` is an explicit path to the SDK. Create `Kamefile` with a literal,
source-relative include:

```kame
SDK_PATH = "./deps/sdk"
SDK_MODULES = []

include ./deps/sdk/src/km/sdk.km
```

Use Kame 0.7 and its unified grammar. In project declarations, use `task`/`rule`,
comma-separated lists, `{key: value}` records, `true`/`false` booleans, and
`${EXPR}` expansions. **Foreign-shell recipes** still use `@{EXPR}` for Kame
interpolation.

Install Kame separately. `std` and `dist` always
load. Do not list them in `SDK_MODULES`, which selects optional modules:

`py`, `js`, `cljs`, `sh`, `www`, `tools`, `mise`, `github`, `opencode`, `release`,
`secrets`, `scripts`, `aws`, `tf`, `cloudflare`, `archive`.

`SDK_MODULES` defaults to `[]`. Discovery of `src/km/sdk/*/config.km`
defines candidate names, not which modules run. The loader excludes the
built-ins `std` and `dist` and the shared `bun` module from optional selections.
`SDK_MODULES` accepts a typed list or space-separated text; explicit selections
load in the given order. Loading requires a native Kame with batch includes and
read access to the SDK's `src/km/sdk/` directory. For an SDK outside the project
root, grant that directory explicitly alongside project reads, for example
`kame --allow-read=. --allow-read=../sdk/src/km check`.

Set overrides before the include or use `NAME=VALUE`, `--define`, or `--set`:

```sh
kame --define SDK_MODULES=py check
KAME_SDK_MODULES=sh kame check
kame --set 'SDK_MODULES=["py", "sh"]' check
```

To inspect the same selection without running recipes, put overrides after
`do plan`: `kame do plan --set 'SDK_MODULES=["py", "sh"]' check`.
Omitting `do` treats `plan` as a build target.

## Commands and phases

With no target, `kame` runs `DEFAULT_RULE` (`help` by default).

| Command | Purpose |
| --- | --- |
| `help` / `help-vars` | List contributed commands / SDK defaults and derived expressions with source locations, without evaluating secrets. |
| `info` | Show project identity; revision is printed, not baked into paths. |
| `todo` | List TODO and FIXME comments under `PATH_SRC`. |
| `deps` | Provision configured GitHub and manifest checkouts. |
| `setup` | Install selected tools and packages, link requested configs and reconcile selected integrations. |
| `build` | Build contributed outputs. |
| `check`, `fmt`, `audit` | Check, format and audit. |
| `test` | Run contributed tests. |
| `run` | Prepare runtime files; does not start a server. |
| `shell` | Start `PROJECT_SHELL` through `CMD` with project identity; no setup. |
| `dist-info` | Observe declared distribution members on disk without building them. |
| `dist` | Build declared files and run distribution actions. |
| `package` | With `archive` enabled, compress declared files under `PATH_DIST_ARCHIVE`. |
| `do clean` | Conservatively clean unchanged, historically owned outputs on supported hosts. |
| `py-dist-prune` | Explicitly remove recorded, unchanged stale Python copies; conflicts are preserved and reported. |

The lifecycle is expressed through these lists:

`DEPS_TASKS`, `SETUP_TASKS`, `BUILD_OUTPUTS`, `CHECK_TASKS`, `FMT_TASKS`,
`AUDIT_TASKS`, `TEST_TASKS`, `RUN_OUTPUTS`, `DIST_FILES`, and `DIST_TASKS`.
Modules append with `+=`; projects can
append after the include. Cleanup does not recursively delete arbitrary project
directories. `DIST_FILES` is the publication manifest; see
[Distribution](ref-distribution.md).

`help-vars` lists source expressions and locations from both core and selected SDK
modules, not evaluated project/CLI values. It does not inspect consumer source
files or fetch secret-bearing definitions. Native value inspection such as
`kame do cat NAME` evaluates the value and is not a safe substitute for secret
diagnostics.

`dist-info` deduplicates/sorts the declared manifest and reports byte sizes for
present regular files, `missing`, `symlink` (including dangling links), or
`not-file`. It does not run setup, demand missing producers, or make a fresh
distribution; it reports the current disk state. It uses Bash/GNU `stat`, not
file-content reads. Publication performs its own stricter validation.

Ordinary SDK phases do not depend on `deps` or `setup`. This is not an offline
guarantee: project rules, tool wrappers and package runners have their own
effects. Explicit `py-dist-prune` still requires `deps` to avoid treating
absent checkouts as deleted sources.

## Rule arguments

Rule arguments use `name=value`:

```sh
kame tf-plan workspace=staging
kame aws-shell account=123 region=us-east-1 role=Admin
kame aws-sso-auth account=123 role=Admin
kame github-checkout spec=user/repo@version
kame tools-install name=psql manager=brew
```

`workspace=auto` (the default) resolves to
`PROJECT-COMPONENT-ENVIRONMENT-DEPLOYMENT`.

## Project layout and identity

| Path | Purpose |
| --- | --- |
| `src/` | Sources, organized by language. |
| `deps/` | Cloned dependencies and the SDK. |
| `build/` | Intermediate outputs. |
| `run/` | Runtime files and managed binaries. |
| `dist/` | Distribution outputs. |
| `tests/` | `*.test.py`, `*.test.js`, `*.test.ts`, `*.test.sh`. |

Identity symbols are `PROJECT`, `COMPONENT`, `TENANCY`, `ENVIRONMENT` and
`DEPLOYMENT`. The SDK ships no account, region, role or credential values;
projects configure provider-specific identity such as `AWS_ACCOUNT`,
`AWS_REGION` and `AWS_ROLE` themselves.

Override `PATH_SRC`, `PATH_DEPS`, `PATH_BUILD`, `PATH_RUN`, `PATH_DIST` and
`PATH_TESTS` before including the SDK, using normalized explicit paths such as
`./source` and `./out/dist`. `PATH_BUILD`, `PATH_RUN` and `PATH_DIST` are
validated at load to stay inside the project and outside source, dependency,
test, VCS and `.kame` engine-state trees; keep other configured roots and module
paths within the same boundaries. Runtime publication refuses outputs outside
the project, inside `.kame`, or at or through symlinks. `PATH_DIST_ARCHIVE`
defaults to the archive subdirectory of `PATH_DIST`. Module paths derive from
these roots and stay individually overridable: `JS_BUILD_PATH`, `JS_DIST_PATH`,
`WWW_DIST_PATH`, `CLJS_BUILD_PATH`, `CLJS_DIST_PATH`, `CLJS_SOURCE_PATH`,
`TF_SOURCE_PATH`, `TF_RUN_PATH` and `CLOUDFLARE_PAGES_PATH`. Discovery,
producers, commands and authored cleanup read the configured roots; no recipe
assumes a default layout. `PY_DIST_OWNERSHIP` (`./.sdk/py-dist`) is project-private
state kept outside the transient runtime root by design, not another output root.

With `sh` enabled, `test` includes `sh-test`. Python dependency copies are part
of `dist`.
