# Standalone deliverable dispositions

These are public deliverables, independently of the module graph. Helpers marked
available below ship in the SDK's `bin/`; prep does not install them globally or
copy them into a consumer's `bin/`. Others remain deferred and **none is silently
retired**. The old repository's Markdown was searched for helper names, then the
old `src/sh` consumers were traced; neither found a shipped-library use, which is
not evidence that external consumers do not use them.

| Deliverable in sdk.mk | Disposition / required migration work |
| --- | --- |
| `bin/sdk-meta` | Available standalone using Python 3.10+ and Git. Tracked-file metadata, literal Make/Kame license defaults, committed dates, non-writing check mode and safe per-file replacement have disposable CLI coverage. No shell loader or project evaluation. See below. |
| `bin/sdk-symbols` | Available standalone using Python 3.10+ and installed JSON-capable Universal Ctags; no Node/usage/mise bootstrap. Sorted `PATH;TYPE;NAME` format, common import/export aliases and fail-closed ctags handling have fake-tool CLI coverage. See below. |
| `bin/sdk-symbols.sh` | Available compatibility entry point, installed beside `sdk-symbols`. Reuses its CLI, selection and fail-closed output; accepts legacy `CTAGS` as one executable path only. Needs Bash/GNU realpath plus the primary helper's prerequisites. |
| `bin/sdk-typecheck` | Available standalone: Python 3.10+, Bun and installed TypeScript. Project/selected-root CLI and private temporary-config cleanup are fake-compiler validated; compiler failures now return nonzero. No legacy checkout root/log loader or automatic package installation. See the contract below. |
| `bin/sdk-font-anonymize` | Available as a standalone Python 3.10+ executable; legacy basename/family hashes and CLI retained, WOFF2 directory discovery added. Disposable opaque-font/CSS fixtures cover copies, quoting, idempotence, collision/link preservation and standalone use. See the contract below. |
| `bin/sdk-font-web` | Available standalone Python 3.10+ helper; conversion requires an installed FontForge with native scripting. Existing-file CSS mode needs no vendor executable. Staging, argv transport and CSS contracts have fake-vendor CLI coverage; real fonts/rendering remain unverified. |
| `bin/sdk-collate` | Available standalone using Python 3.10+ standard library. Deterministic XML/JSON/template extraction, caller-relative path overrides, CSV-to-JSON merging and fail-closed malformed-input handling have real CLI coverage. See below. |
| `src/sh/lib.sh` | Deferred public loader compatibility; do not copy it without its selected library dependencies. |
| `src/sh/lib-colors.sh`, `lib-log.sh`, `lib-testing.sh` | Deferred shell API compatibility; not replaced merely by SDK recipe logging or std shell-test execution. |
| `src/sh/std.prompt.sh` | Deferred prompt behavior. The old std shell recipe references it; the new `shell` explicitly uses ordinary Bash plus runtime/dependency paths. No prompt parity is claimed. |
| `src/sh/install.sh` | Deferred installer/support API review; not invoked as a hidden compatibility fallback. |

The installed `etc/` inventory was compared using
`diff -qr ../sdk.mk/etc etc`. Editor/tool defaults, agents and the other skills
remain identical; `etc/opencode/skills/review-sh/SKILL.md` was updated to stop
documenting the absent `lib.sh` loader and to use `NO_COLOR`. Selection is
explicit; no recursive copy of arbitrary SDK data is performed. There is no
runtime lookup into a sibling sdk.mk checkout.

### Old `src/sh` libraries

The `src/sh` tree was surveyed for documented consumer usage. References found:
`bin/sdk-symbols.sh` (rewritten as a standalone entry point), `std/rules.mk`
(`std.prompt.sh` as a Bash `--rcfile`), `tf/rules.mk` (adding `src/sh` to `PATH`),
`AGENTS.md` and the `review-sh` skill. None ships a library to consumers, and the
new SDK neither loads nor installs these files. They remain deferred public
deliverables: a consumer that used them must retain the old files and their
dependencies, as no equivalent is provided. No helper was retired for lack of a
graph reference.

