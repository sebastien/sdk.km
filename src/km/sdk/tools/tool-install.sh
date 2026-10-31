#!/usr/bin/env bash
# Whitelist data is parsed, never evaluated as shell source.
set -euo pipefail
whitelist=$1 run=$2 manager=$3 name=$4
[[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.+-]*$ ]] || { printf 'Invalid tool name\n' >&2; exit 1; }
if [[ "$manager" == auto ]]; then
  if command -v brew >/dev/null; then manager=brew
  elif command -v apt-get >/dev/null; then manager=deb
  elif command -v dnf >/dev/null || command -v yum >/dev/null; then manager=rpm
  else printf 'No supported package manager\n' >&2; exit 1; fi
fi
case "$manager" in brew|deb|rpm) ;; *) printf 'Unknown package manager: %s\n' "$manager" >&2; exit 1 ;; esac
package= alias=
while IFS='=' read -r tool specifications || [[ -n "$tool" ]]; do
  [[ "$tool" == "$name" ]] || continue
  IFS=',' read -ra entries <<< "$specifications"
  for entry in "${entries[@]}"; do
    IFS=: read -r selected candidate binary <<< "$entry"
    if [[ "$selected" == "$manager" ]]; then package=$candidate; alias=$binary; break; fi
  done
  break
done < "$whitelist"
[[ -n "$package" && "$package" != -* ]] || { printf 'No whitelist package for %s/%s\n' "$name" "$manager" >&2; exit 1; }
binary=${alias:-$name}
[[ "$binary" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.+-]*$ ]] || { printf 'Invalid whitelist alias\n' >&2; exit 1; }
if ! command -v "$binary" >/dev/null; then
  case "$manager" in
    brew) brew install "$package" ;;
    deb) sudo apt-get update; sudo apt-get install -y "$package" ;;
    rpm) if command -v dnf >/dev/null; then sudo dnf install -y "$package"; else sudo yum install -y "$package"; fi ;;
  esac
fi
source=$(command -v "$binary") || { printf 'Installed tool is missing: %s\n' "$binary" >&2; exit 1; }
if [[ -n "$alias" && "$alias" != "$name" ]]; then
  bash "$(dirname -- "$0")/../std/link-config.sh" "$source" "$run/bin/$name"
fi
