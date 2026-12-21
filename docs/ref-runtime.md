# Execution and toolchain

SDK commands use typed configuration to prepare tools and run project commands.
Inclusion, verification and artifact production do not schedule SDK setup
or checkout. Run `kame deps` and `kame setup` separately as needed. These
boundaries do not suppress third-party package resolution or project tasks.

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
explicit path settings so installation can produce them.

With `mise` selected and a detected config, commands run through `MISE_BIN x --`;
`setup` installs configured tools. `MISE_BIN` is an executable path. Review config
and run `kame mise-trust` explicitly when appropriate. The SDK does not call
`trust` during setup; mise prompting or implicit trust depends on mise version and
inherited security settings, so this is not an SDK-enforced trust policy.

`shell` additionally exports `PROJECT`, `COMPONENT`, `TENANCY`, `ENVIRONMENT`,
`DEPLOYMENT` and `SDK_PATH`. Ordinary commands inherit caller identity unless
supplied explicitly. The shell uses `CMD`, including selected mise wrapping;
overriding `CMD` also replaces its default project/dependency path setup. Shell
startup does not run setup or install tools: prepare any managed wrapper first.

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

`USE_PYTHON` accepts requirement strings such as `["rich==13.9.4"]`; `py-setup`
installs into the project `.venv`, never system Python. Python setup refuses a
symlinked `.venv`. `PY_VERSION` selects the interpreter requested from uv
(default `3.14`), `PY_BIN` names the interpreter inside uv's project environment,
and `x/uv` selects uv; `PY_BANDIT_OPTS` adds arguments to `py-audit`. Review an existing
environment before changing its interpreter version. `USE_BUN` accepts Bun
package specifications. JavaScript commands
support Bun only; `--tool bun=PATH` and `CMD` override invocation, not compiler/runtime
semantics. The shared `bun/config.km` entry loads once when any of `js`, `cljs`
or `www` is enabled. Do not add `bun` to `SDK_MODULES`. There is no runtime
selector. The SDK does not install or pin Bun: provide it
through the startup `PATH` or `--tool bun=PATH`. Package
installation is explicit through `setup`, `py-setup` or `bun-setup`. To add a
single Bun package, use `kame bun-install name=PACKAGE`. Empty package
selections do nothing. When mise wraps commands, these installers wait for
`mise-setup` rather than for unrelated checkout or setup tasks.

`tools-setup` installs vendored executables before host packages. Only host
packages require `TOOLS_WHITELIST` and `TOOLS_MANAGER` (`auto`, `brew`, `deb` or
`rpm`). Direct `tools-install name=...` uses the same configured default when
`manager` is omitted. An explicit `manager=brew`/`deb`/`rpm` wins over that default;
explicit `manager=auto` still requests host detection. Vendored downloads do not
use a system package manager. Package installation can change the host system.

The default mappings select `libpq`, `postgresql-client` or `postgresql` for
`psql` on Brew, Debian or RPM systems respectively. `gmake` selects `make`
on all three, using the `make` executable on Debian and RPM. When a formula
is outside `PATH`, the SDK looks under `brew --prefix FORMULA` before
installing. It creates project-local links in `PATH_RUN/bin` for these
executables and aliases, never global links. Conflicting links or files fail
without replacement. Override `TOOLS_WHITELIST` for distribution-specific names.

Vendored `littlesecrets`, `multiplex` and `git-deps` scripts are staged and
checked with `sha256sum` before being made executable. Update the corresponding
`TOOL_*_COMMIT` and `TOOL_*_SHA256` together. A missing or mismatched digest
stops publication. Digest pins check file contents, not publisher identity;
review the expected bytes before changing a pin.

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

`mise-setup` downloads the `install.sh` release asset for `MISE_VERSION`
and checks `MISE_INSTALLER_SHA256` before starting it. Change both settings
together. Binary retrieval is delegated to that installer. Failed installation,
empty output or a nonexecutable candidate preserves the prior managed binary.

## Dependency provisioning

With `tools` selected, `deps` invokes `tools-deps` for `.gitdeps` or, as a
fallback, `.jjdeps`. This runs
`git-deps checkout --missing` (installing the managed binary if needed). If both manifests
exist, `.gitdeps` wins; set `GITDEPS_FILE=./.jjdeps` or another explicit path to
choose a manifest. An empty `GITDEPS_FILE` disables automatic provisioning.
Manifest destinations are project-relative vendor inputs and are not rewritten
by `PATH_DEPS`; keep the manifest and dependency discovery root consistent.

`GITDEPS_BIN` accepts an executable path and defaults to `PATH_RUN/bin/git-deps`.
Supplied or pinned binaries must support `checkout --missing`. The capability probe uses `/dev/null`,
not the consumer manifest. Actual checkout receives explicit vendor file/source
environment, so inherited `GIT_DEPS_FILE` and `GIT_DEPS_SOURCE` cannot redirect
it. Existing paths follow the vendor's missing-only preservation policy;
removing a manifest entry does not delete a checkout or change source discovery.

