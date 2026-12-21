# SDK interface

The SDK exposes a common command and configuration surface through
`src/km/sdk.km`. Select only the modules a project needs; modules contribute
targets and phase tasks to the shared interface. Names follow
[the conventions](ref-conventions.md).

## Include and module selection

`SDK_PATH` is an explicit path to the SDK. Create `Kamefile` with a literal,
source-relative include (not Make's `$(SDK_PATH)` interpolation):

```kame
SDK_PATH = "./deps/sdk"
SDK_MODULES = []

include ./deps/sdk/src/km/sdk.km
```

Use Kame 0.7 and its unified grammar. For existing consumers, rename
`Makefile.kmk` to `Kamefile` (or `Makefile.km`) and update the SDK include.
In project declarations, use `task`/`rule`, comma-separated lists, `{key: value}`
records, `true`/`false` booleans, and `${EXPR}` expansions. **Foreign-shell
recipes** still use `@{EXPR}` for Kame interpolation.

Install Kame separately; no Make bootstrap is shipped. `std` and `dist` always
load. Do not list them in `SDK_MODULES`, which selects optional modules:

`py`, `js`, `cljs`, `sh`, `www`, `tools`, `mise`, `github`, `opencode`, `release`,
`secrets`, `scripts`, `aws`, `tf`, `cloudflare`, `archive`.

`SDK_MODULES` defaults to `[]`. Discovery of `src/km/sdk/*/config.km`
defines available names, not which modules run.
`SDK_MODULES` accepts a typed list or space-separated text; explicit selections
load in the given order. Loading requires a native Kame with batch includes and
read access to the SDK's `src/km/sdk/` directory. For an SDK outside the project
root, grant that directory explicitly, alongside any project reads.

Set overrides before the include or use `NAME=VALUE`, `--define`, or `--set`:

```sh
kame --define SDK_MODULES=py check
KAME_SDK_MODULES=sh kame check
kame --set 'SDK_MODULES=["py", "sh"]' check
```

There is no clone-during-include or `src/mk/*.pre.mk` hook.

## Commands and phases

With no target, `kame` runs `help`.

| Command | Purpose |
| --- | --- |
| `help` / `help-vars` | List contributed commands / SDK defaults and derived expressions with source locations, without evaluating secrets. |
| `info` | Show project identity; revision is printed, not baked into paths. |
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
append after the include. `CLEAN_ALL` is retired: cleanup does not recursively
delete arbitrary project directories. `DIST_FILES` is the publication manifest;
see [Distribution](ref-distribution.md).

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

## Migrating script publication

Replace `appdeploy` in `SDK_MODULES` with `scripts`, `appdeploy-dist` with
`scripts-dist`, and `APPDEPLOY_SCRIPTS` with `SCRIPTS_NAMES`. The derived
inventories are `SCRIPTS_SOURCES` and `SCRIPTS_DIST_FILES`. The default
script names and destinations are unchanged. Add any directly requested
scripts to `SCRIPTS_NAMES` before building them.

## Migrating Bun settings and tasks

Replace `JS_BUILD_CONFIGS` with `BUN_CONFIGS`, `js-install` with `bun-install`,
and `js-prep` with `bun-setup`. These settings and tasks are available with
`js`, `cljs` or `www`. A nonempty `USE_BUN` now contributes to `setup` even
without `js`. Leave it empty if you only need the installed compiler.

## Migrating phase lists and archives

Rename project contributions and overrides before building. Old names no
longer contribute to the graph.

| Previous | Current |
| --- | --- |
| `BUILD_ALL`, `RUN_ALL` | `BUILD_OUTPUTS`, `RUN_OUTPUTS` |
| `CHECK_ALL`, `FMT_ALL`, `AUDIT_ALL`, `TEST_ALL` | `CHECK_TASKS`, `FMT_TASKS`, `AUDIT_TASKS`, `TEST_TASKS` |
| `DIST_ALL`, `std-dist-files ()` | `DIST_FILES`, `dist-files ()` |
| `WWW_ALL`, `CLJS_DIST_OUTPUTS` | `WWW_DIST_FILES`, `CLJS_DIST_FILES` |
| `PY_DIST`, `JS_MODULE_DIST` | `PY_DIST_FILES`, `JS_MODULE_DIST_FILES` |
| `APPDEPLOY_DIST`, `APPDEPLOY_DIST_FILES` | `SCRIPTS_DIST_FILES` |
| `dist-archive` | Enable `archive` and run `kame package` |
| `DIST_NAME`, `REVISION`, `DIST_FORMATS` | `ARCHIVE_NAME`, `ARCHIVE_REVISION`, `ARCHIVE_FORMATS` |
| `COMPRESS_*_LEVEL` | `ARCHIVE_*_LEVEL` |

## Moving from prep

`prep` and `PREP_ALL` are retired. There are no compatibility aliases.

1. Set `SDK_MODULES` explicitly. Include `sh` to run Bash tests, `tools`
   for manifest checkout or vendored tools, and `github` for `USE_GITHUB`.
   Language-specific source and test defaults now live with their modules.
2. Move checkout contributions to `DEPS_TASKS` and installation or configuration
   contributions to `SETUP_TASKS`. Replace project prerequisites on `prep`
   with the specific files or tasks needed by each producer.
3. Select any desired links in `SDK_CONFIGS` (`editorconfig`, `prettierrc`,
   `biome`, `opencode`, `ruff`) and requested packages in `USE_TOOLS`.
   Both default to `[]`; `multiplex` is no longer implicitly installed.
4. Run `kame deps` before `kame setup`, then run build, verification or release
   commands. Use separate invocations so checkout and package changes are
   visible to source discovery. Skip either step if it has no contributions.

Ordinary SDK phases do not depend on either bootstrap task. This is not an
offline guarantee: project rules, tool wrappers and package runners have their
own effects. Explicit `py-dist-prune` still requires `deps` to avoid treating
absent checkouts as deleted sources.

## Rule arguments

Make stems are rule arguments:

```sh
kame tf-plan workspace=staging
kame aws-shell account=123 region=us-east-1 role=Admin
kame aws-sso-auth account=123 role=Admin
kame github-install spec=user/repo@version
kame tool-install name=psql manager=brew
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
`DEPLOYMENT`. The SDK ships no account, region, role or credentials; projects
configure provider-specific identity such as `AWS_ACCOUNT`, `AWS_REGION` and
`AWS_ROLE` themselves.

Override `PATH_SRC`, `PATH_DEPS`, `PATH_BUILD`, `PATH_RUN`, `PATH_DIST` and
`PATH_TESTS` before including the SDK, using normalized explicit paths such as
`./source` and `./out/dist`. Output roots must stay inside the project and
outside source, dependency, test, VCS and `.kame` engine-state trees. `PATH_DIST_ARCHIVE` defaults to
the archive subdirectory of `PATH_DIST`. Module paths derive from these roots and
stay individually overridable: `JS_BUILD_PATH`, `JS_DIST_PATH`, `WWW_DIST_PATH`,
`CLJS_BUILD_PATH`, `CLJS_DIST_PATH`, `CLJS_SOURCE_PATH`, `TF_SOURCE_PATH`, `TF_RUN_PATH` and
`CLOUDFLARE_PAGES_PATH`. Discovery, producers, commands and authored cleanup read
the configured roots; no recipe assumes a default layout. `PY_DIST_OWNERSHIP`
(`./.sdk/py-dist`) is project-private state kept outside the transient runtime
root by design, not another output root.

### Legacy settings

This SDK is a refactor, not a compatibility shim. An old `sdk.mk` name is either
renamed once below or retired; no alias is defined, and setting a retired name
has no effect. The convention is one name per setting
([conventions](ref-conventions.md)).

| Legacy setting | Current status |
| --- | --- |
| `OPENCODE_BIN`, `JS_BIN`, `PY_UV_BIN`, `PY_DIST_BIN`, `WWW_PYTHON_BIN`, `WWW_TIDY_BIN`, `WWW_XSLT_BIN`, `SH_CHECK_BIN`, `SH_FMT_BIN`, `TF_BIN` | Retired. Select the corresponding executable with `--tool NAME=PATH`; see [toolchain](ref-runtime.md#command-environment). |
| `BUN` | `--tool bun=PATH` |
| `USE_NODE` | `USE_BUN` (Bun package specifications) |
| `BUN_VERSION` | Retired. The SDK never installed Bun; supply it through startup `PATH` or `--tool bun=PATH`. |
| `NODE`, `NPM`, `NODE_VERSION` | Retired. JavaScript commands support Bun only. |
| `PYTHON` | `PY_BIN` |
| `PYTHON_VERSION` | `PY_VERSION` |
| `UV` | `--tool uv=PATH` |
| `HTMLTIDY` | `--tool tidy=PATH` |
| `SHELLCHECK`, `SHELLCHECK_OPTS` | `--tool shellcheck=PATH`, `SH_CHECK_OPTS` |
| `SHFMT`, `SHFMT_OPTS` | `--tool shfmt=PATH`, `SH_FMT_OPTS` |
| `TF_CLI` | `--tool terraform=PATH` |
| `JS_RUNTIME` | Retired. Bun is the only runtime; configure `--tool bun=PATH` and `CMD`. |
| `AWS_SSO_TENANCY` | Retired. Configure SSO through the AWS CLI. |
| `TF_DYNAMODB_NAME` | Retired. It did not configure a backend or lock table. |
| `SH_AUDIT_SOURCES` | `SH_SOURCES`, shared by audit and formatting. |
| `CLJS_CONFIG` | `CLJS_CONFIG_INPUT`, a tracking-only dependency, not a compiler-config selector. |
| `TERRAFORM_WORKSPACE` | `TF_WORKSPACE` and the `workspace=` argument |
| `TERRAFORM_INTERACTIVE` | `NO_INTERACTIVE` |
| `TERRAFORM_DEPS` | Retired. The legacy symbol was declared with no rule using it. |
| `SOURCES_TFVARS` | Retired. Pass files with `TF_VAR_FILES`; Terraform discovers `.auto.tfvars` itself. |
| `TF_AWS_PROVIDER_URL` | Retired. Set the endpoint through `TF_ENV` (for example `AWS_ENDPOINT_URL`) or provider configuration. |
| `DEPS_PATH`, `DEPS_BIN` | `PATH_DEPS`; managed executables stay under `PATH_RUN/bin` |
| `DEPS_PYTHONPATH`, `DEPS_JSPATH`, `DEPS_PY_MODULES`, `DEPS_JS_MODULES`, `DEPS_CSS_MODULES`, `DEPS_PY_SOURCES` | Retired. Sources are discovered under `PATH_DEPS` and import paths are composed by the command wrapper. |
| `PORT` | `WWW_PORT` |
| `WWW_PATH` | `WWW_SERVE_PATH` |
| `WWW_DIST_MODE` | `WWW_BUNDLE` / `WWW_BUNDLE_DEBUG` typed booleans |
| `WWW_BUNDLE_INDEX`, `WWW_BUNDLE_DEBUG_INDEX` | The same booleans; paths come from `JS_BUNDLE_OUTPUT` / `JS_BUNDLE_DEBUG_OUTPUT` |
| `WWW_BUNDLE_UICSS`, `WWW_BUNDLE_CSS` | `WWW_BUNDLE_STYLES` |
| `CLOUDFLARE_WRANGLER`, `CLOUDFLARE_BIN` | `CLOUDFLARE_COMMAND` (a complete typed argv list, including wrappers) |
| `CLOUDFLARE_WRANGLER_PORT` | `CLOUDFLARE_PORT` |
| `CLOUDFLARE_PAGES_ALL` | Retired. Deployment membership is `DIST_FILES` beneath `CLOUDFLARE_PAGES_PATH`. |
| `PROJECT_VERSION_FILE` | Retired. `VERSION` is the source; project tasks synchronize other files. See [Release](ref-release.md). |
| `PATH_RUN_TASK`, `PATH_RUN_DEPS` | Retired. Logical tasks and declared file artifacts replace Make stamps and cache files. |
| `PATH_DIST_PACKAGE` | Retired. Declare publishable outputs beneath `PATH_DIST` with `DIST_FILES`. |
| `BASE_PATH`, `BASE_PYTHONPATH`, `BASE_LDLIBRARYPATH` | Retired. Set the environment launching Kame, or provide a typed `CMD` wrapper. |
| `GIT`, `TERM` | Retired. Git and terminal settings come from the invoking environment. |
| `MISE_DEBUG`, `MISE_QUIET` | Retired. Configure mise itself; the SDK passes no debug flags. |

Retired aggregates have no replacement because the phase lists are the interface:
`BUILD_JS`, `BUILD_TF`, `CLJS_BUILD_ALL`, `CLJS_RUN`, `SOURCES_ALL`, `TESTS_ALL`,
`DEPS_ALL`, `PACKAGE_ALL`, `FMT_PREFIX`, `CLEAN_ALL`, `SDK_HLO`, `SDK_LOGGING`,
`SHORTCODES`, `SYSTEM_PACKAGE_MANAGER`, and the colour variables.

Task aliases are not retained: use `check` rather than `lint`, `tf-init` rather
than `tf-workspace` and `cljs-build` rather than `cljs-check`. With `sh`
enabled, `test` includes `sh-test`. Python dependency copies are part
of `dist`, without a separate `py-dist-deps` aggregate.
