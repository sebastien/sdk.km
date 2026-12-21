# Kame execution findings

Open issues and still-relevant constraints/workarounds. Remove findings when
confirmed resolved; older version-specific observations are not current retests.

- Go 0.7.6 (`5e862db4e435`): a batch `include ...(concat ...)` split across
  lines fails with `PARSE_ERR` (unclosed group, unexpected indentation).
  Bind the multiline expression to a list and spread it on one include line.

- The documented `(tool "name" | ?)` and `(? (tool "name"))` forms fail to
  parse inside a Kash `let` in the installed Kame. `tool "name" ?? nil` works
  there, including for an unavailable `--tool` override.
- Go 0.7.1 (`3e0f0c500414`): `$x/bun` in an argument resolves `$x` and fails;
  use `${x/bun}` instead. The bundled CLI reference shows `$x/cp`.

- An `if` used as a conditional include evaluates its condition during source
  selection, before `module/dir` exists. `files ${module/dir}/...` there fails
  with `SEL_NO_CONTEXT`. Include the file unconditionally, or gate work inside
  the included file.
- Go development build: do not put SDK module includes in a declaration loop
  when they share definitions. `js/config.km` needs `WWW_DIST_PATH` from `www/config.km`
  during output registration. Native `include ...EXPR` composes the discovered
  files into one scope before registering outputs. Consumers outside the SDK
  root need read access to `src/km/sdk` for discovery and loading.

- Go 0.7.0 (`1f1bed500994`): globs and path substitutions return typed paths,
  not strings. `join`, `starts?`, `json`, and equality with authored text
  are not implicit conversions. SDK inventories use `map str` at that boundary.
  For wildcard selection, pass explicit path values in a list or a typed pattern,
  not a string or a scalar path. Kind-filtering an absent explicit list member
  can fail with `FS_ERR`; probe optional exact entries first.

- Go 0.7.0 (`1f1bed500994`): calling a block-bodied function from a declaration
  condition reports `PHASE_INVALID`, even for a body with only `let` and
  `return`. Use expression-bodied functions for declarations and helpers shared
  with pure output registration.

- Go 0.7.0 (`1f1bed500994`): long infix boolean chains and nested helper calls
  count toward `EVAL_DEPTH`. Validate SDK output roots at declaration time,
  not again inside every module membership check used in computed inputs.

- Go 0.7.0 (`1f1bed500994`): a consumer can declare inputs from a sibling SDK
  checkout, but expression `read` still requires grants for the input path.
  The JS config snapshot hashes its declared inputs with `sha256sum` without
  widening expression read authority.

- Native C 0.4.0 (`b6d050b3a7e2`): `do fmt --lang kash` reindents a
  dedented comment into the preceding block. A blank separator does not prevent
  it. This syntax-checked input moves `# Next phase.` under `if` when formatted:

  ```kash
  def example
      if test -e ./file
          echo present
      # Next phase.
      echo next
  ```

  Execution is unchanged, but the comment then describes the wrong scope. Keep
  authored phase-comment indentation rather than applying that formatter output.

- Native C 0.4.0 (`b6d050b3a7e2`): Kash quoted strings reject `\0` as an
  escape. To pass a NUL-format escape to external `printf`, write `"%s\\0"`
  in Kash source; a `do run --lang kash` probe confirmed that it emits NUL-framed
  arguments, including an argument containing a space.

- Native C 0.4.0 (`b6d050b3a7e2`): a process capture nested inside a value
  `map` callback panicked (`nil pointer dereference`) in a standalone Kash
  probe: `(map ([output] (line $(realpath -ms -- $output))) outputs)`.
  Computing clean paths with pure `(abspath output)` in that callback works.

- Native C 0.4.0 (`b6d050b3a7e2`): `:env [KEY: value] sh` parses as Kash but
  fails at runtime because stage setup receives no record. Bind the record with
  `let installer-env = [KEY: value]` and use `:env $installer-env sh`; the
  project-local mise installer smoke probe passed with the bound form.

- Native C 0.4.0 (`b6d050b3a7e2`): reading a task's own manifest with
  `(exists? path)` / `(read path)` and replacing it in that same task produced
  `INPUT_UNSTABLE` on first publication. OpenCode's always-run reconciliation
  probes existence/content using untracked `test`/`cat` command arguments; a
  direct task smoke probe then completed without the self-input warning.

- Native C 0.3.5 (`500cda95f326` development build): put inspection overrides
  after the subcommand (`kame do plan --set 'NAME=VALUE' TARGET`). Starting with
  `kame --set ... do plan TARGET` selects build mode and treats `do` and `plan`
  as targets; it can execute recipes rather than performing read-only inspection.
  Not retested on 0.4.0.

- Native C 0.4.0 (`18987c06f7f0`): nonempty `for`, global Kash callable reuse,
  and `.kmk`-formatted shared includes passed focused probes. Those 0.3.5
  workarounds are not required on this binary. This is not a Node/WASM result.
