# Integrations

Integration modules provide explicit command boundaries for external tools and
services. Configure account identity and credentials in the project or the
vendor's normal environment; the SDK does not ship credentials.

## AWS

`AWS_AUTH_MODE` selects `sso` (default) or `static`. Static `aws-shell` uses
the vendor credential/profile chain, including inherited session tokens. In SSO
mode, `aws-shell` and `aws-sso-auth` apply `AWS_ENV` through the same wrapper,
so profile discovery, login and configuration use the shell’s config paths.
`AWS_PROFILE` (default `role-account`) takes precedence over environment profile
overrides, and the wrapper clears inherited or `AWS_ENV` access keys and session
tokens before execution. `aws-sso-auth` skips SSO in static mode. Never pass
credentials as command flags. Supply `AWS_BIN` on non-Linux hosts. `AWS_SHELL`
is a typed argv override. Authentication bypasses `CMD`; the CLI owns SSO
configuration.

`aws-install` prepares the configured CLI path. The default managed path is
`PATH_RUN/bin/aws`, with the vendor tree in `PATH_RUN/share/aws-cli`. Managed
installation supports Linux `x86_64` and `aarch64`, requires `curl`/`unzip` and
the vendor's Linux runtime dependencies, and never uses `sudo`. Unsupported
hosts/architectures fail before downloading. Installation paths must not contain
whitespace (a vendor installer restriction); otherwise supply an installed
`AWS_BIN` path. macOS managed installation remains deferred; an external CLI is
supported without downloading a Linux package.

The archive is cached under `PATH_RUN/tmp/awscliv2.zip`; repeated `aws-install`
does not check for upstream releases. Use `kame aws-update` to explicitly fetch
the latest unpinned archive and invoke the vendor installer with `--update`.
External `AWS_BIN` overrides remain user-managed, so `aws-update` refuses them.
Fresh downloads are staged and ZIP-tested before replacing the cached archive.
Extraction uses a disposable directory cleaned on success/failure. Existing
managed executable links can be updated; conflicting unmanaged CLI/completer
paths are preserved. The resulting vendor links and `aws --version` are checked.

Download/archive/extraction failures do not invoke the vendor installer. Once
invoked, the vendor installer mutates its own tree: there is no transactional
rollback or concurrent-update guarantee. ZIP validation is not signature
verification, and releases are not pinned. Real vendor installation, runtime
compatibility and archive authenticity remain unverified. No installation
operation logs in or reads credentials.

## Terraform

Terraform selects the actual workspace, not only a directory. Workspace commands
accept `workspace=staging`; names must be simple names, not paths. Operations
synchronize regular files from `TF_SOURCE_PATH` into `TF_RUN_PATH/<workspace>`.
Use separate, non-overlapping source and workspace directories. The source
root must not be a symlink. `tf/lib.km` validates workspace names and builds
arguments. `tf/lib.kash` manages local copies, selects the workspace and runs Terraform.

`tf-clean` needs neither the source tree nor Terraform. It removes only
manifest-owned copied sources, preserving state, providers and unrelated files.
Both cleanup and synchronization validate the entire `.sdk-sources.json`
inventory before modifying files. A symlink, hard-linked file or nonregular
file at a recorded destination stops the operation. Missing copies are safe.
Ownership is by path, not content: edit the source tree, not the copies.
Existing source destinations must already be listed in the workspace's source
manifest; unowned conflicts, links and nonregular destinations are refused.
Copies are staged before publication. The manifest records pending ownership
before replacements so interrupted publication can be retried; this is not a
transactional workspace snapshot or protection against concurrent workspace edits.

`TF_FLAGS` follow the subcommand; `TF_GLOBAL_FLAGS` precede it. `TF_VAR_FILES`
are tracked project-relative paths passed as absolute paths in declared order.
Source `.auto.tfvars` files are copied normally. `TF_BACKEND_FILES` are tracked
project-relative files passed to `init` as absolute `-backend-config` paths, in
order, followed by raw `TF_BACKEND_CONFIG` entries such as `bucket=...`. Later
entries override earlier ones. Declare the backend in source configuration; the
SDK does not generate it or provision a bucket/lock table.

`TF_ENV` supplies explicit provider/profile/region/endpoint and `TF_VAR_*`
environment values. There is no automatic AWS tenancy mapping or login. The SDK
clears `TF_WORKSPACE` after command wrappers so inherited or mise-provided values
cannot override `workspace=`.

