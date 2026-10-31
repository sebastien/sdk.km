#!/usr/bin/env bash
# The vendor owns manifest parsing and checkout behavior. Require its safe protocol.
set -euo pipefail
binary=$1 manifest=$2
if [[ -z "$manifest" || ! -f "$manifest" ]]; then
  printf 'SDK git-deps requires a manifest: set GITDEPS_FILE or create .gitdeps/.jjdeps\n' >&2
  exit 1
fi
# Legacy checkout parses --help as a path filter. Give that probe no dependencies.
if ! help=$(GIT_DEPS_FILE=/dev/null GIT_DEPS_SOURCE=file "$binary" checkout --help); then
  printf 'SDK cannot verify git-deps checkout --missing support; supply GITDEPS_BIN or update TOOL_GITDEPS_COMMIT\n' >&2
  exit 1
fi
if [[ "$help" != *--missing* ]]; then
  printf 'SDK requires git-deps checkout --missing; supply GITDEPS_BIN or update TOOL_GITDEPS_COMMIT (no unsafe fallback)\n' >&2
  exit 1
fi
GIT_DEPS_FILE="$manifest" GIT_DEPS_SOURCE=file "$binary" checkout --missing
