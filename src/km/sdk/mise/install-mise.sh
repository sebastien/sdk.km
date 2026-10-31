#!/usr/bin/env bash
# Keep a good managed binary intact when the upstream installer/download fails.
set -euo pipefail
output=$1 version=$2
prepare=$(dirname -- "$0")/../std/prepare-output.sh
bash "$prepare" "$output"
directory=$(mktemp -d -- "${output}.XXXXXX")
trap 'rm -f -- "$directory/mise"; rmdir -- "$directory"' EXIT
candidate=$(realpath -- "$directory")/mise
curl -fsSL https://mise.run | MISE_VERSION="$version" MISE_INSTALL_PATH="$candidate" sh
if [[ ! -f "$candidate" || ! -x "$candidate" || -L "$candidate" ]]; then
  printf 'SDK mise installer did not produce a regular executable\n' >&2
  exit 1
fi
bash "$prepare" "$output"
mv -fT -- "$candidate" "$output"
