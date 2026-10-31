#!/usr/bin/env bash
# GNU tar plus deterministic compressor headers; publish only after success.
set -euo pipefail
root=$1 output=$2 format=$3 level=$4
shift 4
[[ $# -gt 0 ]] || { printf 'SDK refuses an empty archive\n' >&2; exit 1; }
case "$format:$level" in
  gz:[1-9]) compressor=(gzip -n "-$level") ;;
  bz2:[1-9]) compressor=(bzip2 "-$level") ;;
  xz:[0-9]) compressor=(xz --threads=1 "-$level") ;;
  *) printf 'Unsupported archive format or compression level\n' >&2; exit 1 ;;
esac
bash "$(dirname -- "$0")/prepare-output.sh" "$output"
temporary=$(mktemp -- "${output}.XXXXXX")
trap 'rm -f -- "$temporary"' EXIT
unset GZIP BZIP BZIP2 XZ_DEFAULTS XZ_OPT
export LC_ALL=C
printf '%s\0' "$@" | sort -z | tar -C "$root" --null --verbatim-files-from \
  --no-recursion --format=gnu --mtime=@0 --owner=0 --group=0 --numeric-owner \
  -cf - -T - | "${compressor[@]}" > "$temporary"
mv -fT -- "$temporary" "$output"
