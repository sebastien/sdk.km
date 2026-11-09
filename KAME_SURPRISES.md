# Kame execution findings

Open issues and still-relevant constraints/workarounds. Remove findings when
confirmed resolved; older version-specific observations are not current retests.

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
