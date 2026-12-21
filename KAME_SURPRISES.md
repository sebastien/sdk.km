# Kame execution findings

Open issues and still-relevant constraints from Go 0.7.6 (`5e862db4e435`).
Resolved findings were removed after testing the local Kame development build
based on `e0ddb933`. Released 0.7.6 binaries still need the older workarounds.

- Go 0.7.6 (`5e862db4e435`): `(pattern "{digest:~[0-9a-f]{64}}")` fails
  with `PAT_INVALID` when evaluated. Check length separately and use
  `[0-9a-f]+` in the capture.

- Go 0.7.6 (`5e862db4e435`): do not put SDK module includes in a declaration
  loop when they share definitions; `js/config.km` needs `WWW_DIST_PATH` from
  `www/config.km` during output registration. Batch `include ...EXPR` composes
  the discovered files into one scope before registering outputs. Consumers
  outside the SDK root need read access to `src/km/sdk` for discovery and
  loading.

- Go 0.7.6 (`5e862db4e435`): globs and path substitutions return typed paths,
  not strings. `join`, `starts?`, `json`, and equality with authored text
  are not implicit conversions. SDK inventories use `map str` at that boundary.
  `files`/`wildcard` accept a typed pattern or an explicit list of paths, not a
  string or scalar path.

- The 32-expression evaluation-depth limit still counts nested helper calls
  and can report `EVAL_DEPTH`.
  Validate SDK output roots at declaration time, not again inside every module
  membership check used in computed inputs.

- Go 0.7.6 (`5e862db4e435`): a consumer can declare inputs from a sibling SDK
  checkout, but expression `read` still requires grants for the input path.
  The Bun config snapshot hashes its declared inputs with a `sha256sum` capture
  without widening expression read authority.

- Go 0.7.6 (`5e862db4e435`): Kash quoted strings reject `\0` as an
  escape. To pass a NUL-format escape to external `printf`, write `"%s\\0"`
  in Kash source; a `do run --lang kash` probe confirmed that it emits NUL-framed
  arguments, including an argument containing a space.

- Go 0.7.6 (`5e862db4e435`): reading a task's own manifest with tracked
  `(exists? path)` / `(read path)` and replacing it in that same task emits
  `INPUT_UNSTABLE` on first publication. OpenCode's always-run reconciliation
  probes existence/content using untracked `test`/`cat` command arguments; a
  direct task smoke probe then completed without the self-input warning.

- Put inspection overrides after the subcommand
  (`kame do plan --set 'NAME=VALUE' TARGET`). Omitting `do` can execute
  recipes: `kame --set ... plan TARGET` builds targets named `plan` and `TARGET`.
