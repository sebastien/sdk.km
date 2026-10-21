#!/usr/bin/env bash
# Compatibility entry point; install beside sdk-symbols, not the old shell loader.
set -euo pipefail

# Legacy CTAGS is now one executable path, never serialized shell arguments.
if [[ -n ${CTAGS+x} && -z ${SDK_CTAGS+x} ]]; then
	export SDK_CTAGS=$CTAGS
fi
exec "$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")/sdk-symbols" "$@"

# EOF
