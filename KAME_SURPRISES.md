# Kame execution findings

Open issues and still-relevant constraints/workarounds, retested on Go 0.7.6
(`5e862db4e435`). Remove findings when confirmed resolved; older
version-specific observations are not current retests.

- Go 0.7.6 (`5e862db4e435`): a batch `include ...(concat ...)` split across
  lines fails with `PARSE_ERR` (unclosed group, unexpected indentation).
  Bind the multiline expression to a list and spread it on one include line.

- Go 0.7.6 (`5e862db4e435`): the documented `(tool "name" | ?)` and
  `(? (tool "name"))` forms fail to parse inside a Kash `let`.
  `tool "name" ?? nil` works there, including for an unavailable `--tool`
  override.

- Go 0.7.6 (`5e862db4e435`): `$x/bun` in an argument resolves `$x` and fails
  with `REF_MISSING`; use `${x/bun}` instead. The bundled CLI reference still
  shows `$x/cp`.

- Go 0.7.6 (`5e862db4e435`): a conditional include's condition is evaluated
  during source selection, where `module/dir` has no file-backed source context
  (`SEL_NO_CONTEXT`) and `files` is rejected as a configuration capability
  (`CAP_DENIED`). Include the file unconditionally, or gate work inside the
  included file.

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
  string or scalar path. Kind-filtering an absent explicit list member can fail
  with `FS_ERR`; probe optional exact entries first.

- Go 0.7.6 (`5e862db4e435`): calling a block-bodied function from a declaration
  condition reports `PHASE_INVALID`, even for a body with only `let` and
  `return`. Use expression-bodied functions for declarations and helpers shared
  with pure output registration.

- Go 0.7.6 (`5e862db4e435`): the 32-expression evaluation-depth limit counts
  long infix boolean chains and nested helper calls, reporting `EVAL_DEPTH`.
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

- Go 0.7.6 (`5e862db4e435`): put inspection overrides after the subcommand
  (`kame do plan --set 'NAME=VALUE' TARGET`). `kame --set ... do plan TARGET`
  now reports `OPT_CONFLICT`, but `--define` or `-f` before `do plan` (and
  `kame --set ... plan TARGET` without `do`) still selects build mode, treats
  command words as targets, and can execute recipes rather than performing
  read-only inspection.
