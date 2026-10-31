#!/usr/bin/env bash
# Reconcile only exact links recorded as created by this SDK in this project.
set -euo pipefail
umask 077
manifest=$1
shift
root=$(pwd -P; printf .)
root=${root%$'\n.'}
marker='# sdk.km owned links v1'
declare -A wanted=() owned=() managed=()
destinations=() previous=() created=()

fail() { printf 'SDK link reconciliation: %s\n' "$1" >&2; exit 1; }

guard() {
  [[ "$1" =~ ^\.(opencode|agents)/skills/[A-Za-z0-9][A-Za-z0-9_.-]*$ || "$1" =~ ^\.opencode/(agents|rules)/[A-Za-z0-9][A-Za-z0-9_.-]*\.md$ ]] || fail 'invalid managed destination'
  local parent
  parent=$(dirname -- "$1")
  while [[ "$parent" != . ]]; do
    [[ ! -L "$parent" ]] || fail "preserving symlinked parent: $parent"
    parent=$(dirname -- "$parent")
  done
}

[[ "$root" == /* && "$root" != *$'\t'* && "$root" != *$'\n'* && "$root" != *$'\r'* ]] || fail 'project path contains unsupported framing characters'
(( $# % 2 == 0 )) || fail 'expected destination/source pairs'
while (( $# )); do
  destination=$1
  [[ "$2" != *$'\t'* && "$2" != *$'\n'* && "$2" != *$'\r'* ]] || fail 'source path contains unsupported framing characters'
  source=$(realpath -e -- "$2")
  shift 2
  guard "$destination"
  [[ "$source" != *$'\t'* && "$source" != *$'\n'* ]] || fail 'source path contains unsupported framing characters'
  if [[ -n ${wanted[$destination]+present} ]]; then
    [[ ${wanted[$destination]} == "$source" ]] || fail "conflicting selections: $destination"
  else
    destinations+=("$destination")
    wanted[$destination]=$source
  fi
done

bash "$(dirname -- "$0")/../std/prepare-output.sh" "$manifest"
if [[ -e "$manifest" ]]; then
  {
    IFS= read -r header || fail 'invalid ownership manifest'
    [[ "$header" == "$marker" ]] || fail 'preserving an unmanaged manifest file'
    IFS= read -r project || fail 'invalid ownership manifest'
    [[ "$project" == "$root" ]] || fail 'manifest belongs to a different project path; review it manually'
    while IFS=$'\t' read -r destination source; do
      guard "$destination"
      [[ "$source" == /* && "$source" != *$'\t'* && "$source" != *$'\r'* ]] || fail 'invalid ownership record'
      [[ -z ${owned[$destination]+present} ]] || fail 'duplicate ownership record'
      owned[$destination]=$source
      previous+=("$destination")
    done
  } < "$manifest"
fi

# Validate the complete selection before creating any links.
for destination in "${destinations[@]}"; do
  if [[ -L "$destination" ]]; then
    [[ $(realpath -m -- "$destination") == "${wanted[$destination]}" ]] || fail "preserving conflicting link: $destination"
  elif [[ -e "$destination" ]]; then
    fail "preserving consumer-owned path: $destination"
  fi
done

temporary=$(mktemp -- "${manifest}.XXXXXX")
published=0
cleanup() {
  rm -f -- "$temporary"
  if (( ! published )); then
    for destination in "${created[@]}"; do
      if [[ -L "$destination" && $(readlink -- "$destination") == "${wanted[$destination]}" ]]; then
        unlink -- "$destination"
      fi
    done
  fi
}
trap cleanup EXIT

for destination in "${destinations[@]}"; do
  guard "$destination"
  if [[ ! -e "$destination" && ! -L "$destination" ]]; then
    mkdir -p -- "$(dirname -- "$destination")"
    ln -sT -- "${wanted[$destination]}" "$destination"
    created+=("$destination")
    managed[$destination]=${wanted[$destination]}
  elif [[ -n ${owned[$destination]+present} && -L "$destination" && $(readlink -- "$destination") == "${owned[$destination]}" ]]; then
    managed[$destination]=${owned[$destination]}
  fi
done

for destination in "${previous[@]}"; do
  [[ -z ${wanted[$destination]+present} ]] || continue
  guard "$destination"
  if [[ -L "$destination" && $(readlink -- "$destination") == "${owned[$destination]}" ]]; then
    unlink -- "$destination"
  fi
done

{
  printf '%s\n%s\n' "$marker" "$root"
  for destination in "${destinations[@]}"; do
    [[ -z ${managed[$destination]+present} ]] || printf '%s\t%s\n' "$destination" "${managed[$destination]}"
  done
} > "$temporary"
mv -fT -- "$temporary" "$manifest"
published=1
