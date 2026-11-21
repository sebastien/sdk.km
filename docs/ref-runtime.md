# Execution and toolchain

SDK commands use typed configuration to prepare tools and run project commands.
The include itself does not install tools or perform dependency checkouts.

## Command environment

Command flags are typed lists, not shell text. The default `CMD` is a typed argv
prefix using the authored `std/env.sh` boundary. Child processes inherit caller
environment variables and gain project/dependency executable, Python and Node
import paths. Override the command with `--set 'CMD=["env"]'`; an override also
replaces the default environment wrapper. No environment-read grants are needed.

Ordinary executable references use Kame's `x/` namespace. Override one with,
for example, `kame --tool bun=/path/to/bun js-info`. Resolution uses Kame's
startup `PATH`, not paths added later by `CMD` or mise; make the executable
available there or pass `--tool`. SDK-managed executable artifacts retain their
explicit path settings so preparation can install them first.

With `mise` selected and a detected config, commands run through `MISE_BIN x --`;
prep installs configured tools. `MISE_BIN` is an executable path. Review config
and run `kame mise-trust` explicitly when appropriate. The SDK does not call
`trust` during prep; mise prompting or implicit trust depends on mise version and
inherited security settings, so this is not an SDK-enforced trust policy.

`shell` additionally exports `PROJECT`, `COMPONENT`, `TENANCY`, `ENVIRONMENT`,
`DEPLOYMENT` and `SDK_PATH`. Ordinary commands inherit caller identity unless
supplied explicitly. The shell uses `CMD`, including selected mise wrapping;
overriding `CMD` also replaces its default project/dependency path setup. Shell
startup does not run prep or install tools: prepare any managed wrapper first.

`PROJECT_SHELL` is typed command argv, distinct from Kame's recipe-interpreter
`SHELL`. Its default invokes an authored Python terminal boundary which starts
`bash --noprofile`, explicitly attaches `/dev/tty`, transfers the foreground
process group, and restores it on normal exit. This requires POSIX Python 3.10+
and a controlling terminal; without one, it fails instead of silently returning
success from an inputless Bash. Bash retains its normal interactive `.bashrc`
behavior. For scripted/nonterminal commands, override it explicitly, for example
`--set 'PROJECT_SHELL=["bash", "./inspect-environment.sh"]'`. Arguments remain
literal data. Broader cancellation, suspended-job and terminal-recovery behavior
is not established by the normal startup/exit check.

`NO_COLOR=1` and `NO_INTERACTIVE=1` are SDK configuration;
use `KAME_NO_COLOR=1` and `KAME_NO_INTERACTIVE=1` for environment configuration.
Noninteractive policy currently covers Terraform input and missing AWS SSO
profile setup, not every vendor installer.

## Toolchain preparation

`USE_PYTHON` accepts requirement strings such as `["rich==13.9.4"]`; `py-prep`
installs into the project `.venv`, never system Python. Python prep refuses a
symlinked `.venv`. `PY_VERSION` selects the interpreter requested from uv
(default `3.14`), `PY_BIN` names the interpreter inside uv's project environment,
and `x/uv` selects uv; `PY_BANDIT_OPTS` adds arguments to `py-audit`. Review an existing
environment before changing its interpreter version. `USE_BUN` accepts Bun
package specifications. JavaScript commands
support Bun only; `--tool bun=PATH` and `CMD` override invocation, not compiler/runtime
semantics. `js/bun.km` owns compiler preparation and is loaded with the core,
including when `js` itself is disabled, so `cljs` and `www` can use it. There is no runtime
selector. The SDK does not install or pin Bun: provide it
through the startup `PATH` or `--tool bun=PATH`. Package
preparation is an intentional task on prep, not an
installation-success stamp; empty `py-prep` and `js-prep` selections do nothing.

Whitelist package preparation uses `TOOLS_MANAGER` (`auto`, `brew`, `deb` or
`rpm`). Direct `tool-install name=...` uses the same configured default when
`manager` is omitted. An explicit `manager=brew`/`deb`/`rpm` wins over that default;
explicit `manager=auto` still requests host detection. Vendored downloads do not
use a system package manager. Real package installation is an explicit host effect,
not something the fake-tool acceptance fixtures perform.

With `mise` selected, `MISE_CONFIGS` inventories project-local config inputs;
mise itself owns selection and precedence, including inherited `MISE_ENV`. The
default inventory covers root/dotfile/local/environment variants,
`mise/config*.toml`, `.mise/config*.toml`, `.config/mise*.toml`,
`.config/mise/config*.toml`, `conf.d/*.toml` in those config directories, and
`.tool-versions`. It conservatively includes inactive environment files, and
changes invalidate compiler outputs too. It does not scan parent/home configs or
traverse directory symlinks; add an explicit `MISE_CONFIGS` inventory for those
or newer vendor layouts. An empty inventory disables automatic mise wrapping and
project tool install, unless `USE_TOOLS=mise` still requests the binary.

Managed mise binary installation stages upstream installer output and preserves
a good binary on failed, empty or nonexecutable output. `MISE_VERSION` selects a
release; it does not pin or verify the installer script or guarantee integrity.
`mise-prep` is the task name.

## Dependency provisioning

With `tools` selected, prep discovers `.gitdeps`, otherwise `.jjdeps`, and runs
`git-deps checkout --missing` before phase source discovery. If both manifests
exist, `.gitdeps` wins; set `GITDEPS_FILE=./.jjdeps` or another explicit path to
choose a manifest. An empty `GITDEPS_FILE` disables automatic provisioning.
Manifest destinations are project-relative vendor inputs and are not rewritten
by `PATH_DEPS`; keep the manifest and dependency discovery root consistent.

