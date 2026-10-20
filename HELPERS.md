# Standalone deliverable dispositions

These are public deliverables, independently of the module graph. They are not
currently installed by sdk.km and **none is silently retired**. A source review
found no helper-name references in the old repository's Markdown documentation;
that is not evidence that external consumers do not use them.

| Deliverable in sdk.mk | Disposition / required migration work |
| --- | --- |
| `bin/sdk-meta` | Deferred adaptation: depends on the old shell loader/log library and Makefile license inference. Preserve metadata/license behavior before providing a standalone `bin/sdk-meta`. |
| `bin/sdk-symbols` | Deferred validation: Node/usage/mise/ctags command boundary must be packaged explicitly; retain its public symbol-row format if shipped. |
| `bin/sdk-symbols.sh` | Deferred adaptation: sources `src/sh/lib.sh`, serializes its ctags prefix and suppresses ctags failure. Not a validated drop-in replacement. |
| `bin/sdk-typecheck` | Deferred adaptation: old checkout-relative root assumptions, shell loader and failure handling need correction. Project-wide checking is available as `js-typecheck`; per-file compatibility is not claimed. |
| `bin/sdk-font-anonymize` | Deferred standalone validation: Python standard-library implementation appears independent of sdk.mk; file-renaming/CSS behavior still needs disposable font fixtures before shipping. |
| `bin/sdk-font-web` | Deferred standalone validation: preserve Python/FontForge prerequisites and output/CSS contract; no implicit FontForge installation. |
| `bin/sdk-collate` | Deferred standalone validation: Python data/XML/CSV behavior and configuration paths require representative input/output fixtures. |
| `src/sh/lib.sh` | Deferred public loader compatibility; do not copy it without its selected library dependencies. |
| `src/sh/lib-colors.sh`, `lib-log.sh`, `lib-testing.sh` | Deferred shell API compatibility; not replaced merely by SDK recipe logging or std shell-test execution. |
| `src/sh/std.prompt.sh` | Deferred prompt behavior. The old std shell recipe references it; the new `shell` explicitly uses ordinary Bash plus runtime/dependency paths. No prompt parity is claimed. |
| `src/sh/install.sh` | Deferred installer/support API review; not invoked as a hidden compatibility fallback. |

The installed `etc/` inventory was compared using
`diff -qr ../sdk.mk/etc etc`: all current editor/tool defaults, agents and skills
are byte-identical. Selection is explicit; no recursive copy of arbitrary SDK data
is performed. There is no runtime lookup into a sibling sdk.mk checkout.

Consumers needing a deferred helper should retain an explicitly installed legacy
helper **and all its dependencies**, or contribute a reviewed adaptation with
fixtures. Do not infer that copying one executable makes it standalone.
