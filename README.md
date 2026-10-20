```
 ▄▄▄▄▄▄ ▄▄▄▄▄▄  ▄▄▄ ▄▄▄    ▄▄▄ ▄▄▄ ▄▄▄▄▄▄▄▄
░░░ ░░░ ░░░ ░░░ ░░░ ░░░    ░░░ ░░░ ░░░ ░ ░░░
▒▓▒ ▒▒▒ ▒▓▒ ▒▒▒ ▒▓▒ ▒▒▒    ▒▓▒ ▒▒▒ ▒▓▒ ▒ ▒▒▒
▓▓▓ ▓▓▓ ▓▓▓ ▓▓▓ ▓▓▓ ▓▓▓    ▓▓▓ ▓▓▓ ▓▓▓ ▓ ▓▓▓
▓▒▓ ▓▓▓ ▓▒▓ ▓▓▓ ▓▒▓ ▓▓▓    ▓▒▓ ▓▓▓ ▓▒▓ ▓ ▓▓▓
▒▒▒     ▒▒▒ ▒▒▒ ▒▒▒ ▒▒▒    ▒▒▒ ▒▒▒ ▒▒▒ ▒ ▒▒▒
 ▓▓▓▓▓  ▓▓▓ ▓▓▓ ▓▓▓▓▓▓     ▓▓▓▓▓▓  ▓▓▓   ▓▓▓
    ░▒░ ░░░ ░▒░ ░░░ ░▒░    ░░░ ░▒░ ░░░   ░▒░
░░░ ░░░ ░░░ ░░░ ░░░ ░░░    ░░░ ░░░ ░░░   ░░░
▒▒▒ ▒░▒ ▒▒▒ ▒░▒ ▒▒▒ ▒░▒    ▒▒▒ ▒░▒ ▒▒▒   ▒░▒
▓▓▓ ▓▓▓ ▓▓▓ ▓▓▓ ▓▓▓ ▓▓▓ ▓▓ ▓▓▓ ▓▓▓ ▓▓▓   ▓▓▓
▀▀▀▀▀▀  ▀▀▀▀▀▀  ▀▀▀ ▀▀▀ ▀▀ ▀▀▀ ▀▀▀ ▀▀▀   ▀▀▀
```

