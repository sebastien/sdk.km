# Conventions

These conventions cover module layout, shared names and documentation. A module
groups SDK configuration and rules; optional modules are selected through
`SDK_MODULES`, which defaults to no optional modules. An internal helper
implements behavior for its owning module or the shared core.

## Module layout

Each module lives in `src/km/sdk/<module>/`. Its entry point, `config.km`,
includes the remaining files in the order below. Omit unused libraries.

| File | Responsibility |
| --- | --- |
| `config.km` | Settings, derived values, phase contributions and `HELP` |
| `lib.km` | Graph helpers: selection, validation, path mapping and argument construction |
| `lib.kash` | Process execution, filesystem changes and publication |
| `rules.km` | Tasks, services and artifact rules with short recipes |

Keep functions in libraries and declarations in rules. Group related rules
within `rules.km`; `www` groups page, asset and runtime producers this way.
Inclusion must not run commands or mutate files. Declare helper files as
inputs when their implementation affects an artifact.

`std` and `dist` are built in. The loader includes `bun/config.km` once for
`js`, `cljs` or `www`; `bun` is not independently selectable. The shared
`sdk/download.kash` library has no settings or rules of its own.

Process boundaries live beside the module that owns them
(`src/km/sdk/<module>/`), named by role without repeating the module
(`install.sh`, `shell.py`, `env.sh`). Published templates live in `etc/` and
mirror the files a consumer project receives (`.editorconfig`, `biome.jsonc`,
`.opencode/`). Modules deploy them; they are not module-private assets.
Keep orchestration in Kash recipes and reusable process
bodies in imported `.kash` libraries. Do not embed those bodies as `(kash TEXT)`
wrappers. Standalone `.kash` entry points need an external caller, not merely a
reusable implementation. Bash
or Python boundaries remain for inherited environment without an env grant,
Bash export quoting, terminal handoff, and vendor installer protocols. Stderr routing and typed capture do not require Bash.

## Names and organization

| Kind | Shape | Example |
| --- | --- | --- |
| Overridable setting | `UPPER_SNAKE`, assigned with `?=` | `PY_VERSION ?= "3.14"` |
| Derived value | `UPPER_SNAKE`, assigned with `=` | `JS_BUNDLE_FILES` |
| Project root | `PATH_<ROLE>` | `PATH_SRC`, `PATH_DIST` |
| Module root | `<MODULE>_<ROLE>_PATH` | `WWW_DIST_PATH`, `TF_SOURCE_PATH` |
| Inventory | `SOURCES_<LANG>`, `TESTS_<LANG>` | `SOURCES_PY` |
| Executable | Kame tool namespace | `x/terraform`, `x/shfmt` |
| Complete command argv | `<MODULE>_COMMAND` | `CLOUDFLARE_COMMAND` |
| Function | `<module>-<verb>` | `py-dist-source` |
| Predicate | trailing `?` | `sdk-module?` |
| Effect | trailing `!` for process execution or mutation | `std-prepare-output!` |
| Task | `<module>-<verb>`, or a bare phase | `tf-plan`, `setup` |
| Service | `service <module>-<verb>` | `www-serve` |
| Help | `HELP += [{name: "...", kind: "task", summary: "..."}]` | `kind` is `task`, `service` or native `command` |

Group settings, derived inventories, phase/help registrations, functions, task
rules and artifact rules in that order where practical. Small modules need no
empty sections. Document consumer `?=` settings and list supported public tasks
in `HELP`; prerequisite-only orchestration tasks are internal, not aliases.
Resolve ordinary executables with `x/NAME` and override them with
`--tool NAME=PATH`. SDK-managed executable artifacts retain explicit paths so
their installation can be scheduled before execution.
Do not keep a second name for the same setting or task. Only `std` and `dist`
always load. Use `*_TASKS` for actions, `*_OUTPUTS` for build and runtime
targets, and `*_DIST_FILES` for contributions to the `DIST_FILES` manifest.

Name a module's environment contribution `<module>-setup` and its checkout
contribution `<module>-deps`. Use `<module>-preflight` for checks before an
operation, not installation. Register public tasks and services in `HELP`;
leave internal version probes and ordered implementation steps out.

Keep source and test inventories with their owner. Shared JS/web inputs live
in `std`. Register checkout work in `DEPS_TASKS` and explicit environment
changes in `SETUP_TASKS`; don't make either list a blanket prerequisite of
checks, tests or artifact producers.

