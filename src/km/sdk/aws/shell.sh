#!/usr/bin/env bash
# aws-shell and aws-sso-auth enter here after applying AWS_ENV. Keep the
# selected SSO profile authoritative and leave the static provider chain alone.
set -euo pipefail
mode=$1
shift
if [[ "$mode" == sso ]]; then
  unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
  unset AWS_DEFAULT_PROFILE
fi
exec bash "$(dirname -- "$0")/../std/env.sh" "$@"
