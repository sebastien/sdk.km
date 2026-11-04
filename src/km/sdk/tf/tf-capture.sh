#!/bin/sh
# Run a workspace select. On failure, print the SDK diagnostic and keep the child status.
ws=$1
root=$2
shift 2
dir=$(mktemp -d)
"$@" >"$dir/out" 2>"$dir/err"
status=$?
cat "$dir/out" >&2
cat "$dir/err" >&2
rm -rf -- "$dir"
if [ "$status" -ne 0 ]; then
  printf 'SDK Terraform: cannot select workspace %s in %s; review backend/authentication and run kame tf-init workspace=%s explicitly\n' "$ws" "$root" "$ws" >&2
  exit "$status"
fi
exit 0