Declare each producer's actual helper dependencies, including helpers invoked by
other helpers. Do not use a repository-wide script inventory to invalidate
unrelated outputs. Kame owns precedence and ambiguity between rules; source
inventory checks remain appropriate when multiple inputs map through one rule.

## Text composition

In `.kash` files, compose strings with double-quoted `${EXPR}` interpolation
rather than `(str ...)` chains: write `"${root}/${name}"`, not
`(str root "/" name)`.
Keep literals and values in one string so paths, flags and messages stay
readable and follow the Kame string contract. `str` remains available for
scalar conversion or concatenation where explicit collection rejection is
intended, such as a `map` callable. Use single quotes or `\${` for literal
`${...}` text.

## Documentation standard

This standard applies to all maintained project code, including `src/`, `bin/`
and `examples/`. It defines authoring and review obligations, not a
claim that every existing file already meets them. New code must follow it; when
changing existing behavior, bring the affected file and interfaces up to this
standard. Shared helpers and safety-sensitive code need the same care as public
interfaces.

### File purpose and context

Start each nontrivial source file with a short explanation of its responsibility
and place in the project. Put it after the shebang and any existing metadata.
State who includes or invokes it, whether loading it only defines behavior, and
which external tools or shared helpers it relies on when that is not evident.
Link the relevant reference for consumer-facing contracts instead of copying it.
Keep metadata and established `Module`, `Symbol`, `Function`, `Task` and
`Artifact` markers intact.

A reader should know what the file is for before studying its commands. A title
such as "Bundle publication" alone does not establish that context.

### Interface contracts

Document public settings and entry points, reusable helpers, and nontrivial
internal functions immediately above their definitions. Use ordinary comments in
Kame/Kash and shell, and docstrings where appropriate in Python. Keep trivial,
self-explanatory definitions brief. Explain the applicable parts of the contract:

- **Purpose and relationships:** the responsibility and the caller's part in it.
- **Inputs:** value shapes, allowed values, path origins, ordering, units,
  defaults and empty-input meaning where relevant. Distinguish an argv list from
  shell text, a primary output from its sidecars, and declared files from a
  directory scan.
- **Results and effects:** returned values or stdout, files created or replaced,
  state retained, ownership and cleanup responsibility. Distinguish diagnostics
  on stderr from data on stdout.
- **Failures and limits:** what stops the operation, what existing state is
  preserved, what may already have changed, and whether retry or cleanup is the
  caller's responsibility. Do not imply rollback, atomic group publication,
  concurrency safety or a security sandbox unless actually provided.

For consumer `?=` settings, retain `# Symbol: NAME` followed by their meaning;
include non-obvious value types and constraints. Public tasks also need `HELP`
entries. For artifact rules, explain the input/output relationship and any
non-obvious prerequisite ordering or invalidation dependencies, not just the
compiler command.

### Implementation commentary

Introduce the concepts and data being manipulated before describing the steps.
For a multi-stage operation, mark the meaningful phases and explain why their
order matters. Comment non-obvious transformations, invariants, safety checks,
format boundaries and consequential alternatives near the code that depends on
them. Prefer "NUL framing preserves newlines in filenames" to "sort the files".

Do not narrate every assignment, repeat an error message, maintain a second
signature in prose, or add comments merely to meet a quota. Explain necessary
complexity; simplify needless complexity rather than documenting around it.
Deferred work must name the actual limitation, not make an unsupported promise.

See [bundle publication](../src/km/sdk/js/lib.kash) for a staged operation and
[output preparation](../src/km/sdk/std/lib.kash) for a shared guard with explicit
responsibility limits.

### Authority and maintenance

Keep each kind of information in its proper place:

| Location | Responsibility |
| --- | --- |
| Source comments and docstrings | Local purpose, current contracts, invariants and rationale needed to modify the code safely. |
| `docs/ref-*.md` | Verified consumer behavior, configuration, formats and usage; preserve existing reference paths. |
| `docs/specs/spec-{000}-{spec_name}.md` | Approved target contracts and design rationale, distinct from current implementation. |

Update affected comments and references with a behavior change. Read callers,
related contracts, configuration and relevant existing checks before describing
behavior. Report deviations from a specification rather than redefining its
intent. Identify proposals and unresolved decisions explicitly. Keep one
preferred term for each concept and link authoritative detail rather than
maintaining competing copies.

During review, read the header and contracts without the body: they should explain
what the code does, how it fits and what a caller can rely on. Then check the
explanation against the implementation and existing evidence, verify local links
and examples where practical, and report verification limits. Comment-only
changes still need syntax checks; do not add tests or documentation tooling solely
to count comments. Do not describe unreviewed files as compliant.
