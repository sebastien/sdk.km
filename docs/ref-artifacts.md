# Build artifacts

Modules discover source inputs and produce files under configured build and
distribution roots. This reference describes language and web outputs; the
publication allowlist and Python copy ownership are covered in
[Distribution](ref-distribution.md).

## Language outputs

JavaScript and TypeScript libraries distribute without a bundle entry, into
separate `lib/js` and `lib/ts` trees. Conventional entries prefer TypeScript over
JavaScript. Bundle files default beneath `WWW_DIST_PATH` when `www` is selected,
otherwise beneath `PATH_DIST`. TypeScript build and distribution rules stage
compiler output beside the destination; a failed compile keeps the prior file.

`js-check` runs Biome for selected JS/TS sources, then typechecks when a project
`tsconfig.json` exists. `js-typecheck` runs only that conditional typecheck. Both
invoke `bun x --package typescript tsc --noEmit`: `tsc` is the executable from
the `typescript` package, not an unqualified package guess. They honor `CMD` and
`--tool bun=PATH` and fail when the compiler fails. With no
config they skip TypeScript. Unlike standalone
[`sdk-typecheck`](ref-cli.md#sdk-typecheck), module tasks retain Bun's normal
package-resolution/install policy; they are not an offline or `--no-install`
interface. Real compiler/package resolution remains unverified.

ClojureScript compiles to declared `.mjs` outputs under `PATH_BUILD/lib/cljs`,
preserving paths relative to `CLJS_SOURCE_PATH` (default `PATH_SRC/cljs`).
`CLJS_BUILD_PATH` changes the output root. `SOURCES_CLJS` is the source set.
It accepts typed path lists or space-separated text, and an empty list is a
valid no-op. Paths must be explicit `.cljs` files beneath the configured source
root. Use typed lists for filenames with spaces.
`CLJS_EXTENSION` accepts a leading dot (`.mjs`/`.js`) or bare `mjs`/`js` spellings;
one normalized suffix controls declarations and the compiler's extension flag.
Empty, path-like or nonstring extensions fail before invoking a compiler.
`CLJS_PACKAGE` selects the Squint
package specification (default `squint-cljs`); the command is
`bun x --package PACKAGE squint compile ...`. `CLJS_CONFIG_INPUT` declares a
tracking-only dependency (default `./squint.edn`); Squint itself reads the
project-root file, so arbitrary config-file selection is not exposed.
`cljs-build` requests those artifacts for both build and check phases.
Distribution copies them under `CLJS_DIST_PATH` (default `PATH_DIST/lib/cljs`)
and includes those copies in `DIST_FILES`; `CLJS_BUILD_PATH` remains the compiler
output root.
Raw JSX output is unsupported.

## Shell script distribution

Enable `scripts` to copy `PATH_SRC/sh/<name>.sh` to `PATH_DIST/<name>.sh`
with `scripts-dist` or `dist`. The module neither executes the scripts nor
enables `sh` checks. `SCRIPTS_NAMES` lists candidate basenames without `.sh`
(default `["env", "run", "check"]`). Missing candidates are skipped. Direct
output requests also reject unselected names. Copies preserve executable bits.

## JavaScript bundle groups

`JS_BUNDLE_SIDECARS`, `JS_BUNDLE_DEBUG_SIDECARS` and `JS_SERVER_SIDECARS` declare
complete companion-file lists. Derived `*_FILES` lists group each primary and
its companions into one producer; a missing sibling regenerates the group.
Minified/server groups join build and dist automatically. Debug groups remain
explicit unless `WWW_BUNDLE_DEBUG` is enabled or the project adds them to a phase.
Group files must be unique and under `PATH_DIST`, with companions below the
primary's directory. Kame selects between producers: literal outputs override
templates, narrower templates override broader ones, and equal or incomparable
matches are ambiguous. The SDK does not maintain a cross-module collision registry.

Typed `JS_BUNDLE_OPTS`, `JS_BUNDLE_DEBUG_OPTS` and `JS_SERVER_OPTS` pass vendor
flags unchanged; the SDK owns output-placement flags. `JS_BUNDLE_INPUTS` tracks
JS/TS, CSS/CSS-as-JS, JSON/data/static sources by default; add other imported
files explicitly. Bun remains the CLI boundary, not a new SDK compiler API.

Groups build in a private staging directory. Missing, undeclared or nonregular
emissions fail before prior outputs are replaced; only the exact declared set of
regular files is published. `.js` entry names use `[ext]` so CSS companions keep
their `.css` extension; custom extensions retain literal naming. Publication is
per-file after complete validation, not a transactional whole-group swap.
Hash-named assets are not discovered automatically: declare their names or use
vendor naming flags, and keep separate groups' asset paths disjoint. Removing a
declaration excludes a file from archives but does not delete its old copy.

## Web outputs

`www/rules.km` declares page and asset producers, aggregate tasks, the runtime
tree and the service. `www/lib.km` selects sources and computes bundle markup.
`www/lib.kash` renders and publishes the selected files.

Derived web inventories include `WWW_BUILD_HTML`, `WWW_BUILD_XML`,
`WWW_DIST_HTML`, `WWW_DIST_CSS`, `WWW_DIST_XML`, `WWW_DIST_COMPILED_CSS` and
`WWW_DIST_ASSETS`. Web distributions include authored HTML/CSS, JS/TS modules,
JSON, data, static files and compiled CSS. Authored HTML maps to
`<WWW_DIST_PATH>/<path>.html`, XML to `<WWW_DIST_PATH>/xml/`, CSS to
`<WWW_DIST_PATH>/lib/css/`, compiled CSS to `<WWW_DIST_PATH>/lib/css/compiled/`,
JSON to `<WWW_DIST_PATH>/lib/json/`, JS/TS modules to `<WWW_DIST_PATH>/lib/js/`
and `<WWW_DIST_PATH>/lib/ts/`, and data/static trees to
`<WWW_DIST_PATH>/data/` and `<WWW_DIST_PATH>/static/`.
Conflicting authored destinations fail rather than silently dropping a category.
These are source-mapping checks within one rule, not restrictions on more-specific
Kame producers. HTML, XML and CSS transforms stage their output before replacement;
a failed tool does not truncate the previous output.

`www-serve` serves the project root when `WWW_SERVE_PATH` is empty. An explicit
directory must be accessible; startup stops rather than serving the project
root if changing directory fails.

`kame --set WWW_BUNDLE=true www-bundle` reserves `index.html` for the bundle
page. Without this typed flag, authored HTML (including `index.html` and
`bundle.html`) remains ordinary tidied HTML. Bundle mode needs a complete JS
build. Its page links declared bundle CSS by default. `WWW_BUNDLE_STYLES` selects
published stylesheets, including project styles; every selection must be in
`DIST_FILES`. URLs follow the configured output layout, and Pages deployment needs
the bundle and selected styles inside its root.
Both bundle modes require the `js` module. In `src/html/index.html`, surround
the development scripts and import map to replace with exactly one pair of
markers, each on its own line:

```html
<!-- sdk:bundle -->
<script type="module" src="./lib/js/hello.js"></script>
<!-- sdk:endbundle -->
```

The bundled page replaces the entire block with the selected stylesheet and
script tags. Other scripts remain intact. Missing, repeated or reversed markers
fail before replacing the previous page. Ordinary HTML needs no markers.

`kame --set WWW_BUNDLE_DEBUG=true www-bundle-debug` reserves `index.debug.html`
for an unminified page built from the same source `html/index.html`. It references
`JS_BUNDLE_DEBUG_OUTPUT` and links declared debug CSS by default;
`WWW_BUNDLE_DEBUG_STYLES` selects other declared styles. Enabling this mode adds
the debug page and complete debug bundle group to distribution and archives.
Both bundle modes can be enabled together. With debug mode disabled, an authored
`html/index.debug.html` remains ordinary tidied HTML, and debug bundle files are
not published unless explicitly contributed. Old physical debug files are not
deleted on deselection; Pages' exact-directory check will reject stale members.

JS modules are always distributed. The flags select generated pages; a
configured normal JS bundle is distributed even without a generated page.

Example for `PROJECT=demo` with `js` and `www`, where a bundle imports CSS and
emits an external source map:

```kame
JS_BUNDLE_SIDECARS = ["./dist/www/demo.min.css", "./dist/www/demo.min.js.map"]
JS_BUNDLE_OPTS = ["--sourcemap=external"]
# Optional: also link an authored source/css/site.css contribution.
WWW_BUNDLE_STYLES = ["./dist/www/demo.min.css", "./dist/www/lib/css/site.css"]
```

Check emitted names against the selected Bun version, particularly for
source maps and server sidecars.