With `github` selected, `deps` runs `github-deps` for repositories in
`USE_GITHUB`. Use `github-checkout spec=owner/repo[@revision]` for one
repository. Both clone only missing repositories. Checkouts
live under `PATH_DEPS/owner~repo`, preserving owner identity and flat
dependency discovery.
Only a regular executable at `bin/repo` qualifies for a new managed link at
`PATH_RUN/bin/owner~repo`. Python links use
`PATH_RUN/lib/py/owner~repo/repo` for a Python package; identical Python package
names can still collide when published to `DIST_FILES`.
Existing repository roots, including symlinked development checkouts, must match
the configured remote and requested commit; a mismatch fails without checkout or
fetch. Dirty files and detached HEAD are preserved. Omit the revision to leave
an existing development revision alone, or use a tag/full commit for a stable pin.

## Direct artifact requests and shell tools

Direct compiler and transform requests use the installed toolchain, just like
`build` and `dist`. They do not schedule `tools-setup`, `mise-setup` or `bun-setup`.

Content-producing tools are fingerprinted by their reported version text. Bun
outputs use the private `PATH_RUN/.sdk/bun-version.txt` snapshot refreshed
with `CMD` and `x/bun --version`; HTML and XML transforms use separate Tidy
(`-version`) and `xsltproc` (`--version`) snapshots. Archives track GNU tar and the
selected compressor (gzip, bzip2 or xz). Compare-before-replace preserves each
snapshot when its reported text is unchanged, so unrelated outputs remain reusable.
The bzip2 probe captures its version text from stderr and discards its binary stdout.
Failed or empty probes preserve any prior snapshot and block consumers.
These snapshots do not fingerprint executable bytes: replacing a binary without
changing its version report is not detected.

Bun compiler artifacts share the private `PATH_RUN/.sdk/bun-config.json`
file, including standalone Squint and CSS-as-JS builds. Its producer records
only paths and SHA-256 digests from `BUN_CONFIGS`. Run package setup before
starting the build so the inventory includes newly created files. The default
inventory tracks existing root `package.json`, `bun.lock`, `bun.lockb`,
`bunfig.toml`, `.npmrc`, `mise.toml`, `.mise.toml` and
`tsconfig*.json`/`jsconfig*.json` files so package-resolution and conventional
inherited configs stay fresh. Global user config is not scanned. Add non-root
or nonconventional extended-config paths to `BUN_CONFIGS` explicitly.
The snapshot is not an installation-success stamp. It contains no config contents,
is not published, and can be regenerated without recompiling unchanged artifacts.
Overriding `BUN_CONFIGS` replaces only the project configuration inventory.
The command configuration and SDK output guard remain mandatory inputs.
Bundle and server producers track `js/lib.km` and `js/lib.kash` directly.
TypeScript module producers also track `js/lib.kash`.

Producer dependencies:

| Producer | Config and freshness inputs |
| --- | --- |
| Bun bundles, server | `bun-config.json`, Bun version snapshot, `BUN_CONFIGS`, entries and asset inputs |
| TS build/dist modules | `bun-config.json`, Bun version snapshot, `BUN_CONFIGS`, source input and `js/lib.kash` |
| Squint, CSS-as-JS | the same Bun snapshots and settings, source inputs and, for Squint, `CLJS_CONFIG_INPUT` |
| Tidy HTML build | Tidy version snapshot, HTML source, mise configuration and shared web helpers |
| `xsltproc` page build | `xsltproc` version snapshot, XSLT inventory, XML source, mise configuration and shared web helpers |
| Distributed web pages, styles, runtime and asset copies | source inputs and modes plus shared web helpers; generated pages also add their bundle and selected styles |
| Archives | tar and compressor version snapshots, declared manifest, member modes and archive helpers |
| Python and shell script copies | source path, source mode and the implementing helper |
| AWS installer | the installer helpers and the cached vendor archive |
| Managed mise, downloaded tools | the module file, helper scripts and the configured pin |

Kame reuse keys include invocation configuration as well as file prerequisites: a
changed CLI assignment or pin invalidates an output even when its recipe does not
read that value, and switching back rebuilds again. Managed downloads therefore
react to a new pin without an artificial pin file, while an identical repeat
still reuses the result.

Manifests, lockfiles, configuration and scripts are tracked file inputs; source
membership is recomputed from the typed inventories on every invocation, so
additions and removals need no stamp.

Copies are per-file declared artifacts, version snapshots record probe output
rather than success, and the private `opencode-links.tsv` / `py-dist` records
are bookkeeping, not artifacts.

Shell audit/format selection uses typed `SOURCES_SH` and `SH_SOURCES`
lists, with `--tool shellcheck=PATH` / `--tool shfmt=PATH` overrides and typed `*_OPTS` lists.
Install tools explicitly before invoking these tasks. Empty selections invoke
no linter or formatter. With `sh` selected, `sh-test` runs `TESTS_SH` through
the project environment and contributes to `test`, independently of linting.
