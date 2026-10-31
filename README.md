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

Features include optional modules for Python, JavaScript/TypeScript, shell,
Terraform and web assets; tool provisioning through `mise`; and integrations for
GitHub, AWS, Cloudflare, OpenCode and secrets management with
[littlesecrets](https://github.com/littletoolkit/littlesecrets).

## Quick start

Use a Unix-like environment with Bash, Git, and GNU core utilities. Install
`kame` using its [upstream installation instructions](https://github.com/sebastien/kame/blob/master/docs/ref-installation.md),
then check `kame --version`. The full acceptance suite is recorded passing on
native C 0.3.4 (`a86ae89fa6ed`), 0.3.3 (`96c318a358ad`) and 0.3.2
(`8b2c2fba4410`); installation reproducibility and other build targets remain
unverified. See
[VALIDATION.md](VALIDATION.md) for toolchain coverage. The SDK does not ship a
Make bootstrap or install Kame for you.

From your project directory, clone the SDK:

```sh
mkdir -p deps
git clone git@github.com:sebastien/sdk.km.git deps/sdk
```

Create `Makefile.kmk` and select the modules the project needs:

```kame
SDK_PATH = ./deps/sdk
SDK_MODULES = []

(include ./deps/sdk/src/km/sdk.kmk)

PREP_ALL += ["project-prep"]

project-prep :
	echo "Prepare project-specific tools here"
```

Then run `kame help` and `kame project-prep`. The empty module list selects only
the always-loaded core; use `["py" "js" "sh"]`, for example, to enable language
modules. Their tools and effects are described in the references below. The SDK
include does not clone dependencies or install tools; preparation is explicit
(`kame prep`).

## Goals and design

- **Compose, don't prescribe.** `std` is always loaded; other modules are
  selected through `SDK_MODULES`. The compatibility default still loads all
  modules.
- **Share a lifecycle.** Modules contribute to `prep`, `build`, `check`, `fmt`,
  `audit`, `test`, `run`, `dist` and `release` through typed phase lists.
- **Keep project choices explicit.** Configuration uses Kame values, output roots
  are configurable, and modules do not silently run vendor operations during
  inclusion.
- **Prefer safe publication.** Distribution membership is declared, while cleanup
  avoids deleting arbitrary project files. See the references for ownership and
  cleanup limits.

## Example workflow

```sh
kame prep       # prepare selected tools and project inputs
kame check      # run contributed checks
kame test       # run contributed tests
kame dist       # prepare declared distribution files
```

`run` prepares runtime files; it does not start a server. Start service targets
explicitly when needed.

## References

- [SDK interface](docs/ref-sdk-interface.md): modules, commands, arguments,
  paths and phase lists.
- [Conventions](docs/ref-conventions.md): file layout and symbol names.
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
- [Consumer examples](examples/README.md), [validation and remaining gaps](VALIDATION.md),
  [porting backlog](PORTING_TODO.md), and [standalone helper dispositions](HELPERS.md).

Unchecked backlog items are not claims of restored parity.

## License

[LICENSE.md](LICENSE.md)
