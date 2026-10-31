#!/usr/bin/env bash
# The vendor credential chain remains in charge; never parse a credential cache.
set -euo pipefail
mode=$1
shift
if [[ "$mode" == sso ]]; then
  unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
fi
exec bash "$(dirname -- "$0")/../std/with-env.sh" "$@"