Consumers needing a deferred helper should retain an explicitly installed legacy
helper **and all its dependencies**, or contribute a reviewed adaptation with
fixtures. Do not infer that copying one executable makes it standalone.

## `sdk-meta`

Run `bin/sdk-meta` from the SDK or copy it to a chosen bin directory. It needs
Python 3.10+ and Git, not Kame or the old shell loader:

```bash
./deps/sdk/bin/sdk-meta --check
./deps/sdk/bin/sdk-meta src/
./deps/sdk/bin/sdk-meta --license MIT src/example.py
```

Default selection is all Git-tracked files in the repository, even from a
subdirectory. Explicit files/directories are caller-relative literal paths, not
Git pathspec patterns. Untracked/missing tracked files and unsupported extensions
are skipped in a repository-wide scan; explicit missing paths fail. `--git PATH`
selects one executable, not a shell prefix. No staging, commit, tag, fetch or
configuration evaluation is performed.

The helper recognizes leading `#` metadata in Make, Kame/Kash, Python and shell
files, and `//` metadata in JS/TS variants. A recognized header contains
`Project`, `Author`, `License`, `Created`, `Updated` or `Modified` fields. Files
without such a leading header are unchanged. License follows the first author
(or project if there is no author); duplicate old license/date fields are
reconciled. `Created` uses the earliest addition in followed committed history;
`Updated` uses the latest committed file date, not the working-copy time.
`Modified` is removed. Files without history get no generated dates.

License inference prefers `LICENSE`, then `LICENSE.md`, using the legacy
MIT/Apache-2.0/ISC/BSD-3 text heuristics. This is not legal classification or
complete SPDX inference; `BSD-3` remains the legacy spelling. Unsupported
license text fails instead of falling through to a conflicting setting.
Without a license file, a literal `LICENSE` assignment in `Makefile.kmk`,
`make.kmk`, `src/kmk/main.kmk` or `Makefile` supplies the identifier. Expressions
and includes are not evaluated. `--license` bypasses inference; identifiers may
contain letters, digits, dots, pluses and hyphens, not multiline text/expressions.

`--check` lists files needing changes and exits 1 without writing; unchanged
checks exit 0, and errors are diagnosed on stderr. Rewrites preserve shebangs,
executable modes and body bytes, including CRLF and a missing final body newline.
Unchanged runs preserve mtimes. All selected inputs are validated before any
publication; source symlinks, linked parents, hardlinks, invalid UTF-8 and changed
source snapshots are refused. Successful replacements are atomic **per file**;
ordinary failure cleans temporary files. Extended attributes/ownership, multi-file
transactions, abrupt termination, concurrent-editor races and other platforms
are not guaranteed. Use `--check` and review changes before committing yourself.

## `sdk-collate`

Run `bin/sdk-collate` from the SDK or copy it to a chosen bin directory. It needs
only Python 3.10+, not Kame, a sibling SDK or installed packages. Inputs are
caller-relative and read-only; output goes to stdout:

```bash
./deps/sdk/bin/sdk-collate > strings.csv
./deps/sdk/bin/sdk-collate translations-fr.csv > translations-fr.json
./deps/sdk/bin/sdk-collate --default TODO common.csv project.csv > translations.json
```

With no CSV operands, it scans `components/` recursively for XML and XML-shaped
`.xml.paml` files, and `data/*.json` nonrecursively. It does not render Paml.
Optional configuration remains `src/data/collate.json`, with `strings` mapping
group names to literal string lists and `json` mapping data basenames to selector
lists. `items.*.label` traverses objects/lists; numeric segments index lists.
List-form selectors allow literal dots in names: `["punctuated.key"]`.
Terminal `"."` selects object keys and `"@"` selects the current string, e.g.
`["names", "."]`. Selected values must be strings; missing object keys are skipped.

Optional `src/data/string-templates.json` retains literal groups and `templates`
rules containing `template` text and an optional `values` group name. Template
rows retain the old `name-value` IDs; this is string collection, not template
evaluation. XML whitespace is normalized; JSON/template text is preserved.
Duplicate values keep their first source. File traversal and CSV output are
deterministic, with the original `ID,Source,Type,Value,Translation` columns.

