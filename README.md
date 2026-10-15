# sdk.km

Modular Kame SDK for preparing, checking, building, testing, and distributing a project. Vendor CLIs do the work. Recipes are Kash, not shell scripts.

This is a port of [sdk.mk](../sdk.mk). It is not a Makefile parser. See [PORTING_NOTES.md](PORTING_NOTES.md) for what changed.

## Install in a project

```sh
mkdir -p deps
git clone git@github.com:sebastien/sdk.km.git deps/sdk
```

```kame
SDK_PATH = ./deps/sdk
SDK_MODULES = "py js sh"

(include ./deps/sdk/src/km/sdk.kmk)

PREP_ALL += [./src/km/extra]
```

`SDK_PATH` is an explicit path (`./` in this repository). `SDK_MODULES` is a space-separated string, not a list, so this works:

```sh
kame --define SDK_MODULES=py check
KAME_SDK_MODULES=sh kame check
```

Set overrides before the include, or pass `NAME=VALUE` / `--define`. There is no clone-during-include and no `src/mk/*.pre.mk` hook.

## Commands

| Command | Purpose |
| --- | --- |
| `kame help` | List contributed commands. |
| `kame info` | Show project identity. Revision is printed, not baked into paths. |
| `kame prep` | Link SDK config and install requested tools. |
| `kame build` | Build contributed outputs. |
| `kame check`, `kame fmt`, `kame audit` | Check, format, and audit. |
| `kame test` | Run contributed tests. |
| `kame run` | Prepare runtime files. Does not start a server. |
| `kame dist` | Produce distribution files. |
| `kame dist-archive` | Pack `./dist` into `./dist/archive`. |
| `kame clean` | Remove `build`, `run`, and `dist`. |

`kame` with no target runs `help`.

## Arguments

Make stems are rule arguments:

```sh
kame tf-plan workspace=staging
kame aws-shell account=123 region=us-east-1 role=Admin
kame aws-sso-auth account=123 role=Admin
kame github-install spec=user/repo@version
kame tool-install name=psql manager=brew
```

`workspace=auto` (the default) uses `PROJECT-COMPONENT-ENVIRONMENT-DEPLOYMENT`.

## Layout

```text
src/                        sources, by language
deps/                       cloned dependencies and this SDK
build/                      intermediate outputs
run/                        runtime files and managed binaries
dist/                       distribution outputs
tests/                      *.test.py, *.test.js, *.test.ts, *.test.sh
```

Identity symbols: `PROJECT`, `COMPONENT`, `TENANCY`, `ENVIRONMENT`, `DEPLOYMENT`. The SDK ships no account, region, role, or credentials. Set `AWS_ACCOUNT`, `AWS_REGION`, and `AWS_ROLE` in the project.

## Modules

`std` is always loaded. The others follow `SDK_MODULES`:

`py`, `js`, `cljs`, `sh`, `www`, `tools`, `mise`, `github`, `opencode`, `release`, `secrets`, `appdeploy`, `aws`, `tf`, `cloudflare`.

Phase lists are `PREP_ALL`, `BUILD_ALL`, `CHECK_ALL`, `FMT_ALL`, `AUDIT_ALL`, `TEST_ALL`, `RUN_ALL`, `DIST_ALL`, and `CLEAN_ALL`. Modules append with `+=`. Append more after the include.

## License

[LICENSE.md](LICENSE.md)
