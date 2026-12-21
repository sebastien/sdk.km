# Consumers

Run from the example directory, with the tool requirements below already
available. These source-relative includes use this checkout; in a separate
project, clone the SDK into `deps/sdk`, set `SDK_PATH = "./deps/sdk"`, and include
`./deps/sdk/src/km/sdk.km` instead. For these examples, grant Kame read access to
both the example and the SDK (`--allow-read=. --allow-read=../../src/km`, or
`--allow-read`); supplying only an SDK read root replaces the default project
grant. See the [SDK interface](../docs/ref-sdk-interface.md#include-and-module-selection).
Each example opts into just the modules it uses. No configuration links,
tool installations or checkouts are selected by default.

| Example | Commands | Tools / effects |
| --- | --- | --- |
| `hello-python` | `kame hello`, `kame dist` | `uv` may download Python 3.14 for `hello`. `dist` uses system Python 3.11+ to copy the package without running it. |
| `web` | `kame build dist`, `kame run` | Tidy for the default page; Bun only when enabling a JS bundle. Produces a module-based site; `run` prepares files and does not start a server. |
| `terraform` | `kame tf-init workspace=demo`, `kame tf-plan workspace=demo` | Terraform supporting `workspace select -or-create`; explicit vendor operations. No resources/providers are declared. |

Do not start a web service as an automated example check. Start it yourself if
needed and provide its URL for live inspection. Real infrastructure operations,
authentication, deployment and package installation require deliberate execution.

The web page's relative script URL targets the `dist/www` layout, not the
raw `run/www` source tree. To replace the marked development script with
a browser bundle, set `JS_BUNDLE_ENTRY` to `["./src/js/hello.js"]` and
`WWW_BUNDLE` to `true` before the include, then run `kame dist` (requires Bun).
