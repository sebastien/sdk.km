#!/bin/sh
# Runtime validation must not register parent directories as build inputs.
set -eu

fail() {
    printf 'Distribution member must be a regular file beneath %s without symlinks: %s\n' "$root" "$1" >&2
    exit 1
}

root=$1
shift
case "$root" in ./*) ;; *) fail "$root" ;; esac
parent=.
remaining=${root#./}
while :; do
    part=${remaining%%/*}
    case "$part" in ""|.|..) fail "$root" ;; esac
    parent=$parent/$part
    [ ! -L "$parent" ] || fail "$parent"
    case "$remaining" in */*) remaining=${remaining#*/} ;; *) break ;; esac
done
for path do
    case "$path" in ""|/*) fail "$path" ;; esac
    parent=$root
    remaining=$path
    while :; do
        part=${remaining%%/*}
        case "$part" in ""|.|..) fail "$path" ;; esac
        parent=$parent/$part
        [ ! -L "$parent" ] || fail "$path"
        case "$remaining" in
            */*) remaining=${remaining#*/} ;;
            *) break ;;
        esac
    done
    [ -f "$parent" ] || fail "$path"
done
