# Conventions

One `.kmk` per module. Looking at `src/km/sdk/` is the module list. Process
boundaries that stay files live beside the module that owns them
(`src/km/sdk/<module>/`). Kash recipes are the default. A Bash or Python file
exists only when Kash cannot own the process: inherited environment without an
env grant, stderr merge, Bash quoting, a terminal session, or a file protocol.

| Kind | Shape | Example |
| --- | --- | --- |
| Overridable setting | `UPPER_SNAKE`, assigned with `?=` | `JS_BIN ?= "bun"` |
| Derived value | `UPPER_SNAKE`, assigned with `=` | `JS_BUNDLE_FILES` |
| Project root | `PATH_<ROLE>` | `PATH_SRC`, `PATH_DIST` |
| Module root | `<MODULE>_<ROLE>_PATH` | `WWW_DIST_PATH`, `TF_SOURCE_PATH` |
| Inventory | `SOURCES_<LANG>`, `TESTS_<LANG>` | `SOURCES_PY` |
| Executable | `<MODULE>_BIN`, or `<MODULE>_<TOOL>_BIN` | `TF_BIN`, `SH_FMT_BIN` |
| Function | `<module>-<verb>` | `py-dist-source` |
| Predicate | trailing `?` | `sdk-module?` |
| Effect | trailing `!` when evaluation runs a process | `std-prepare-output!` |
| Task | `<module>-<verb>`, or a bare phase | `tf-plan`, `prep` |
| Service | `service <module>-<verb>` | `www-run` |
| Help | `HELP += [[name: kind: summary:]]` | `kind` is `task` or `service` |

Document every consumer `?=` and every help task. Do not keep a second name for
the same setting or task. `std` is always loaded; other modules are not.
