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

# sdk.km

`sdk.km` is a modular SDK for [`kame`](https://github.com/sebastien/kame), a
make-like build system and automation engine. It gives projects a shared set of
build phases and integrations without imposing a fixed language or toolchain.

Features include optional modules for Python, ClojureScript, JavaScript/TypeScript,
shell, scripts, Terraform, web assets, releases and archives; tool provisioning
through `mise`; and integrations for GitHub, AWS, Cloudflare, OpenCode and
secrets management with
[littlesecrets](https://github.com/littletoolkit/littlesecrets).

## Quick start

Use a Unix-like environment with Bash, Git, GNU core utilities, and Kame 0.7
with the unified Kame/Kash syntax. Follow the
[upstream installation instructions](https://github.com/sebastien/kame/blob/master/docs/ref-installation.md)
and check `kame --version`. The SDK does not install Kame for you.

From your project directory, clone the SDK:

```sh
mkdir -p deps
git clone git@github.com:sebastien/sdk.km.git deps/sdk
```

Create `Kamefile` and select the modules the project needs:

```kame
SDK_PATH = "./deps/sdk"
SDK_MODULES = ["sh"]

include ./deps/sdk/src/km/sdk.km

SETUP_TASKS += ["project-setup"]

task project-setup
	echo "Prepare project-specific tools here"
```

Run `kame help` to see the core and shell commands. `kame setup` runs the
project task above. `kame check` checks selected shell files without running
setup. Omit `SDK_MODULES` for just the core.

## Goals and design

- **Compose, don't prescribe.** Only `std` and `dist` load by default. Select modules
  through `SDK_MODULES`, config links through `SDK_CONFIGS` and tools through
  `USE_TOOLS`. All three lists default to empty.
- **Share a lifecycle.** Modules contribute to `deps`, `setup`, `build`,
  `check`, `fmt`, `audit`, `test`, `run` and `dist` through typed phase lists.
- **Keep project choices explicit.** Configuration uses Kame values, output roots
  are configurable, and modules do not silently run vendor operations during
  inclusion.
- **Prefer safe publication.** Distribution membership is declared, while cleanup
  avoids deleting arbitrary project files. See the references for ownership and
  cleanup limits.

## Example workflow

```sh
kame deps       # provision configured repository checkouts, if any
kame setup      # install selected tools and configure the project
kame check      # run contributed checks
kame test       # run contributed tests
kame dist       # prepare declared distribution files
```

Run these as separate commands so discovery sees newly installed files.
Build and verification do not invoke SDK setup, but third-party tools can
still resolve packages. `run` prepares runtime files without starting a server.

## References

- [SDK interface](docs/ref-sdk-interface.md): modules, commands, arguments,
  paths and phase lists.
- [Conventions](docs/ref-conventions.md): file layout, symbol names and the
  project-wide documentation standard.
- [Execution and toolchain](docs/ref-runtime.md): command environment, mise,
  package preparation and dependency provisioning.
- [Build artifacts](docs/ref-artifacts.md): language outputs, bundles and web
  assets.
- [Distribution](docs/ref-distribution.md): publication manifest, Python copy
  ownership and pruning.
- [Integrations](docs/ref-integrations.md): AWS, Terraform, Cloudflare, secrets
  and OpenCode.
- [Release and archives](docs/ref-release.md): release gates, version updates and
  archive behavior.
- [Standalone CLI tools](docs/ref-cli.md): maintainer and project utilities in
  `bin/`.
- [Consumer examples](examples/README.md): Python, web and Terraform projects.

## License

[BSD-3](LICENSE.md)