`--components`, `--data`, `--config` and `--templates` override these paths.
Absent conventional source directories/configuration are valid empty inputs;
explicit configuration paths must exist. Unconfigured JSON files warn and add
no selected strings; malformed JSON still fails rather than hiding a bad input.

CSV mode requires those five header columns, accepts additional trailing columns,
and merges every operand into **one** JSON object in argument order. The last
included translation wins. Untranslated rows are omitted unless `--default` is
supplied; an explicit empty default includes an empty value. CSV quoting, multiline
text, Unicode and UTF-8 BOMs are supported. Use `--` before leading-dash operands.

Malformed configuration, XML/JSON/CSV, nonstring selections and missing explicit
inputs return nonzero before publishing stdout. Unlike the old helper, errors
are not silently replaced with empty results or concatenated JSON documents.
The complete output is buffered in memory; large corpora, concurrent edits and
other platforms remain unverified. No input rewriting or atomic file-redirection
guarantee is provided: use a staged output when replacing existing translations.

## `sdk-font-web`

Run from `bin/` or copy the executable to a chosen bin directory. Python 3.10+
standard-library modules are sufficient for CSS from existing files; directory
conversion additionally needs an installed FontForge with native (`ff`) scripting.
No package or FontForge installation is attempted:

```bash
# Convert nonhidden OTF/TTF sources into WOFF/SVG/TTF, then write the CSS.
./deps/sdk/bin/sdk-font-web
# CSS only for explicit existing fonts; no FontForge invocation.
./deps/sdk/bin/sdk-font-web lib/fonts/Example-Regular.woff2 -o lib/css/fonts.css
./deps/sdk/bin/sdk-font-web --source assets/fonts --destination out/fonts --formats woff2,woff,ttf -o out/fonts.css
```

Defaults remain `src/fonts`, `lib/fonts` and `lib/css/fonts.css`. `--source` and
`--destination` configure directory-conversion mode; discovery is nonrecursive,
and OTF takes precedence over TTF when both share a basename. Explicit font
operands select **CSS-only** mode, matching the old helper's actual behavior
rather than its misleading conversion help. `--output -` writes CSS to stdout
with URLs relative to the current directory; other URLs are relative to the CSS
file. Files can span directories. Duplicate basename/format inputs are refused.