`sdk.km` is a modular SDK for [`kame`](https://github.com/sebastien/kame), a
modern make-like build system and automation engine. `sdk.km` currently supports:

- Provisioning tools through `mise`
- Manages secrets with [littlesecrets](https://github.com/littletoolkit/littlesecrets)
- Automatic support for `python`, `javascript`, `typescript`, `terraform`
- Integration with `aws`, `cloudflare`, `opencode`, `github`

The build system is based on the following phases:

- `prep` for preparation of tools and environment
- `build` for building assets
- `run` for preparing runtime files; service targets start services explicitly
- `dist` for preparing distribution assets
- module-specific commands for deploying to infrastructure
- `release` for releasing

The above is supported by:

- `test` to run tests
- `fmt` to format and lint
- project-defined targets for CI

## Install in a project

The executable baseline validated here is **Kame 0.3.1, native C,
`e947f018b8a5`**. The older 0.3.0 baseline is not supported: its Kash parser
rejects argv-prefix spreading. Obtain Kame from its
[upstream installation instructions](https://github.com/sebastien/kame#readme),
check `kame --version`, then run `bash automation/acceptance.sh` in this SDK
checkout. A version number alone does not prove that another backend/build has
the tested behavior. No toolchain is downloaded by SDK includes.

SDK-authored helpers currently require Bash 4.4+ and GNU coreutils; archives also
require GNU tar and the selected compressor. Linux is acceptance-validated;
other hosts/backends remain unverified.

```sh
mkdir -p deps
git clone git@github.com:sebastien/sdk.km.git deps/sdk
```

```kame
SDK_PATH = ./deps/sdk
SDK_MODULES = ["py" "js" "sh"]

(include ./deps/sdk/src/km/sdk.kmk)

PREP_ALL += ["project-prep"]

project-prep :
	echo "Prepare project-specific tools here"
```

`SDK_PATH` is an explicit path (`./` in this repository). `SDK_MODULES` accepts a typed list or space-separated text, so this works:

```sh
kame --define SDK_MODULES=py check
KAME_SDK_MODULES=sh kame check
kame --set 'SDK_MODULES=["py" "sh"]' check
```

Set overrides before the include, or pass `NAME=VALUE` / `--define`. There is no clone-during-include and no `src/mk/*.pre.mk` hook.

## Commands

| Command | Purpose |
| --- | --- |
| `kame help` | List contributed commands. |
| `kame help-vars` | List SDK defaults/derived expressions with source locations, without evaluating secrets. |
| `kame info` | Show project identity. Revision is printed, not baked into paths. |
| `kame prep` | Link SDK config and install requested tools. |
| `kame build` | Build contributed outputs. |
| `kame check`, `kame fmt`, `kame audit` | Check, format, and audit. |
| `kame test` | Run contributed tests. |
| `kame run` | Prepare runtime files. Does not start a server. |
| `kame dist` | Produce distribution files. |
| `kame dist-archive` | Archive declared `DIST_ALL` files under `./dist/archive`. |
| `kame do clean` | Conservatively clean unchanged, historically owned outputs on supported hosts. |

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

Override `PATH_SRC`, `PATH_DEPS`, `PATH_BUILD`, `PATH_RUN`, `PATH_DIST`, and
`PATH_TESTS` before including the SDK, using normalized explicit paths such as
`./source` and `./out/dist`. Output roots must stay inside the project, outside
source/dependency/test/VCS trees. `PATH_DIST_ARCHIVE` defaults to the archive
subdirectory of `PATH_DIST`. Module-specific output settings remain available.
Use selected modules: the compatibility default still loads every module.

## Modules

`std` is always loaded. The others follow `SDK_MODULES`:

`py`, `js`, `cljs`, `sh`, `www`, `tools`, `mise`, `github`, `opencode`, `release`, `secrets`, `appdeploy`, `aws`, `tf`, `cloudflare`.

Phase lists are `PREP_ALL`, `BUILD_ALL`, `CHECK_ALL`, `FMT_ALL`, `AUDIT_ALL`,
`TEST_ALL`, `RUN_ALL`, `DIST_ALL`, and `DIST_TASKS`. Modules append with `+=`.
Append more after the include. `CLEAN_ALL` is retired; cleanup never recursively
deletes arbitrary project directories.

`DIST_ALL` is a typed list of explicit regular-file paths beneath `PATH_DIST`, excluding
`PATH_DIST_ARCHIVE`. Put additional distribution actions in `DIST_TASKS`, not in
the publication manifest. Archives include only declared files, including Python
dependency package files; stale files elsewhere in `dist` are not published.
Dependency package files must have unique distribution destinations. Publication
rejects symlinks, including symlinked parent directories.

`APPDEPLOY_SCRIPTS` selects script basenames (typed list or legacy text); missing
scripts are skipped, unselected scripts are not included, and source executable
permissions are preserved. ClojureScript compiles to declared `.mjs` outputs
under `PATH_BUILD/lib/cljs`, preserving paths relative to `PATH_SRC/cljs`.
`CLJS_RUN` selects the Squint package specification (default `squint-cljs`);
the command is `bun x --package PACKAGE squint compile ...`. Squint reads the
conventional `./squint.edn`; arbitrary configuration-file selection is not exposed.
`cljs-check` checks by requesting those artifacts. Raw JSX output is unsupported.

Web output settings use `WWW_BUILD_HTML`, `WWW_BUILD_XML`, `WWW_DIST_HTML`, and
`WWW_DIST_CSS`; the unprefixed names remain compatibility defaults. `mise-prep`
is the canonical task name; `prep-mise` remains an alias.

## Execution and migration contracts

- Command flags are typed lists (`--set 'BANDIT_OPTS=["-ll"]'`), not shell text.
  Default `CMD` is a typed argv prefix using the authored `with-env.sh` boundary.
  Children retain inherited environment variables and gain project/dependency
  executable, Python and Node import paths. With a selected `mise` module and
  detected config, it runs through `MISE_BIN x --`; prep installs configured tools.
  Review configuration and run `kame mise-trust` explicitly when required by mise.
  `MISE_BIN` is an executable path. `MISE_CONFIGS` inventories config inputs and
  controls discovery, not arbitrary file selection: mise itself owns selection
  (including inherited `MISE_ENV` for environment-specific configurations).
  Override commands with `--set 'CMD=["env"]'`, not shell text. Command overrides
  replace this default environment wrapper too. No environment-read grants are needed.
- `shell` additionally exports `PROJECT`, `COMPONENT`, `TENANCY`, `ENVIRONMENT`,
  `DEPLOYMENT`, and `SDK_PATH`. Ordinary commands inherit caller identity unless
  supplied explicitly. `NO_COLOR=1` and `NO_INTERACTIVE=1` are SDK configuration;
  use `KAME_NO_COLOR=1` / `KAME_NO_INTERACTIVE=1` for environment configuration.
  Noninteractive policy currently covers Terraform input and missing AWS SSO
  profile setup; it is not a global guarantee about every vendor installer.
- `USE_PYTHON` accepts requirement strings such as `["rich==13.9.4"]`; `py-prep`
  installs into project `.venv`, never system Python. `USE_NODE` accepts Bun
  package specifications. Package preparation is an intentional task on prep,
  not an installation-success stamp; empty `py-prep`/`js-prep` selections do nothing.
  Python prep refuses
  a symlinked `.venv` so it cannot silently modify an external environment.
  Review an existing environment before changing its Python interpreter version.
  JavaScript commands support Bun only;
  `BUN`/`CMD` override invocation, not compiler/runtime semantics.
- GitHub prep clones only missing `owner/repo[@revision]` dependencies. Existing
  repository roots (including symlinked development checkouts) must match the
  configured remote and requested commit; mismatch fails without checkout/fetch.
  Dirty files and detached HEAD are preserved. Omit the revision to leave an
  existing development revision alone, or use a tag/full commit for a stable pin.
- Shell audit/format selection uses typed `SH_SOURCES` and `SH_AUDIT_SOURCES`
  lists, with `SHELLCHECK`/`SHFMT` executable overrides and typed `*_OPTS` lists.
  Direct tasks wait for `PREP_ALL`; install tools explicitly or contribute their
  preparation through that list. Empty selections invoke no linter/formatter.
- JS and TS libraries distribute without a bundle entry, into separate
  `lib/js` and `lib/ts` trees. Conventional entries prefer TS over JS. Bundle
  files default beneath `WWW_DIST_PATH` when `www` is selected, otherwise beneath
  `PATH_DIST`. Sidecars are not yet fully declared; see [validation status](VALIDATION.md).
- Web distributions include authored HTML/CSS, JS/TS modules, JSON, data,
  static files and compiled CSS. XML pages use `www/xml/`; compiled CSS uses
  `www/lib/css/compiled/`. Conflicting authored destinations fail rather than
  silently dropping a category. `kame --set WWW_BUNDLE=:true www-bundle` reserves
  `index.html` for the bundle page. Without this typed flag, all authored HTML,
  including `index.html` and `bundle.html`, stays ordinary tidied HTML. Ordinary
  `WWW_BUNDLE=:true` CLI assignment would be string data. Bundle mode still
  needs a complete JS build.
- `SECRETS_ENV` is a lazy typed record. A consumer uses `:env $SECRETS_ENV` after
  depending on `secrets-prep`. Set an executable-path `SECRETS_BIN`, or select
  `tools` for the managed binary. Producer output is the value plus exactly one
  framing LF; only that LF is removed. Environment values must be UTF-8 and
  NUL-free. Do not inspect/print this record. Optional
  `secrets-export` writes a private Bash-only `SECRETS_FILE`, consumed with
  `source` inside an explicit Bash process, not Kash; remove it when finished.
- OpenCode prep checks `OPENCODE_BIN` but does not install it automatically.
  Run `opencode-install` explicitly, or set typed `OPENCODE_REQUIRE_CLI=:false`
  for assets-only setup. Dependency `docs/skills/*/SKILL.md` skills are selected
  by default; duplicate skill names fail. Existing unmanaged content is preserved.
  `OPENCODE_LINKS_FILE` records only links created by prep in this project.
  Deselection removes an owned link only if its exact target is unchanged;
  pre-existing or user-replaced paths are not adopted or deleted. Source relocation
  conflicts still require manual review. The SDK's default config already includes
  `.opencode/rules/*` as instructions. A consumer-owned config must opt in itself,
  e.g. `"instructions": [".opencode/rules/YOUR_RULE.md"]`; prep never rewrites it.
- Config links to the same source are reused and automatically expose updated
  source contents. Regular user files are preserved; a conflicting link fails.
  Moving a managed source requires reviewing/removing its old link explicitly,
  not silently adopting a different destination or deleting user content.
- AWS static shells use the vendor credential/profile chain, including inherited
  session tokens. SSO shells clear static credentials. `AWS_ENV` and `TF_ENV`
  accept explicit environment records; never pass credentials as command flags.
  Supply `AWS_CLI` on non-Linux hosts. `AWS_SHELL` is a typed argv override.
- Terraform selects the actual workspace, not only a directory. `TF_FLAGS` follow
  the subcommand; `TF_GLOBAL_FLAGS` precede it. `TF_VAR_FILES` are tracked paths;
  `TF_BACKEND_CONFIG` contains `init` arguments such as `bucket=...`. `tf-clean`
  removes only manifest-owned copied sources, preserving state and providers.
- `CLOUDFLARE_WRANGLER` accepts an executable or argv list. Pages deployment
  builds `dist`, then refuses empty, symlinked or undeclared directory members.
  Login is explicit. The old `cloudflare-start-wrangler` command is now
  `cloudflare-dev`; starting a web service remains a separate operation.

The optional environment file has an actual Bash consumer and explicit lifetime
(adapt the path when overriding `SECRETS_FILE`):

```bash
kame secrets-export
bash -c 'set +x; trap "rm -f -- ./run/secrets.env" EXIT; source ./run/secrets.env; your-command'
```

## Release and archives

`VERSION` is the version source. Set `PROJECT_VERSION` for `kame update-version`,
which synchronizes `VERSION`, `package.json`, then typed `RELEASE_VERSION_TASKS`.
Those project tasks replace `RELEASE_VERSION_EXTRA` shell text and may depend on
their own version files. Review and commit release changes yourself: automatic
commits and `RELEASE_COMMIT_FILES` are intentionally replaced by a no-commit policy.
`VERSION` and `package.json` must not be symlinks; both destinations are checked
before synchronization so a shared external file cannot be overwritten accidentally.

Run `release` with a full `RELEASE_REVISION` matching a clean `HEAD`, configured
`RELEASE_REMOTE`, and `RELEASE_DEPLOY_URI`. Preflight, `check`, `test`, and `dist`
run in order; a final validation precedes tag/push/deploy. `RELEASE_DEPLOY_FILES`
defaults to `DIST_ALL`, not a recursive directory. Direct `release-deploy` uses
the same gates without tagging. Existing tags fail; bump/review the version manually.

Never track `.kame/`. This repository historically tracked `.kame/outputs/lock`;
untrack that generated entry before releasing, otherwise preflight can observe
a dirty tree while Kame holds the lock. Ignoring it does not untrack it. No
release command exempts user changes from validation.

`DIST_FORMATS` selects `gz`, `bz2`, and/or `xz`; `COMPRESS_*_LEVEL` selects each
compression level. Archives sort explicit members, normalize timestamp/ownership,
preserve file modes, and disable variable gzip headers. Publication is atomic;
empty distributions fail. Names default to `DIST_NAME=PROJECT`, with an optional
pure `REVISION` suffix. Stale unlisted files are excluded, not automatically deleted;
use ownership-aware `kame do clean` before assembling a completely fresh tree.

See [consumer examples](examples/README.md), [validation and remaining gaps](VALIDATION.md),
and [standalone helper dispositions](HELPERS.md). Unchecked backlog items are not
claims of restored parity.

## License

[LICENSE.md](LICENSE.md)