`GITDEPS_BIN` accepts an executable path and defaults to `PATH_RUN/bin/git-deps`.
Supplied or pinned binaries must support `checkout --missing`; older binaries
fail rather than falling back to checkout. The capability probe uses `/dev/null`,
not the consumer manifest. Actual checkout receives explicit vendor file/source
environment, so inherited `GIT_DEPS_FILE` and `GIT_DEPS_SOURCE` cannot redirect
it. Existing paths follow the vendor's missing-only preservation policy;
removing a manifest entry does not delete a checkout or change source discovery.

GitHub prep clones only missing `owner/repo[@revision]` dependencies. Checkouts
live under `PATH_DEPS/owner~repo`, preserving owner identity and flat
dependency discovery. Old `PATH_DEPS/repo` checkouts are not migrated
automatically.
Managed links use `PATH_RUN/bin/owner~repo` for an executable and
`PATH_RUN/lib/py/owner~repo/repo` for a Python package; identical Python package
names can still collide when published to `DIST_ALL`.
Existing repository roots, including symlinked development checkouts, must match
the configured remote and requested commit; a mismatch fails without checkout or
fetch. Dirty files and detached HEAD are preserved. Omit the revision to leave
an existing development revision alone, or use a tag/full commit for a stable pin.

## Direct artifact requests and shell tools

Direct compiler/transform artifact requests prepare selected `tools`/`mise`
prerequisites without running unrelated `PREP_ALL` contributions. Bun artifacts
also wait for `USE_BUN` preparation when `js` is selected. Python/JS package
preparation waits for selected runtime/tool setup.

Content-producing tools are fingerprinted by their reported version text. Bun
outputs use the private `PATH_RUN/.sdk/bun-version.txt` snapshot refreshed after
selected prep with `CMD` and `x/bun --version`; HTML and XML transforms use separate Tidy
(`-version`) and `xsltproc` (`--version`) snapshots. Archives track GNU tar and the
selected compressor (gzip, bzip2 or xz). Compare-before-replace preserves each
snapshot when its reported text is unchanged, so unrelated outputs remain reusable.
The bzip2 probe captures its version text from stderr and discards its binary stdout.
Failed or empty probes preserve any prior snapshot and block consumers.
These snapshots do not fingerprint executable bytes: replacing a binary without
changing its version report is not detected. Real Bun, mise, Tidy and `xsltproc`
interoperability remains unverified.

With `js` selected, compiler artifacts share the private
`PATH_RUN/.sdk/js-config.json` file. Its producer runs selected prep first, then
records only paths/SHA-256 digests from `JS_BUILD_CONFIGS`. Compiler configuration
discovery follows this file barrier, so manifests, lockfiles and compiler configs
created, edited or removed by `bun add` are observed in the same invocation.
The default inventory also tracks project `bunfig.toml` and `.npmrc`, whose build
and package-resolution settings can change Bun output, plus root
`tsconfig*.json`/`jsconfig*.json` files so conventional inherited configs stay
fresh. Global user config is not scanned. Add non-root or nonconventional
extended-config paths to `JS_BUILD_CONFIGS` explicitly.
When `js` is selected, Squint and CSS-as-JS also cross the barrier before reading
their own configs.
An unchanged digest file permits reuse even though intentional package prep reruns;
it is not an installation-success stamp. The snapshot contains no config contents,
is not published, and can be regenerated without recompiling unchanged artifacts.
Overriding `JS_BUILD_CONFIGS` selects the tracked inventory explicitly.

Without `js`, standalone Squint and CSS-as-JS transforms still track project Bun
package/compiler settings directly; only tool installation order remains
order-only.

Every file-producing artifact was audited against that contract:

| Producer | Config and freshness inputs |
| --- | --- |
| Bun bundles, server, TS build/dist | `js-config.json` barrier, Bun version snapshot, `JS_BUILD_CONFIGS`, entries and asset inputs |
| Squint, CSS-as-JS | the same barrier with `js`; otherwise project Bun configs, the Bun version and Squint's `CLJS_CONFIG_INPUT` |
| Tidy HTML, `xsltproc` pages | per-tool version snapshots, the XSLT inventory, mise configuration |
| Archives | tar and compressor version snapshots, the declared manifest, member modes |
| Python and appdeploy copies | source path, source mode, the authored helper |
| AWS installer | the installer helpers and the cached vendor archive |
| Managed mise, downloaded tools | the module file, helper scripts and the configured pin |

Reuse keys on the invocation configuration as well as file prerequisites: a
changed CLI assignment or pin invalidates an output even when its recipe does not
read that value, and switching back rebuilds again (see `KAME_SURPRISES.md`).
Managed downloads therefore react to a new pin without an artificial pin file,
while an identical repeat still reuses the result.

Manifests, lockfiles, configuration and scripts are tracked file inputs; source
membership is recomputed from the typed inventories on every invocation, so
additions and removals need no stamp. Order-only edges only install tools before
the recipe that invokes them; prep-created configuration is observed afterwards
through file-level barriers instead of assuming the installer changed it.

No recursive tree copy or success stamp remains: copies are per-file declared
artifacts, version snapshots record probe output rather than success, and the
private `opencode-links.tsv` / `py-dist` records are bookkeeping, not artifacts.

Shell audit/format selection uses typed `SOURCES_SH` and `SH_SOURCES`
lists, with `--tool shellcheck=PATH` / `--tool shfmt=PATH` overrides and typed `*_OPTS` lists.
Direct tasks wait for `PREP_ALL`; install tools explicitly or contribute their
preparation through that list. Empty selections invoke no linter or formatter.
