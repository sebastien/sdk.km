#!/usr/bin/env bash
# Typed CLI orchestration only: no log parsing, swallowed status, login or retry.
set -euo pipefail
workspace=$1 root=$2 mode=$3 log=$4 count=$5
shift 5
[[ "$count" =~ ^[0-9]+$ && "$count" -le "$#" ]] || { printf 'SDK Terraform: expected command argv\n' >&2; exit 1; }
arguments=("${@:1:count}")
shift "$count"
if [[ "$mode" == shell ]]; then
  [[ "$count" -gt 0 && "$#" == 0 ]] || { printf 'SDK Terraform: expected shell argv\n' >&2; exit 1; }
  cd -- "$root"
  exec "${arguments[@]}"
fi
(( $# )) || { printf 'SDK Terraform: missing Terraform command\n' >&2; exit 1; }
execute() {
  phase=$1
  shift
  if [[ -n "$log" ]]; then
    python3 "$(dirname -- "$0")/tf-log.py" "$log" "$phase" "$@"
  else
    "$@"
  fi
}
case "$mode" in
  init)
    execute init "$@" "${arguments[@]}"
    execute select "$@" workspace select -or-create "$workspace"
    ;;
  run|select)
    if execute select "$@" workspace select "$workspace" >&2; then
      [[ "$mode" == select ]] || execute operation "$@" "${arguments[@]}"
    else
      status=$?
      printf 'SDK Terraform: cannot select workspace %s in %s; review backend/authentication and run kame tf-init workspace=%s explicitly\n' "$workspace" "$root" "$workspace" >&2
      exit "$status"
    fi
    ;;
  *) printf 'SDK Terraform: invalid operation mode\n' >&2; exit 1 ;;
esac
