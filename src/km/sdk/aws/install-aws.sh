#!/usr/bin/env bash
# Project-local Linux vendor installer; no sudo, login or credential inspection.
set -euo pipefail
mode=$1 archive=$2 run=$3
case "$(uname -s)/$(uname -m)" in
  Linux/x86_64) arch=x86_64 ;;
  Linux/aarch64) arch=aarch64 ;;
  *) printf 'SDK AWS: managed installation supports Linux x86_64/aarch64; supply AWS_BIN on other hosts\n' >&2; exit 1 ;;
esac
archive=$(realpath -ms -- "$archive")
run=$(realpath -ms -- "$run")
if [[ "$run" == *[[:space:]]* || "$archive" == *[[:space:]]* ]]; then
  printf 'SDK AWS: vendor install paths must not contain whitespace; supply AWS_BIN\n' >&2
  exit 1
fi
prepare=$(dirname -- "$0")/../std/output.kash
directory=
phase=preparation
cleanup() {
  status=$?
  [[ -z "$directory" ]] || rm -rf -- "$directory" || true
  if (( status )); then printf 'SDK AWS: %s failed (status %s); run aws-update explicitly to retry\n' "$phase" "$status" >&2; fi
  exit "$status"
}
trap cleanup EXIT
case "$mode" in
  download)
    kame do run --lang kash "$prepare" -c '(std-prepare-output! args.0)' -- "$archive"
    directory=$(mktemp -d -- "${archive}.XXXXXX")
    phase=download
    curl -fsSL -o "$directory/awscliv2.zip" "https://awscli.amazonaws.com/awscli-exe-linux-$arch.zip"
    [[ -s "$directory/awscliv2.zip" ]] || { printf 'SDK AWS: empty installer archive\n' >&2; exit 1; }
    phase=archive-validation
    unzip -tq "$directory/awscliv2.zip"
    kame do run --lang kash "$prepare" -c '(std-prepare-output! args.0)' -- "$archive"
    mv -fT -- "$directory/awscliv2.zip" "$archive"
    ;;
  install)
    bin=$run/bin
    install=$run/share/aws-cli
    kame do run --lang kash "$prepare" -c '(std-prepare-output! args.0)' -- "$run/tmp/.sdk-install-check"
    kame do run --lang kash "$prepare" -c '(std-prepare-output! args.0)' -- "$bin/.sdk-install-check"
    kame do run --lang kash "$prepare" -c '(std-prepare-output! args.0)' -- "$install/v2/.sdk-install-check"
    for name in aws aws_completer; do
      target=$bin/$name
      if [[ -e "$target" || -L "$target" ]]; then
        [[ -L "$target" && "$(readlink -- "$target")" == "$install/v2/current/bin/$name" ]] || {
          printf 'SDK AWS: refusing to replace an unmanaged CLI path: %s\n' "$target" >&2; exit 1;
        }
      fi
    done
    [[ -f "$archive" && ! -L "$archive" ]] || { printf 'SDK AWS: expected a regular installer archive\n' >&2; exit 1; }
    directory=$(mktemp -d -- "$run/tmp/.sdk-aws.XXXXXX")
    phase=extraction
    unzip -qq "$archive" -d "$directory"
    [[ -f "$directory/aws/install" && -x "$directory/aws/install" && ! -L "$directory/aws/install" && ! -L "$directory/aws" ]] || {
      printf 'SDK AWS: archive did not contain a regular executable installer\n' >&2; exit 1;
    }
    phase=installation
    # ponytail: vendor --update mutates its tree; no transactional rollback guarantee.
    "$directory/aws/install" --update --bin-dir "$bin" --install-dir "$install"
    phase=verification
    for name in aws aws_completer; do
      [[ -L "$bin/$name" && "$(readlink -- "$bin/$name")" == "$install/v2/current/bin/$name" && -x "$bin/$name" ]] || {
        printf 'SDK AWS: installer did not produce the expected executable link\n' >&2; exit 1;
      }
    done
    "$bin/aws" --version
    ;;
  *) printf 'SDK AWS: invalid installer mode\n' >&2; exit 1 ;;
esac
