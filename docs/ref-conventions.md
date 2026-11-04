# Conventions

One public `.kmk` entry point per module. Looking at `src/km/sdk/` is the module list.
Internal libraries live under their owner, such as `std/bun.kmk` for shared Bun
configuration and `std/output.kash` for output preparation. Process
boundaries that stay files live beside the module that owns them
(`src/km/sdk/<module>/`). Keep orchestration in Kash recipes and reusable process
bodies in imported `.kash` libraries. Do not embed those bodies as `(kash TEXT)`
wrappers. Standalone `.kash` entry points need an external caller, not merely a
reusable implementation. Bash
or Python boundaries remain for inherited environment without an env grant,
Bash export quoting, terminal handoff, and vendor installer protocols. Stderr routing and typed capture do not require Bash.

| Kind | Shape | Example |
| --- | --- | --- |
| Overridable setting | `UPPER_SNAKE`, assigned with `?=` | `JS_BIN ?= "bun"` |
| Derived value | `UPPER_SNAKE`, assigned with `=` | `JS_BUNDLE_FILES` |
| Project root | `PATH_<ROLE>` | `PATH_SRC`, `PATH_DIST` |
| Module root | `<MODULE>_<ROLE>_PATH` | `WWW_DIST_PATH`, `TF_SOURCE_PATH` |
| Inventory | `SOURCES_<LANG>`, `TESTS_<LANG>` | `SOURCES_PY` |
| Executable | `<MODULE>_BIN`, or `<MODULE>_<TOOL>_BIN` | `TF_BIN`, `SH_FMT_BIN` |
| Complete command argv | `<MODULE>_COMMAND` | `CLOUDFLARE_COMMAND` |
| Function | `<module>-<verb>` | `py-dist-source` |
| Predicate | trailing `?` | `sdk-module?` |
| Effect | trailing `!` for process execution or mutation | `std-prepare-output!` |
| Task | `<module>-<verb>`, or a bare phase | `tf-plan`, `prep` |
| Service | `service <module>-<verb>` | `www-run` |
| Help | `HELP += [[name: kind: summary:]]` | `kind` is `task`, `service` or native `command` |

Group settings, derived inventories, phase/help registrations, functions, task
rules and artifact rules in that order where practical. Small modules need no
empty sections. Document consumer `?=` settings and list supported public tasks
in `HELP`; prerequisite-only orchestration tasks are internal, not aliases.
Do not keep a second name for the same setting or task. `std` is always loaded;
other modules are not. Compatibility with the old Make SDK is not required.

Declare each producer's actual helper dependencies, including helpers invoked by
other helpers. Do not use a repository-wide script inventory to invalidate
unrelated outputs. Kame owns precedence and ambiguity between rules; source
inventory checks remain appropriate when multiple inputs map through one rule.
