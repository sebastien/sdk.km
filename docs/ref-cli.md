# Standalone CLI tools

`bin/` provides standalone Python utilities for project maintenance and asset
preparation. They are invoked directly from the caller's working directory, not
through Kame tasks, and are independent of `SDK_MODULES`. Each accepts
`--help`, writes data to stdout and diagnostics to stderr, and exits nonzero on
failure. Paths are relative to the caller unless stated otherwise; these tools
do not provision their own dependencies.

## sdk-collate

`sdk-collate [-v] [FILE...]` extracts translation strings or merges translation
CSVs into a JSON object.

- **No files:** scans `--components` (default `components`) recursively for
  `.xml`/`.xml.paml` files, reads `--data` JSON files (default `data`), and
  applies optional `--config` (default `src/data/collate.json`) and `--templates`
  (default `src/data/string-templates.json`) JSON objects. XML text is
  whitespace-normalized; configuration `strings` groups hold string lists,
  `json` selectors address dotted keys, decimal list indices, `*` wildcards,
  `.` object keys and `@` current strings, and `templates` holds string groups
  and named template rules. Writes one CSV to stdout with header
  `ID,Source,Type,Value,Translation`, all fields quoted and rows deduplicated by
  `Value` (first occurrence wins).
- **With files:** reads strict translation CSVs with that header (UTF-8 with
  optional BOM), merges them in order so the last translation wins, and writes a
  JSON object mapping each `Value` to its translation plus a trailing newline.
  Rows with no translation are omitted unless `--default` supplies a fallback.
- Failures report on stderr without emitting partial CSV/JSON.

## sdk-font-anonymize

`sdk-font-anonymize [-v] [-f FONT...] [-c CSS...]` copies fonts to stable
anonymous names and rewrites literal CSS references in place.

- `FONT` and `CSS` operands accept files or directories; directories are
  scanned non-recursively with the built-in font/CSS suffix sets. Repeat
  `-f`/`-c` to pass more groups.
- Only `<FAMILY>-<WEIGHT>` font basenames are processed; already-anonymized
  `F<40 hex>` names are skipped. Copies keep the original bytes unchanged, leave
  originals intact, use deterministic legacy-derived names and preserve source
  modes. An existing target with identical bytes is reused; differing content
  fails.
- Stylesheet edits cover literal `font-family` lists and `src` `local()`/`url()`
  references, preserving URL query/fragment suffixes; comments, strings,
  shorthand declarations and computed family values are left alone. Original
  stylesheets are rewritten only when text changes.
- Symlinked parents, nonregular inputs and hard-linked stylesheets are rejected.
  Collisions and output checks run before mutation; publication is atomic per
  file, not a rollback-capable multi-file transaction.

## sdk-font-web

`sdk-font-web [OPTIONS] [FONT...]` generates CSS `@font-face` declarations from
existing fonts, or converts a font directory with FontForge.

- **CSS-only mode (FONT operands):** validates supported font extensions and
  writes CSS to `--output` (default `lib/css/fonts.css`; `-` writes stdout).
  `--formats` is a unique comma-separated subset of `eot,woff2,woff,svg,ttf,otf`
  (all by default). Groups files by basename, derives style/weight tokens from
  the basename and emits deterministic `@font-face` rules with URLs relative to
  the output directory, including EOT `?#iefix` and SVG family fragments. No
  matching formats produce a placeholder rule.
- **Conversion mode (no FONT operands):** reads `.otf`/`.ttf` files from
  `--source` (default `src/fonts`, non-recursive, hidden files skipped, `.otf`
  preferred for duplicate basenames), converts with `--fontforge` (default
  `fontforge`) into `--destination` (default `lib/fonts`), and writes CSS as
  above. Conversion formats default to `woff,svg,ttf`; `eot` is rejected because
  FontForge does not generate it.
- FontForge stdout/stderr is forwarded to stderr. Emitted files must be the
  complete declared set of nonempty regular files; unexpected files,
  collisions, symlinked parents and multi-link outputs are rejected. Changed
  files are replaced atomically per file after validation; a later failure does
  not undo earlier replacements.

## sdk-meta

`sdk-meta [--license IDENT] [--git PATH] [--check] [PATH...]` refreshes leading
metadata headers on tracked source files from the project license and committed
Git history. It must run inside a Git checkout and only considers tracked files
(`git ls-files --cached`); missing working-tree files are skipped.

- Header prefix is `#` for `Kamefile`, `Makefile` and
  `.mk`/`.km`/`.kmk`/`.kash`/`.ksh`/`.sh`/`.bash`/`.py` files, and `//` for
  `.js`/`.mjs`/`.cjs`/`.jsx`/`.ts`/`.tsx`/`.mts`/`.cts` files. Only existing
  leading comment blocks containing a metadata field
  (`Project`, `Author`, `License`, `Created`, `Updated` or `Modified`) are
  refreshed; other files are untouched.
- License comes from `--license` (literal identifier), recognized text in
  `LICENSE`/`LICENSE.md`, or a literal `LICENSE` setting in project
  Kamefile/Makefile sources. Ambiguous or missing licenses fail without
  `--license`.
- `Created` and `Updated` use the first-add and latest commit dates from Git;
  existing date fields are retained when history is unavailable. The license
  line is inserted or updated while other metadata fields are preserved.
- `--check` prints the files that would change and exits `1` without writing;
  normal runs print updated paths. Symlinked paths, nonregular or multi-link
  sources are rejected, edits are preflighted and snapshot-verified, and each
  file is replaced atomically. The tool never commits changes.

## sdk-symbols

`sdk-symbols [--ctags PATH] [PATH...]` lists sorted unique symbol rows as
`PATH;TYPE;NAME`, relative to the caller. Without operands it scans `src/`;
directories are recursive, hidden entries and nested symlinks are skipped, and
explicit symlink operands are rejected.

- Requires JSON-capable Universal Ctags via `--ctags` or `SDK_CTAGS` (default
  `ctags`). It filters local/parameter tags, supplements JavaScript/TypeScript
  `import` and `export` declarations with regexes (not a full parser) and
  collects all rows before writing stdout, so failures emit no partial list.
- Paths or symbols containing `;` or line breaks are rejected to preserve row
  framing.

## sdk-typecheck

`sdk-typecheck [-p PROJECT] [--bun PATH] [FILE...]` typechecks a TypeScript
project or selected source files without emitting files or auto-installing
packages.

- `--project` defaults to `tsconfig.json`; a directory resolves to its
  `tsconfig.json`. `--bun` accepts an executable path and defaults to `BUN` or
  `bun`; a missing Bun executable exits `127`.
- Without files it runs `bun x --no-install --package typescript tsc --project
  PROJECT --noEmit` and returns its status. With files, each must exist and use
  `.ts`, `.tsx`, `.mts` or `.cts`; a temporary config extending the project
  selects exactly those files, prints `EOK` or `EFAIL`, and returns the compiler
  status. Temporary configuration is removed on exit.
- Unlike the module `js-check`/`js-typecheck` tasks (see
  [Build artifacts](ref-artifacts.md)), this standalone tool uses Bun's
  `--no-install` package resolution.
