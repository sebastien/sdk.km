#!/usr/bin/env bash
# Preserve the Bun CLI boundary; publish only a complete explicitly declared group.
set -euo pipefail
mode=$1 dist=$2 count=$3
shift 3
[[ "$mode" == browser || "$mode" == server ]] || { printf 'SDK bundle: invalid mode\n' >&2; exit 1; }
[[ "$count" =~ ^[1-9][0-9]*$ && "$count" -lt "$#" ]] || { printf 'SDK bundle: expected outputs and command argv\n' >&2; exit 1; }
outputs=("${@:1:count}")
shift "$count"
prepare=$(dirname -- "$0")/../std/prepare-output.sh
primary=${outputs[0]}
base=$(dirname -- "$(realpath -ms -- "$primary")")
dist=$(realpath -ms -- "$dist")
relative=()
for output in "${outputs[@]}"; do
  [[ "/$output/" != *'/../'* ]] || { printf 'SDK bundle: parent traversal in output\n' >&2; exit 1; }
  absolute=$(realpath -ms -- "$output")
  [[ "$absolute" == "$dist/"* ]] || { printf 'SDK bundle: outputs must be beneath PATH_DIST\n' >&2; exit 1; }
  [[ "$absolute" == "$base/"* ]] || { printf 'SDK bundle: sidecars must be beneath the primary output directory\n' >&2; exit 1; }
  bash "$prepare" "$output"
  relative+=("${absolute#"$base/"}")
done
workspace=$(mktemp -d -- "${primary}.XXXXXX")
trap 'rm -rf -- "$workspace"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
stage=$workspace/files
mkdir -- "$stage"
printf '%s\0' "${relative[@]}" | sort -z > "$workspace/expected"
sort -zu "$workspace/expected" > "$workspace/unique"
cmp -s "$workspace/expected" "$workspace/unique" || { printf 'SDK bundle: duplicate output paths\n' >&2; exit 1; }
if [[ "$mode" == server ]]; then
  "$@" --outfile "$stage/${relative[0]}"
else
  naming=${relative[0]}
  # Preserve literal custom extensions; .js defaults also name CSS entry sidecars.
  [[ "$naming" != *.js ]] || naming=${naming%.js}'.[ext]'
  "$@" "--outdir=$stage" "--entry-naming=$naming"
fi
find "$stage" -mindepth 1 ! -type d ! -type f -print0 > "$workspace/unsafe"
[[ ! -s "$workspace/unsafe" ]] || { printf 'SDK bundle: emitted links or nonregular files are not publishable\n' >&2; exit 1; }
find "$stage" -type f -print0 | while IFS= read -r -d '' file; do
  printf '%s\0' "${file#"$stage/"}"
done | sort -z > "$workspace/actual"
if ! cmp -s "$workspace/expected" "$workspace/actual"; then
  printf 'SDK bundle: emitted files must exactly match the declared output group\nDeclared:\n' >&2
  printf '  %s\n' "${relative[@]}" >&2
  printf 'Emitted:\n' >&2
  while IFS= read -r -d '' file; do printf '  %s\n' "$file" >&2; done < "$workspace/actual"
  exit 1
fi
[[ "$mode" != server ]] || chmod +x -- "$stage/${relative[0]}"
# Validate the entire destination set again before replacing any prior output.
for output in "${outputs[@]}"; do bash "$prepare" "$output"; done
for index in "${!outputs[@]}"; do
  mv -fT -- "$stage/${relative[$index]}" "${outputs[$index]}"
done