| Command | Behavior |
| --- | --- |
| `tf-init` | Initialize, then select/create the workspace. |
| `tf-reinit` | Initialize with `-reconfigure`, without migrating state. |
| `tf-plan`, `tf-destroy-plan` | Plan normally or with `-destroy`. |
| `tf-apply`, `tf-destroy` | Apply or destroy; no implicit approval. |
| `tf-refresh` | Refresh state with `apply -refresh-only`. |
| `tf-import` | Import explicit `address=` and `id=` operands. |
| `tf-unlock` | Unlock `lock=`; `force=yes` is required under `NO_INTERACTIVE=1`. |
| `tf-list`, `tf-output` | List state or print outputs; output accepts `format=json`. |
| `tf-schema`, `tf-info` | Print provider schema JSON or CLI version; info needs no workspace/source. |
| `tf-export` | Write private `outputs.json`/`outputs.sh`; `kind=schema` writes `providers.json`. |
| `tf-fmt`, `tf-fmt-check` | Format/check sources without selecting a workspace. |
| `tf-shell` | Select the workspace, then start typed `TF_SHELL` argv there (default `["bash", "--noprofile"]`). |
| `tf-clean` | Remove only manifest-owned source copies, preserving state and providers. |

For import values containing spaces or rich quoting, use a typed record rather
than named target arguments:

```bash
kame --set 'TF_IMPORT={address: "example_object.item[\"key\"]", id: "id with spaces"}' tf-import workspace=staging
```

The shell receives the selected `TF_WORKSPACE` and project environment. Normal
operations never retry initialization or login. Selection failures preserve the
CLI status and suggest explicit initialization. `NO_INTERACTIVE=1` adds
`-input=false` where supported, not `-auto-approve`. Deliberate state migration
can be requested through `tf-init` flags; it is never automatic.

Schema/JSON display tasks use normal task output, not a clean JSON-file API. Use
explicit live-state exports for files (requires Python 3.10+):

```bash
kame tf-export workspace=staging
kame tf-export workspace=staging kind=schema
```

Files live in `TF_RUN_PATH/<workspace>` and have mode `0600`. **`outputs.json`
contains sensitive values in plaintext**, as Terraform's JSON command does; do
not commit, log or publish it. `outputs.sh` omits outputs marked sensitive and
contains quoted `export TF_OUTPUT_<name>=...` assignments. Strings are preserved;
other values use compact JSON. Non-sensitive names must be ASCII shell identifiers
and strings must be NUL-free; JSON numbers that cannot round-trip through Python's
numeric representation are rejected rather than silently rounded. Invalid values
fail the whole export. Values are
never evaluated during generation. Source the file explicitly in Bash only when
needed; sourcing it does not unset exports left by an older file.

Exports select the workspace, capture only operation stdout, validate JSON, and
stage privately before replacement. Producer/selection/validation failures leave
previous files intact. Destination symlinks, hard links and nonregular files are
rejected. Publication is atomic per file, not a transactional pair or a guarantee
against concurrent edits/crashes. The explicit command replaces existing regular
export files; it is never automatically run by apply or shell startup. The three
export filenames are reserved at the copied workspace root and excluded from
source synchronization and `tf-clean`. Old source manifests owning such names
require manual review. Concurrent workspace coordination remains unimplemented.

### Optional operation logs

Logging is off by default. Set `TF_LOG_OPERATIONS=1` or typed
`--set 'TF_LOG_OPERATIONS=true'` to append workspace operations to
`TF_RUN_PATH/<workspace>/.sdk-operations.log`. This requires POSIX Python 3.10+.
The file is created/restricted to mode `0600`; symlinks, hard links and nonregular
log destinations are rejected before invoking the CLI. Source synchronization and
`tf-clean` preserve this reserved filename.

The SDK records phase/status metadata and streams combined command stdout/stderr
to the log and console, without recording argv or environment itself. **Vendor
output is not redacted and may contain secrets.** Do not commit or publish logs;
manage retention/size outside the SDK. Logging failures fail the task rather than
accepting an unlogged success, and Terraform failures retain their actual status;
there are no retries or implicit approvals.

Initialization, workspace selection, copied-workspace operations and exports
are covered.
`tf-shell` logs selection only, not commands later entered in the shell.
`tf-info`, `tf-fmt` and `tf-fmt-check` have no copied-workspace operation log.
`tf-export` logs selection and export-helper status when enabled. Terraform's JSON
stdout goes directly into the private staged export, not the operation log;
helper diagnostics and vendor stderr can still contain sensitive text.
Default-off operations preserve separate stdout/stderr; enabled operation logging
merges them. Logging has no rotation,
transactional snapshot, concurrent-writer or crash-recovery guarantee.