`--formats` selects unique comma-separated formats. Directory conversion defaults
to `woff,svg,ttf`; CSS-only mode supports EOT, WOFF2, WOFF, SVG, TTF and OTF.
Explicit WOFF2 conversion requires a capable FontForge build. The old converter
requested EOT, which [FontForge's output implementation](https://github.com/fontforge/fontforge/blob/master/fontforge/savefont.c)
does not provide; the port does not repeat that failing default or claim EOT
conversion. Existing EOT inputs retain their `?#iefix` CSS URLs, while an explicit
EOT conversion request fails before invoking FontForge. No external EOT converter
is installed implicitly. Font formats/internal metadata and SVG fragment IDs
remain vendor responsibilities, not validated font parsing by this helper.

Family/style/weight are still inferred from the basename (split at its first
hyphen), including the corrected extra/ultralight-before-light weight of 100.
CSS strings are escaped and URL paths percent-encoded. Empty implicit source sets
produce the legacy `.stdkit-font-web` placeholder without invoking a tool;
explicit missing sources or invalid inputs fail. `--fontforge` selects one
executable path, not serialized shell arguments. Paths are passed as native
[FontForge script arguments](https://fontforge.org/docs/scripting/scripting.html#scripting-language),
never embedded in executable script text. Vendor stdout is sent to stderr so it
cannot corrupt CSS stdout.

Conversion stages the entire selected batch, requiring all declared products to
be nonempty regular files before publication. Unexpected files/links and vendor
failure preserve the previous fonts/CSS; known `.afm` sidecars are discarded only
inside private staging. CSS references only selected fonts, never an unrelated
stale destination scan. Output symlinks, linked parents, hardlinked outputs and
source/output collisions are refused. Publication is atomic per file, **not** a
batch transaction or concurrent-editor/crash guarantee. Identical bytes preserve
mtimes/modes, but conversion itself reruns; vendor reproducibility is not claimed.
Deselected physical products remain untouched. Copied CLI fixtures use opaque
bytes and fake FontForge, not real conversion or browser/font rendering; those
and broader platform behavior remain unverified.

## `sdk-font-anonymize`

Run it from the SDK checkout, or copy the executable to a chosen project/user
`bin/` directory. It needs only Python 3.10+ standard-library modules, not Kame,
FontForge, another SDK checkout or a tool installation:

```bash
./deps/sdk.km/bin/sdk-font-anonymize --fonts ./staging/fonts --css ./staging/css
```

Use disposable/staged CSS: it is rewritten in place. `-f`/`--fonts` and
`-c`/`--css` accept multiple paths and may be repeated; `-v`/`-vv` enable logging.
Directory discovery is nonrecursive: fonts include OTF/EOT/TTF/WOFF/WOFF2/SVG;
stylesheets include CSS/PCSS/CCSS. Explicit files are also accepted. Fonts must
use `<FAMILY>-<WEIGHT>` names with one hyphen; other names warn and are skipped,
and existing `F<40 hex digits>` anonymous names are skipped quietly.

The legacy repeated-SHA512/SHA1 mapping is based on the basename/family, **not
file contents or a security/privacy guarantee**. Matching fonts are copied to
`F<hash>.<extension>` in the same directory; originals are retained. Font bytes
and internal metadata are not altered, so publish only the intended files.
CSS filename/family/concatenated-family-weight tokens are replaced in one pass;
longer unrelated identifiers are preserved. This is token-aware textual
replacement, not a CSS parser or arbitrary URL crawler: matching tokens in other
CSS contexts can also change. Review generated CSS, especially SVG fragments and
unusual naming conventions. Browser/font-format validity is not established by
the opaque-byte fixtures.

Existing byte-identical anonymous copies are reused without rewriting; conflicts
fail rather than silently accepting stale contents. Linked/nonregular inputs,
symlinked parents/anonymous destinations, invalid UTF-8 CSS and changed hard-linked
stylesheets are rejected. Inputs/collisions are checked before copying. Each file
is published atomically, anonymous copies never replace existing destinations,
and ordinary permission bits are preserved. There is no multi-file transaction,
concurrent-editor guarantee, automatic pruning, or modification of font metadata.
I/O failure can leave earlier completed copies/edits; temporary files are cleaned.
Acceptance validates the POSIX host only; other platforms remain unverified.

## `sdk-typecheck`

Run `bin/sdk-typecheck` from the SDK checkout or copy it into a chosen bin
directory. It needs Python 3.10+, Bun and an already installed `typescript`
package; no Kame, legacy shell library, SDK-relative project layout or implicit
tool installation is required:

```bash
./deps/sdk.km/bin/sdk-typecheck
./deps/sdk.km/bin/sdk-typecheck src/example.ts src/component.tsx
./deps/sdk.km/bin/sdk-typecheck --project packages/app/tsconfig.json src/example.ts
```

`-p`/`--project` accepts a config file or a directory containing `tsconfig.json`,
defaulting to the caller's `./tsconfig.json`. Missing config/files and unsupported
extensions fail rather than silently succeeding. Selected roots accept
TS/TSX/MTS/CTS files (including declaration files), relative to the caller, with
duplicates removed. Use `--` before filenames beginning with `-`.

The command invokes `bun x --no-install --package typescript tsc --project ...
--noEmit` in the selected config's directory. `--bun PATH` overrides the executable;
otherwise `BUN` is an executable path, defaulting to `bun`, **not serialized shell
command text**. For mise, run the helper inside an explicitly selected mise
environment rather than using the old `BUN="mise x -- bun"` convention.
`--no-install` disables automatic installation; it is not a general offline or
network-isolation guarantee for the vendor CLI.

Project-wide mode passes the original config through unchanged. Selected-root
mode creates a mode-`0600` JSON config beside it, extends the original config,
replaces inherited `files`/`include`/`exclude` with explicit roots, and removes the
temporary config after compiler success, failure, signalled return or ordinary
invocation error. Original JSONC is never parsed/rewritten by the helper, and
inherited compiler options/path origins are retained. Root selection does not
exclude imported dependencies or ambient types; TypeScript decides the program
closure. Project `references` are not inherited through `extends`; selected-root
checking is not a build-mode/project-reference replacement, and composite projects
can require project-wide invocation.

Compiler output is forwarded without parsing. Selected-root mode prints one
`EOK`/`EFAIL` for the batch (not one per input) and preserves nonzero compiler
status; project-wide mode adds no marker. No outputs are intentionally emitted.
Abrupt wrapper termination/crash cleanup, live Bun/TypeScript interoperability,
broader project-reference configurations and non-POSIX hosts remain unverified.

## `sdk-symbols`

Run `bin/sdk-symbols` from the SDK checkout or copy that executable into a chosen
bin directory. It needs Python 3.10+ and an installed Universal Ctags build with
JSON output support (`libjansson`); it no longer invokes Node, usage, mise or SDK
shell libraries. Nothing is installed automatically:

```bash
./deps/sdk.km/bin/sdk-symbols
./deps/sdk.km/bin/sdk-symbols src/example.ts other/source.py
./deps/sdk.km/bin/sdk-symbols --ctags /path/to/ctags src/
```

Without paths it scans dotted filenames recursively beneath `./src`, excluding
hidden entries and nested symlinks. Explicit files/directories replace that
selection; duplicate paths/rows are removed. Explicit symlink inputs and missing/
nonregular paths fail. Extensionless files remain ignored. An absent default
`src/` yields an empty result without invoking ctags. Use `--` before leading-dash
input names. `--ctags` overrides `SDK_CTAGS`, otherwise `ctags` is found on PATH;
the setting is one executable path, never serialized shell command text.

The command requests ctags JSON Lines, long kind names/qualified extras and
explicit stdout output (`-f -`). Results are sorted relative-caller
`PATH;TYPE;NAME` rows; local/parameter tags and unqualified method names are
filtered as in the legacy helper. Basic JS/TS import/export declarations are
supplemented with local/export aliases, default/namespace imports and namespace
exports. This remains regex-based, not an AST/API-completeness guarantee: comments,
unusual declarations, string-named exports and complex syntax need real parser
validation. Types/names/paths containing row delimiters are rejected rather than
emitted ambiguously.

All rows are collected before stdout publication. Missing/failed/signalled ctags,
invalid JSON/tag records, unsupported row delimiters and invalid UTF-8 JS/TS fail
without publishing an incomplete list; ctags stderr is forwarded. The helper
does not write a tags file. Memory use grows with the collected file/tag set;
timeouts, large trees, concurrent edits, real ctags/parser interoperability and
other platforms remain unverified.

### Shell command compatibility

`bin/sdk-symbols.sh` delegates to the **colocated** `sdk-symbols` executable;
install/copy both files together. It needs Bash and GNU `realpath`/`dirname` in
addition to Python and Ctags. A symlink to the wrapper resolves back to the pair;
a missing primary helper fails without searching PATH for a substitute. It no
longer sources SDK shell libraries, invokes mise automatically, parses tag JSON
with awk, or suppresses failed Ctags invocations.

The wrapper forwards all argv and preserves the primary helper's stdout/status.
`--ctags` wins over `SDK_CTAGS`, which wins over legacy `CTAGS`; all are single
executable paths, never serialized command prefixes. For mise, wrap the command
explicitly (`mise x -- ./deps/sdk/bin/sdk-symbols.sh`), not `CTAGS="mise x -- ctags"`.
Both names now use the primary selection policy: recursive directory operands,
hidden entries skipped by default, explicit missing/linked inputs rejected.
Select a hidden directory/file explicitly if needed. The old shell variant's
silent skips and incomplete successful output are intentionally not reproduced.
Copied-pair/symlink, override-precedence and failure/status behavior have fake-
Ctags CLI coverage; no independent Bash parser or real Ctags interoperability is
claimed.
