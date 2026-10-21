# SDK interface

The SDK exposes a common command and configuration surface through
`src/km/sdk.kmk`. Select only the modules a project needs; modules contribute
targets and phase tasks to the shared interface.

## Include and module selection

`SDK_PATH` is an explicit path to the SDK. Create `Makefile.kmk` with a literal,
source-relative include (not Make's `$(SDK_PATH)` interpolation):

```kame
SDK_PATH = ./deps/sdk
SDK_MODULES = []

(include ./deps/sdk/src/km/sdk.kmk)
```

Install Kame separately; no Make bootstrap is shipped. `std` is always loaded,
so an empty module list provides the core commands. `SDK_MODULES` selects the rest:

`py`, `js`, `cljs`, `sh`, `www`, `tools`, `mise`, `github`, `opencode`, `release`,
`secrets`, `appdeploy`, `aws`, `tf`, `cloudflare`.

The compatibility default loads every module. `SDK_MODULES` accepts a typed list
or space-separated text. Set overrides before the include or use `NAME=VALUE`,
`--define`, or `--set`:

```sh
kame --define SDK_MODULES=py check
KAME_SDK_MODULES=sh kame check
kame --set 'SDK_MODULES=["py" "sh"]' check
```

There is no clone-during-include or `src/mk/*.pre.mk` hook.

## Commands and phases

With no target, `kame` runs `help`.

| Command | Purpose |
| --- | --- |
| `help` / `help-vars` | List contributed commands / SDK defaults and derived expressions with source locations, without evaluating secrets. |
| `info` | Show project identity; revision is printed, not baked into paths. |
| `prep` | Link SDK config and install requested tools. |
| `build` | Build contributed outputs. |
| `check`, `fmt`, `audit` | Check, format and audit. |
| `test` | Run contributed tests. |
| `run` | Prepare runtime files; does not start a server. |
| `shell` | Start `PROJECT_SHELL` through `CMD` with project identity; does not run prep. |
| `dist-info` | Observe declared distribution members on disk without building them. |
| `dist` / `dist-archive` | Prepare distribution files / archive declared `DIST_ALL` files under `PATH_DIST_ARCHIVE`. |
| `do clean` | Conservatively clean unchanged, historically owned outputs on supported hosts. |
| `py-dist-prune` | Explicitly remove recorded, unchanged stale Python copies; conflicts are preserved and reported. |

The lifecycle is expressed through these lists:

`PREP_ALL`, `BUILD_ALL`, `CHECK_ALL`, `FMT_ALL`, `AUDIT_ALL`, `TEST_ALL`,
`RUN_ALL`, `DIST_ALL`, and `DIST_TASKS`. Modules append with `+=`; projects can
append after the include. `CLEAN_ALL` is retired: cleanup does not recursively
delete arbitrary project directories. `DIST_ALL` is the publication manifest;
see [Distribution](ref-distribution.md).

`help-vars` lists source expressions and locations from std and selected SDK
modules, not evaluated project/CLI values. It does not inspect consumer source
files or fetch secret-bearing definitions. Native value inspection such as
`kame do cat NAME` evaluates the value and is not a safe substitute for secret
diagnostics.

`dist-info` deduplicates/sorts the declared manifest and reports byte sizes for
present regular files, `missing`, `symlink` (including dangling links), or
`not-file`. It does not run prep, demand missing producers, or make a fresh
distribution; it reports the current disk state. It uses Bash/GNU `stat`, not
file-content reads. Publication performs its own stricter validation.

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
outside source, dependency, test and VCS trees. `PATH_DIST_ARCHIVE` defaults to
the archive subdirectory of `PATH_DIST`. Modules may define additional output
settings.

### Legacy settings pending consumer review

These names appeared in `sdk.mk` but are not current Kame settings. Confirm
consumer usage before treating any as retired; the mappings below are candidates,
not a scope decision.

| Legacy setting | Current status / candidate migration |
| --- | --- |
| `PATH_RUN_TASK`, `PATH_RUN_DEPS` | No direct Kame setting. Kame owns task and file-artifact state; if consumers only relocated Make stamps/cache files, no equivalent path setting is needed. Use logical tasks and declared file outputs for project work. |
| `PATH_DIST_PACKAGE` | No old rule use was found; it appeared in the old README's path list. If consumers need package outputs, place them beneath `PATH_DIST`, declare published files in `DIST_ALL`, and use `DIST_TASKS` for packaging actions. |
| `BASE_PATH`, `BASE_PYTHONPATH` | Not Kame settings. The default command wrapper inherits the caller's `PATH` and `PYTHONPATH` and prepends project/dependency paths. Set those in the environment launching Kame, or provide an explicit typed `CMD` wrapper. |
| `BASE_LDLIBRARYPATH` | The legacy SDK declared this symbol but no use was found. If a consumer relied on it, configure the required runtime library path in its command environment explicitly. |

The consumer-use audit remains open in [the porting backlog](../PORTING_TODO.md#pt-05--make-configuration-module-selection-and-environment-honest).