## Cloudflare

`CLOUDFLARE_COMMAND` is a nonempty typed argv list for the complete invocation,
including any wrapper. It defaults to `CMD` followed by `x/bun x wrangler`.
For a standalone executable use `--set 'CLOUDFLARE_COMMAND=["wrangler"]'`.
`cloudflare-preflight` runs `CLOUDFLARE_PREFLIGHT_TASKS` (empty by default)
and checks the configured command's version before development, login or
deployment. Pages deployment builds
`dist`, then refuses empty, symlinked or undeclared directory members. Login is
explicit. `cloudflare-dev` starts development; starting a web service remains a
separate operation.

`CLOUDFLARE_PAGES_PATH` defaults to `WWW_DIST_PATH` when `www` is selected, so a
custom web distribution root needs no second override. Without `www`, it defaults
to `PATH_DIST/www` for a project-provided distribution. An explicit Pages path
always wins and still undergoes the same declared-membership and bundle/style
root validation. Bundle/style containment applies only to generated index pages
that are members of the selected Pages distribution.

## Secrets

`SECRETS_EXPORTS` must be a typed record mapping environment names to key paths.
`SECRETS_ENV` is a lazy typed record.
Use application-specific names. Both consumers reject shell-sensitive names
before retrieval, including `PATH`, `IFS`, `ENV`, `SHELLOPTS`, `PS4` and names
starting with `BASH`, `LD_`, `DYLD_` or `LC_` (see `secrets-reserved?`).
A consumer uses `env: $SECRETS_ENV` after
depending on `secrets-setup`. Set an executable-path `SECRETS_BIN`, or select
`tools` for the managed binary. Producer output is the value plus exactly one
framing LF; only that LF is removed. Environment values must be UTF-8 and
NUL-free. Do not inspect or print this record.
Retrieval invokes `SECRETS_BIN` directly, not through `CMD`; it is an SDK-owned
credential boundary rather than a project tool command.

Optional `secrets-export` pipes NUL-framed values to its writer on stdin,
keeping them out of the writer's argv and startup environment. It writes a
private Bash-only `SECRETS_FILE`, consumed
with `source` inside an explicit Bash process, not Kash. Remove it when finished.
For the default path:

```bash
kame secrets-export
bash -c 'set +x; trap "rm -f -- ./run/secrets.env" EXIT; source ./run/secrets.env; your-command'
```

Adapt the cleanup path if `SECRETS_FILE` is overridden.

## OpenCode

With `opencode` selected, `setup` runs `opencode-setup`. This checks
`x/opencode` but does not install it automatically. Run
`opencode-install` explicitly, or set typed `OPENCODE_REQUIRE_CLI=false` for
assets-only setup. Use `--tool opencode=PATH` to select a CLI. The explicit
installer runs only when the selected tool is unavailable. It stages the
bootstrap script at `OPENCODE_INSTALLER_COMMIT` and checks its contents against
`OPENCODE_INSTALLER_SHA256` before running Bash. These pins cover the script,
not the CLI release it retrieves. The installer does not modify the override
path. Reconciliation uses the current dependency
tree; run `kame deps` first if you use dependency skills. Missing checkouts
can otherwise cause formerly selected managed links to be removed.
Dependency `docs/skills/*/SKILL.md` skills are selected by
default; duplicate or ambiguous skill names fail. Existing unmanaged content is preserved.
`OPENCODE_LINKS_FILE` records only links created by `opencode-setup` in this project.
Deselection removes an owned link only if its exact target is unchanged;
pre-existing or user-replaced paths are not adopted or deleted. Source relocation
conflicts need manual review.

The optional `opencode` link in `SDK_CONFIGS` provides a template that already
includes `.opencode/rules/*` as instructions.
A consumer-owned config must opt in itself, for example:

```json
{"instructions": [".opencode/rules/YOUR_RULE.md"]}
```

Setup never rewrites consumer configuration.

## Managed config links

Config links to the same source are reused and automatically expose updated
source contents. Regular user files are preserved; a conflicting link fails.
Moving a managed source requires reviewing/removing its old link explicitly, not
silently adopting a different destination or deleting user content.
