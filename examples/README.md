# Consumers

Run from the example directory, with the tool requirements below already
available. These source-relative includes use this checkout; in a separate
project, clone the SDK into `deps/sdk`, set `SDK_PATH = ./deps/sdk`, and include
`./deps/sdk/src/km/sdk.kmk` instead.
The examples set `SDK_CONFIGS = []` to skip linking the SDK's default editor and
tool configuration into the example directories; remove that override to use those links.

| Example | Commands | Tools / effects |
| --- | --- | --- |
| `hello-python` | `kame hello`, `kame dist` | uv and Python 3.14; uv may prepare/download its interpreter. `dist` copies the package without running it. |
| `web` | `kame build dist`, `kame run` | Bun, Tidy. Produces a module-based site; `run` prepares files and does not start a server. |
| `terraform` | `kame tf-init workspace=demo`, `kame tf-plan workspace=demo` | Terraform supporting `workspace select -or-create`; explicit vendor operations. Acceptance substitutes a fake Terraform CLI. No resources/providers are declared. |

Do not start a web service as an automated example check. Start it yourself if
needed and provide its URL for live inspection. Real infrastructure operations,
authentication, deployment and package installation require deliberate execution.

For harmless scripted coverage, run `bash automation/acceptance.sh` from the SDK
root: it uses fake vendor tools and disposable consumers, including nondefault roots.
