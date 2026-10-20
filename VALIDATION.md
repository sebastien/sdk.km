# Port validation

## Reproduce

```sh
kame --version
bash automation/acceptance.sh
```

Passed with **0.3.1 (`e947f018b8a5`; development; release; C)** on Linux.
The pure supported-module catalogue is restored, and the complete suite now
passes directly from this checkout. Filesystem discovery must not select modules
inside include conditions; see `KAME_SURPRISES.md` for the earlier failed approach.
The script creates disposable consumers beneath `/tmp/opencode`, keeps failing
fixtures for diagnosis, and removes successful fixtures. It does not install
packages, fetch secrets, authenticate, start a server, commit, or deploy.
Language/cloud/provisioning CLIs are fake; Bash, file/archive utilities and the
Python example execute normally. A local Git clone reuses an existing commit;
only a lightweight tag is real, inside that clone. Push and rsync are intercepted.
The historical tracked Kame lock is marked skip-worktree **only in the fixture**.

## Verified behavior

- Parallel clean build/dist/runtime/test with nondefault roots and a dependency
  Python package; shell tests import both project and dependency packages.
- Individual JS/TS distributions without bundle entries; concrete nested Squint
  outputs; HTML/XML, authored/compiled CSS, JSON, data and static distribution.
  Runtime files include compiled TS and XSLT; unselected runtime paths fail.
- Fake bundle/server builds use the declared distribution outputs, prefer TS
  when both entries exist, support scalar entry/output/path overrides, and produce
  matching bundle-page URLs without competing HTML ownership.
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
- Shell source-only, tests-only, explicit audit-source and empty selections honor
  command/option overrides. Direct audit/format tasks wait for project prep;
  formatter/auditor failures propagate. These tool invocations are fake.
- Managed mise command overrides are used for both install and actual execution.
- SDK/dependency skills, agents and rules link into selected destinations, with
  missing/colliding selections rejected and assets-only CLI policy validated.
  Ownership records permit deselection cleanup of SDK-created links; pre-existing
  matching links and user replacements remain untouched. Listing includes the
  configured source roots and available assets.
- Fake AWS verifies static session/profile/endpoint context, SSO clearing of
  inherited static credentials, and profile-based login selection.
- Terraform sees synchronized additions/removals and actual workspace selection;
  source cleanup preserves state, provider directories and unrelated files.
- Fake Wrangler receives the configured Pages path; undeclared stale members
  prevent deployment. Generated bundle indexes deploy with their bundle inside
  the Pages root; an outside-root bundle fails before deployment.
  One-, three- and default-length command prefixes work.
  Empty Python/module sets do not invoke unrelated tools; unknown modules fail;
  per-rule environment metadata executes with the documented placement.
- Config addition/content edits and unchanged-byte touches affect Squint reuse
  correctly; configured extensions and separate source/build roots work.
  Invocation explicitly selects package `squint-cljs` and binary `squint` through
  Bun's `--package` flag; this is fake-CLI validation backed by upstream docs,
  not a real package installation or compiler run.
  Std-only shell tests propagate failure. Graph inspection and dry-run never
  retrieve secrets, run installers, or publish.
- Appdeploy selection additions/removals, skipped missing scripts, unselected
  scripts, nondefault roots and executable/nonexecutable permissions are checked.
- Shipped example sources execute against disposable roots: Python distribution
  runs outside its source tree, web build/dist/run produces referenced assets,
  and the infrastructure example invokes only fake Terraform.

## Remaining gaps (not retired)

| Backlog | Remaining work / limitation |
| --- | --- |
| PT-01 | Broader package metadata drift, artifact mutation and cancellation fixtures. Real publication is intentionally not exercised. Untrack the historical `.kame/outputs/lock` before releasing this repository. |
| PT-02 | Broader protected-path and concurrent-edit fixtures. Source relocation conflicts deliberately require manual review rather than adoption. |
| PT-03 | Default managed binary preparation and broader producer/transport edge cases. Real secret retrieval is intentionally untested. |
| PT-04 | Released APE/npm/WASM toolchains are not validated by the native C result; validate the selected upstream install independently. |
| PT-05/06 | Finish every public-symbol and module-specific path audit; literal artifact entry points need direct tool prerequisites. Child identity is explicit, not an automatic Make export emulation. |
| PT-07 | Manifest-driven checkout cases, installer/platform failures, pin integrity and mise trust/config filename matrix. Pins identify revisions, not verified downloads. No network provisioning is exercised. |
| PT-08 | Owned stale dependency-file reconciliation, source symlink cases and real uv/pytest/package-install interoperability. Bytecode caches are excluded; package data is inventoried. |
| PT-09 | Bundle/server sidecars and vendor-emitted asset closure; real Bun/npm/package preparation interoperability. Bun is the only supported compiler/runtime contract. |
| PT-10 | Arbitrary Squint configuration-file selection (upstream CLI reads `squint.edn`), real compiler/config interoperability, raw JSX and downstream web integration. Extension and source/build roots are configurable. |
| PT-11 | Core selection/options/prep/failure matrix is covered with fake tools; real formatter/auditor integration remains unverified. Shell tests are std-only capable and fail fast. |
| PT-12 | Project styles/debug page modes, complete emitted bundle closure and broader failed-transform cleanup. No real service/readiness/cancellation check was authorized or run. |
| PT-13 | Additional operational targets, generated output files, backend/authentication layering, bounded recovery/logging and cross-operation concurrency. `TF_ENV`, backend args and var files are explicit boundaries, not automatic tenancy mappings. |
| PT-14 | Linux installation/update failures, supported macOS installer, inherited identity matrix and live authentication. Non-Linux hosts must supply `AWS_CLI`. |
| PT-15 | Tool-preparation failure and service lifecycle/port fixtures; no real login or deployment was attempted. |
| PT-16 | Broader permission/concurrent-edit and live application-loading cases remain unverified. Legacy links without this SDK's ownership record are intentionally unmanaged, not adopted for cleanup. CLI installation is explicit. |
| PT-18 | Broader permission/symlink cases, platform portability and interactive shell checks. Physical stale files remain until explicit ownership-aware cleanup. |
| PT-19 | Public helpers/libraries remain individually deferred; see [HELPERS.md](HELPERS.md). No helper is retired by absence from the graph. |
| PT-20 | Examples and this evidence are available, but the complete migration matrix remains open until the rows above are validated. |

Language findings are in [KAME_SURPRISES.md](KAME_SURPRISES.md). The older
improvement documents are absent from this working tree; their removal is not
evidence that the associated SDK behavior has been restored or retired.
