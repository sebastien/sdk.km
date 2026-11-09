---
name: review-mk
description: Review and update Kame/Kash build-source documentation using sdk.km conventions.
---

# Build-source documentation review

Use after adding or changing SDK settings, helpers, tasks or artifact rules in
`.km`, `Kamefile`, and `.kash` files. The skill name is retained for existing selections; the
current SDK uses Kame, not GNU Make.

## Authority

Read the project's `AGENTS.md` and the SDK's
[conventions and documentation standard](../../../../docs/ref-conventions.md#documentation-standard).
In a consumer project, locate the SDK through `SDK_PATH` rather than assuming it
is the current directory. The standard is authoritative; this skill is a review
workflow, not a second style guide.

Read related specifications as target contracts and references as descriptions
of verified behavior. Report deviations or missing decisions; do not silently
rewrite specified intent to match code.

## Workflow

1. Read the changed source, its callers, relevant reference sections and existing
   checks. Identify the language and execution phase; load the Kame skill before
   changing syntax. Do not run installation, release or deployment tasks merely
   to review their documentation.
2. Check file context and interface contracts: responsibility, argument shapes,
   path origins, output ownership, observable effects and failure limits. Keep
   established `Module`, `Symbol`, `Function`, `Task` and `Artifact` markers.
3. Explain non-obvious data relationships and phases near the implementation,
   especially prerequisite ordering, staging, publication, receipts and cleanup.
   Do not claim rollback, atomicity or concurrency safety beyond the evidence.
4. Keep public `?=` settings documented and public tasks represented in `HELP`.
   Do not introduce GNU Make's `.PHONY`, `define` or inline `##` help conventions
   into Kame. Avoid line-by-line narration, duplicated defaults and empty sections.
5. Update affected references, check local links, and syntax-check comment changes
   with the installed Kame's `do parse --lang LANG --check FILE`. Inspect formatter
   output before applying it; consult `KAME_SURPRISES.md` for known limitations.
   Report checks and remaining gaps accurately; do not add tests unless requested.

## Source examples

- [Bundle publication](../../../../src/km/sdk/js/bundle.kash): ordered output
  groups, private staging, exact membership and per-file publication limits.
- [Output preparation](../../../../src/km/sdk/std/output.kash): path origins,
  ancestry checks and the boundary between validation and ownership.
- [Shared process helpers](../../../../src/km/sdk/std/process.kash): tool
  snapshots, archive framing and preservation of consumer-owned configuration.
