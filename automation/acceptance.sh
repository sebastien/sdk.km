#!/usr/bin/env bash
# Disposable consumer acceptance checks, not live vendor integration or unit tests.
set -euo pipefail
sdk=$(realpath -- "$(dirname -- "$0")/..")
real_git=$(type -P git)
work=$(mktemp -d /tmp/opencode/sdk-acceptance.XXXXXX)
trap 'status=$?; if (( status )); then printf "Fixture retained: %s\n" "$work" >&2; else rm -rf -- "$work"; fi' EXIT
export FAKE_LOG=$work/commands FAKE_BIN=$work/fake-bin
mkdir -p "$FAKE_BIN"
cat > "$FAKE_BIN/vendor" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
name=${0##*/}
if [[ "$name" == bun && ${1:-} == --version ]]; then
  [[ -z ${REQUIRE_RUNTIME_MARKER:-} || -f "$REQUIRE_RUNTIME_MARKER" ]] || exit 24
  printf '%s\n' "${FAKE_BUN_VERSION:-fixture-v1}"
  exit 0
fi
if [[ "$name" == tidy || "$name" == tidy-v1 || "$name" == tidy-v2 ]] && [[ ${1:-} == -version ]]; then
  printf '%s\n' "HTML Tidy $name"
  exit 0
fi
if [[ "$name" == xsltproc || "$name" == xsltproc-v1 || "$name" == xsltproc-v2 ]] && [[ ${1:-} == --version ]]; then
  printf '%s\n' "$name"
  exit 0
fi
printf -v arguments ' <%s>' "$@"
printf '%s%s\n' "$name" "$arguments" >> "$FAKE_LOG"
if [[ "$name" == bun || "$name" == uv || "$name" == tidy || "$name" == xsltproc ]]; then
  [[ -z ${REQUIRE_RUNTIME_MARKER:-} || -f "$REQUIRE_RUNTIME_MARKER" ]] || exit 24
fi
case "$name" in
  uv)
    [[ ${FAIL_PY_PREP:-} != "${1:-}" ]] || exit 22
    [[ ${FAIL_GATE:-} != check || "$*" != *'ruff check'* ]] || exit 12
    [[ ${FAIL_GATE:-} != test || "$*" != *pytest* ]] || exit 13
    printf 'pythonpath <%s>\n' "${PYTHONPATH:-}" >> "$FAKE_LOG"
    ;;
  bun)
    [[ ${FAIL_NODE_PREP:-0} == 0 || ${1:-} != add ]] || exit 23
    if [[ ${1:-} == add ]]; then
      [[ -z ${REQUIRE_NODE_MARKER:-} ]] || touch "$REQUIRE_NODE_MARKER"
      if [[ -n ${FAKE_BUN_PREP_FILES:-} ]]; then
        for file in package.json bun.lock tsconfig.json tsconfig.base.json jsconfig.json squint.edn; do
          if [[ -f "$FAKE_BUN_PREP_FILES/$file" ]]; then
            cp --preserve=timestamps -- "$FAKE_BUN_PREP_FILES/$file" "$file"
          else
            rm -f -- "$file"
          fi
        done
      fi
    else
      [[ -z ${REQUIRE_NODE_MARKER:-} || -f "$REQUIRE_NODE_MARKER" ]] || exit 25
      if [[ -n ${FAKE_BUN_PREP_FILES:-} ]]; then
        for file in package.json bun.lock tsconfig.json tsconfig.base.json jsconfig.json squint.edn; do
          if [[ -f "$FAKE_BUN_PREP_FILES/$file" ]]; then cmp -s -- "$FAKE_BUN_PREP_FILES/$file" "$file" || exit 48
          else [[ ! -e "$file" ]] || exit 48; fi
        done
      fi
    fi
    [[ ${FAIL_GATE:-} != dist ]] || exit 14
    if [[ ${1:-} == x && ${2:-} == tsc ]]; then
      printf 'Select the typescript package explicitly\n' >&2
      exit 49
    fi
    if [[ ${1:-} == x && ${2:-} == --package && ${3:-} == typescript && ${4:-} == tsc ]]; then
      [[ $# == 5 && "$5" == --noEmit && -f tsconfig.json ]] || exit 50
      printf 'tsc-context <%s>\n' "${SDK_TSC_CONTEXT:-unset}" >> "$FAKE_LOG"
      exit "${FAKE_TSC_STATUS:-0}"
    fi
    if [[ ${1:-} == x && ${2:-} == @biomejs/biome ]]; then
      [[ ${FAIL_BIOME:-0} == 0 ]] || exit 43
    fi
    if [[ ${1:-} == x && ${2:-} == --package && ${3:-} == squint-cljs && ${4:-} == squint ]]; then
      output= extension=mjs source= paths=
      while (( $# )); do
        case "$1" in
          --output-dir) output=$2; shift ;;
          --extension) extension=${2#.}; shift ;;
          --paths) paths=$2; shift ;;
          *.cljs) source=$1 ;;
        esac
        shift
      done
      [[ "$source" == "$paths"/* ]] || exit 51
      relative=${source#"$paths"/}
      target=$output/${relative%.cljs}.$extension
      mkdir -p "$(dirname "$target")"
      printf '// compiled\n' > "$target"
    else
      output= directory= entry= sourcemap= asset_naming=
      for argument do
        case "$argument" in
          --outdir=*) directory=${argument#*=} ;;
          --entry-naming=*) entry=${argument#*=} ;;
          --sourcemap=external|--sourcemap=linked) sourcemap=1 ;;
          --asset-naming=*) asset_naming=${argument#*=} ;;
        esac
        if [[ ${previous:-} == --outfile ]]; then output=$argument; fi
        previous=$argument
      done
      if [[ -n "$output" ]]; then
        mkdir -p "$(dirname "$output")"
        printf '#!/bin/sh\nexit 0\n' > "$output"
        [[ -z "$sourcemap" ]] || printf '{}\n' > "$output.map"
      elif [[ -n "$directory" ]]; then
        mkdir -p "$directory"
        entry=${entry//\[ext\]/js}
        printf '// %s\n' "${FAKE_BUN_CONTENT:-bundled}" > "$directory/$entry"
        if [[ ${FAKE_BUN_CSS:-0} == 1 && ${FAKE_BUN_OMIT_CSS:-0} == 0 ]]; then printf 'body {}\n' > "$directory/${entry%.*}.css"; fi
        [[ -z "$sourcemap" ]] || printf '{}\n' > "$directory/$entry.map"
        if [[ ${FAKE_BUN_ASSET:-0} == 1 ]]; then
          asset=${asset_naming:-logo-abcd.svg}
          asset=${asset//\[name\]/logo} asset=${asset//\[ext\]/svg} asset=${asset//\[hash\]/abcd}
          mkdir -p "$(dirname "$directory/$asset")"
          printf '<svg/>\n' > "$directory/$asset"
        fi
      else printf '// module\n'; fi
      if [[ -n "$output" || -n "$directory" ]]; then
        emitted=${directory:-$(dirname "$output")}
        [[ ${FAKE_BUN_EXTRA:-0} == 0 ]] || printf 'undeclared\n' > "$emitted/undeclared.js"
        [[ ${FAKE_BUN_LINK:-0} == 0 ]] || ln -s /dev/null "$emitted/unsafe-link"
        [[ ${FAIL_BUN_AFTER_EMIT:-0} == 0 ]] || exit 33
      fi
    fi
    ;;
  tidy|tidy-v1|tidy-v2)
    output= source=
    while (( $# )); do
      case "$1" in -o) output=$2; shift ;; *.html) source=$1 ;; esac
      shift
    done
    cp -- "$source" "$output"
    exit "${TIDY_STATUS:-0}"
    ;;
  xsltproc|xsltproc-v1|xsltproc-v2) printf '<html>XML</html>\n' ;;
  terraform|custom-terraform)
    [[ ${FAIL_TF:-0} == 0 ]] || exit 15
    root=.
    while (( $# )) && [[ "$1" == -* ]]; do
      case "$1" in -chdir=*) root=${1#*=} ;; esac
      shift
    done
    operation=${1:-}; shift || true
    if [[ ${SDK_TF_CONTEXT:-} == fixture ]]; then
      printf 'tf-context <%s> <%s> <%s> <%s> <%s>\n' "${TF_WORKSPACE:-unset}" "${AWS_PROFILE:-unset}" "${AWS_REGION:-unset}" "${AWS_ENDPOINT_URL:-unset}" "${TF_VAR_mode:-unset}" >> "$FAKE_LOG"
      [[ -z ${TF_WORKSPACE+x} ]] || exit 34
      if [[ "$operation" != init && "$operation" != version && "$operation" != fmt && -n ${TF_EXPECT_SOURCE:-} ]]; then
        [[ $(head -n 1 "$root/main.tf") == "$TF_EXPECT_SOURCE" ]] || exit 35
      fi
    fi
    if [[ ${FAIL_TF_OP:-} == "$operation" ]]; then printf 'fake partial output\n'; exit 36; fi
    case "$operation" in
      init) mkdir -p "$root/.terraform"; : > "$root/.terraform/sdk-initialized" ;;
      workspace)
        [[ ${FAIL_TF_SELECT:-0} == 0 ]] || exit 37
        if [[ ${TF_REQUIRE_INIT:-0} == 1 && ! -f "$root/.terraform/sdk-initialized" ]]; then exit 38; fi
        if [[ ${1:-} == select ]]; then
          workspace=${!#}
          if [[ "$*" == *'-or-create'* ]]; then
            mkdir -p "$root/.terraform/sdk-workspaces"; : > "$root/.terraform/sdk-workspaces/$workspace"
          elif [[ ${TF_REQUIRE_INIT:-0} == 1 && ! -f "$root/.terraform/sdk-workspaces/$workspace" ]]; then exit 39; fi
          mkdir -p "$root/.terraform"
          printf '%s\n' "$workspace" > "$root/.terraform/environment"
          printf 'Selected workspace "%s".\n' "$workspace"
        fi
        ;;
      providers|output)
        if [[ -n ${FAKE_TF_JSON:-} ]]; then cat -- "$FAKE_TF_JSON"
        elif [[ "$operation" == providers ]]; then printf '{"format_version":"1.0","provider_schemas":{}}\n'
        else printf '{}\n'; fi
        ;;
      plan)
        if [[ ${FAKE_TF_MESSAGES:-0} == 1 ]]; then
          printf 'fake operation stdout\n'
          printf 'fake operation stderr\n' >&2
        fi
        ;;
      version) printf 'Terraform vfixture\n' ;;
    esac
    ;;
  git-deps)
    printf 'gitdeps-context <%s> <%s>\n' "${GIT_DEPS_FILE:-unset}" "${GIT_DEPS_SOURCE:-unset}" >> "$FAKE_LOG"
    if [[ "$*" == 'checkout --help' ]]; then
      [[ ${FAIL_GITDEPS_HELP:-0} == 0 ]] || exit 28
      if [[ ${LEGACY_GITDEPS:-0} == 1 ]]; then printf 'checkout [PATH]\n'
      else printf 'checkout --missing [PATH...]\n'; fi
      exit 0
    fi
    [[ "$*" == 'checkout --missing' && ${GIT_DEPS_SOURCE:-} == file ]] || exit 29
    [[ ${FAIL_GITDEPS:-0} == 0 ]] || exit 30
    while read -r destination repository branch revision; do
      [[ -z "$destination" || "$destination" == \#* ]] && continue
      [[ -e "$destination" || -L "$destination" ]] && continue
      package=${destination##*/}
      mkdir -p "$destination/src/py/$package"
      printf 'value = 3\n' > "$destination/src/py/$package/__init__.py"
      printf 'gitdeps-clone <%s>\n' "$destination" >> "$FAKE_LOG"
    done < "$GIT_DEPS_FILE"
    ;;
  git)
    case "$1" in
      rev-parse) printf '%040d\n' 1 ;;
      status) [[ ${DIRTY:-0} == 0 ]] || printf ' M unrelated\n' ;;
      remote) printf 'fake://origin\n' ;;
      clone)
        destination=${!#}
        mkdir -p "$destination/.git" "$destination/src/py/pkg"
        printf 'value = 3\n' > "$destination/src/py/pkg/__init__.py"
        if [[ ${FAKE_GITHUB_SKILL:-0} == 1 ]]; then
          mkdir -p "$destination/docs/skills/fetched"
          printf -- '---\nname: fetched\ndescription: fake cloned skill\n---\n' > "$destination/docs/skills/fetched/SKILL.md"
        fi
        ;;
      -C)
        case "$3" in
          remote) printf '%s\n' "${FAKE_GITHUB_REMOTE:-https://example.invalid/owner/pkg.git}" ;;
          rev-parse)
            if [[ ${4:-} == --show-toplevel ]]; then realpath -- "$2"
            else printf '%s\n' "${FAKE_GITHUB_REVISION:-fixture-revision}"; fi
            ;;
        esac
        ;;
    esac
    ;;
  rsync) printf 'published\n' >> "$FAKE_LOG" ;;
  aws)
    if [[ "$*" == 'configure list-profiles' ]]; then printf 'Admin-123\n'; fi
    if [[ "$*" == --version ]]; then
      [[ ${FAIL_AWS_VERSION:-0} == 0 ]] || exit 45
      printf 'aws-cli/fixture\n'
    fi
    ;;
  uname)
    case "${1:-}" in -m) printf '%s\n' "${FAKE_UNAME_ARCH:-x86_64}" ;; *) printf '%s\n' "${FAKE_UNAME_OS:-Linux}" ;; esac
    ;;
  unzip)
    if [[ ${1:-} == -tq ]]; then [[ ${FAIL_AWS_ZIP:-0} == 0 ]] || exit 42; exit 0; fi
    [[ ${FAIL_AWS_EXTRACT:-0} == 0 ]] || exit 43
    destination=
    while (( $# )); do
      if [[ "$1" == -d ]]; then destination=$2; shift; fi
      shift
    done
    [[ -n "$destination" ]]
    mkdir -p "$destination/aws"
    [[ ${FAKE_AWS_INSTALLER:-ok} != missing ]] || exit 0
    if [[ ${FAKE_AWS_INSTALLER:-ok} == symlink ]]; then ln -s "$FAKE_BIN/vendor" "$destination/aws/install"; exit 0; fi
    cat > "$destination/aws/install" <<'AWS_INSTALL'
#!/usr/bin/env bash
set -euo pipefail
printf -v arguments ' <%s>' "$@"
printf 'aws-installer%s\n' "$arguments" >> "$FAKE_LOG"
[[ ${FAIL_AWS_INSTALL:-0} == 0 ]] || exit 44
bin= install=
while (( $# )); do
  case "$1" in --bin-dir) bin=$2; shift ;; --install-dir) install=$2; shift ;; esac
  shift
done
[[ -n "$bin" && -n "$install" ]]
[[ ${FAKE_AWS_INSTALLER:-ok} != empty ]] || exit 0
version=${AWS_FAKE_VERSION:-fixture-v1}
mkdir -p "$bin" "$install/v2/$version/bin"
cp "$FAKE_BIN/vendor" "$install/v2/$version/bin/aws"
cp "$FAKE_BIN/vendor" "$install/v2/$version/bin/aws_completer"
chmod +x "$install/v2/$version/bin/"*
ln -sfn "$version" "$install/v2/current"
for name in aws aws_completer; do ln -sfn "$install/v2/current/bin/$name" "$bin/$name"; done
AWS_INSTALL
    [[ ${FAKE_AWS_INSTALLER:-ok} == nonexecutable ]] || chmod +x "$destination/aws/install"
    ;;
  wrangler) [[ ${FAIL_WRANGLER:-0} == 0 ]] || exit 18 ;;
  mise)
    printf 'mise-env <%s>\n' "${MISE_ENV:-unset}" >> "$FAKE_LOG"
    if [[ ${1:-} == install ]]; then
      [[ ${FAIL_MISE_PREP:-0} == 0 ]] || exit 26
      [[ -z ${REQUIRE_RUNTIME_MARKER:-} ]] || touch "$REQUIRE_RUNTIME_MARKER"
    fi
    [[ ${1:-} != trust || ${FAIL_MISE_TRUST:-0} == 0 ]] || exit 31
    if [[ ${1:-} == x ]]; then
      [[ -z ${FAKE_MISE_TF_WORKSPACE:-} ]] || export TF_WORKSPACE=$FAKE_MISE_TF_WORKSPACE
      shift 2; exec "$@"
    fi
    ;;
  shellcheck|custom-shellcheck|shfmt)
    [[ -z ${REQUIRE_PREP_MARKER:-} || -f "$REQUIRE_PREP_MARKER" ]] || exit 20
    [[ ${FAIL_SHELL_TOOL:-} != "$name" ]] || exit 21
    ;;
  brew)
    printf '#!/bin/sh\nexit 0\n' > "$FAKE_BIN/fake-real-tool"
    chmod +x "$FAKE_BIN/fake-real-tool"
    ;;
  curl)
    [[ ${FAIL_TOOL_DOWNLOAD:-0} == 0 ]] || exit 27
    url=${!#}
    output=
    while (( $# )); do
      if [[ "$1" == -o ]]; then output=$2; shift; fi
      shift
    done
    if [[ "$url" == https://awscli.amazonaws.com/* ]]; then
      case "${FAKE_AWS_DOWNLOAD:-ok}" in
        partial) printf 'partial archive\n' > "$output"; exit 41 ;;
        empty) : > "$output"; exit 0 ;;
      esac
    fi
    if [[ -z "$output" ]]; then
      # The managed mise installer is an explicit, harmless fake too.
      cat <<'INSTALL'
#!/bin/sh
printf 'mise-installer <%s> <%s>\n' "$MISE_VERSION" "$MISE_INSTALL_PATH" >> "$FAKE_LOG"
case "${FAKE_MISE_INSTALL:-ok}" in
  fail) printf 'partial\n' > "$MISE_INSTALL_PATH"; exit 32 ;;
  empty) exit 0 ;;
  nonexecutable) printf 'not executable\n' > "$MISE_INSTALL_PATH"; exit 0 ;;
  symlink) ln -s "$FAKE_BIN/vendor" "$MISE_INSTALL_PATH"; exit 0 ;;
esac
cp "$FAKE_BIN/vendor" "$MISE_INSTALL_PATH"
chmod +x "$MISE_INSTALL_PATH"
INSTALL
      exit 0
    fi
    if [[ "$url" == */git-deps.sh ]]; then cp "$FAKE_BIN/vendor" "$output"
    else printf '#!/bin/sh\nexit 0\n' > "$output"; fi
    ;;
esac
SH
chmod +x "$FAKE_BIN/vendor"
for name in uv bun tidy tidy-v1 tidy-v2 xsltproc xsltproc-v1 xsltproc-v2 terraform custom-terraform git-deps git rsync brew curl aws wrangler mise opencode shellcheck custom-shellcheck shfmt; do ln -s vendor "$FAKE_BIN/$name"; done
export PATH="$FAKE_BIN:$PATH"
consumer=$work/consumer
mkdir -p "$consumer/source" "$consumer/spec" "$consumer/vendor/dependency/src/py/dependency"
ln -s "$sdk" "$consumer/sdk"
cd "$consumer"
cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["py" "js" "cljs" "www" "appdeploy"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_TESTS = ./spec
PATH_DEPS = ./vendor
PATH_BUILD = ./out/build
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
APPDEPLOY_SCRIPTS = ["launch"]
PROJECT = "sample"
SECRETS_BIN = ./fake-secrets
SECRETS_EXPORTS = [SDK_SECRET: "fake key;not-code"]
(include ./sdk/src/km/sdk.kmk)
KM
mkdir -p source/{py/project,js/library,ts/library,cljs/nested,html,css,xml,xslt,json,data,static,sh}
printf 'value = 1\n' > source/py/project/__init__.py
printf 'value = 2\n' > vendor/dependency/src/py/dependency/__init__.py
printf 'export const value = 1;\n' > source/js/library/a.js
printf 'export const value: number = 1;\n' > source/ts/library/a.ts
printf '(ns nested.a)\n' > source/cljs/nested/a.cljs
printf '<html><head></head><body>hello</body></html>\n' > source/html/index.html
printf 'body {}\n' > source/css/site.css
printf 'export default {};\n' > source/css/theme.js
printf '{}\n' > source/json/config.json
printf 'data\n' > source/data/a.txt
printf 'static\n' > source/static/a.txt
printf '<page/>\n' > source/xml/page.xml
printf '<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"/>\n' > source/xslt/page.xslt
printf '#!/bin/sh\nexit 0\n' > source/sh/launch.sh
chmod 755 source/sh/launch.sh
printf 'def test_sample(): pass\n' > spec/sample.test.py
printf '#!/bin/bash\npython3 -c "import project, dependency; assert project.value + dependency.value == 3"\n' > spec/imports.test.sh
: > "$FAKE_LOG"
kame -j 4 build dist run test > "$work/build.log" 2>&1 || { cat "$work/build.log"; exit 1; }
for file in out/dist/lib/py/project/__init__.py out/dist/lib/py/dependency/__init__.py out/dist/lib/js/library/a.js out/dist/lib/ts/library/a.js out/build/lib/cljs/nested/a.mjs out/dist/www/index.html out/dist/www/xml/page.html out/dist/www/lib/css/compiled/theme.css out/dist/www/lib/json/config.json out/dist/www/data/a.txt out/dist/www/static/a.txt out/run/www/html/index.html out/run/www/xslt/page.xslt out/run/www/ts/library/a.js out/dist/launch.sh; do
  [[ -s "$file" ]] || { printf 'Missing artifact: %s\n' "$file"; exit 1; }
done
[[ -x out/dist/launch.sh ]]
grep -q "pythonpath <$consumer/source/py" "$FAKE_LOG" || grep -q "$consumer/source/py" "$FAKE_LOG"
first=$(grep -c '^bun' "$FAKE_LOG")
kame -j 4 build dist > "$work/repeat.log" 2>&1 || { cat "$work/repeat.log"; exit 1; }
[[ $(grep -c '^bun' "$FAKE_LOG") == "$first" ]]
rm out/build/lib/cljs/nested/a.mjs
kame build > "$work/missing.log" 2>&1 || { cat "$work/missing.log"; exit 1; }
[[ -s out/build/lib/cljs/nested/a.mjs ]]
printf 'stale\n' > out/dist/stale.txt
kame dist-archive > "$work/archive.log" 2>&1 || { cat "$work/archive.log"; exit 1; }
tar -tzf out/dist/archive/sample.tar.gz > "$work/members"
! grep -q stale "$work/members"
sha256sum out/dist/archive/* > "$work/archive-first"
kame --force dist-archive > "$work/archive-repeat.log" 2>&1 || { cat "$work/archive-repeat.log"; exit 1; }
sha256sum out/dist/archive/* > "$work/archive-second"
cmp "$work/archive-first" "$work/archive-second"
tar -tvzf out/dist/archive/sample.tar.gz > "$work/member-modes"
grep -q -- '-rwxr-xr-x 0/0.* launch.sh$' "$work/member-modes"
kame --set 'SDK_MODULES=["py"]' DIST_FORMATS=gz COMPRESS_GZ_LEVEL=1 REVISION=fixture PATH_DIST_ARCHIVE=./out/dist/packages dist-archive > "$work/archive-options.log" 2>&1 || { cat "$work/archive-options.log"; exit 1; }
archive=./out/dist/packages/sample-fixture.tar.gz
[[ -s "$archive" ]]
before=$(sha256sum "$archive")
if kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-archive! args.0 args.1 args.2 args.3 (slice 4 args))' -- ./out/dist "$archive" gz 1 > "$work/archive-empty.log" 2>&1; then exit 1; fi
[[ $(sha256sum "$archive") == "$before" ]]
mkdir "$work/failing-compressor"
printf '#!/bin/sh\nprintf partial\nexit 42\n' > "$work/failing-compressor/gzip"
chmod +x "$work/failing-compressor/gzip"
if PATH="$work/failing-compressor:$PATH" kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-archive! args.0 args.1 args.2 args.3 (slice 4 args))' -- ./out/dist "$archive" gz 1 lib/py/project/__init__.py > "$work/archive-failure.log" 2>&1; then exit 1; fi
[[ $(sha256sum "$archive") == "$before" ]]
[[ -z $(find out/dist/packages -name 'sample-fixture.tar.gz.*' -print -quit) ]]

# Archive tool versions invalidate only their consumers; wrappers delegate the real tools.
(
  archive_fixture=$work/archive-freshness
  archive_bin=$work/archive-version-bin
  mkdir -p "$archive_bin" "$archive_fixture/out/dist"
  ln -s "$sdk" "$archive_fixture/sdk"
  cd "$archive_fixture"
  printf 'archive input\n' > out/dist/member.txt
  version_data=$work/archive-version-data
  mkdir -p "$version_data"
  for tool in tar gzip bzip2 xz; do printf 'fixture-v1\n' > "$version_data/$tool"; done
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = []
SDK_CONFIGS = []
PATH_DIST = ./out/dist
PATH_RUN = ./out/run
PATH_DIST_ARCHIVE = ./out/dist/archive
DIST_NAME = "archive"
DIST_ALL = ["./out/dist/member.txt"]
(include ./sdk/src/km/sdk.kmk)
KM
  export REAL_TAR=$(type -P tar) REAL_GZIP=$(type -P gzip) REAL_BZIP2=$(type -P bzip2) REAL_XZ=$(type -P xz)
  export FAKE_ARCHIVE_LOG=$work/archive-tools FAKE_VERSION_DIR=$version_data
  cat > "$archive_bin/tool" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
name=${0##*/}
case "$name" in
  tar) real=$REAL_TAR ;;
  gzip) real=$REAL_GZIP ;;
  bzip2) real=$REAL_BZIP2 ;;
  xz) real=$REAL_XZ ;;
esac
version=$(cat "$FAKE_VERSION_DIR/$name")
if [[ ${1:-} == --version ]]; then
  if [[ "$name" == bzip2 ]]; then
    printf '%s\n' "$name $version" >&2
    printf 'not-a-version-stream\n'
  else
    printf '%s\n' "$name $version"
  fi
  exit 0
fi
printf '%s\n' "$name" >> "$FAKE_ARCHIVE_LOG"
exec "$real" "$@"
SH
  chmod +x "$archive_bin/tool"
  for tool in tar gzip bzip2 xz; do ln -s tool "$archive_bin/$tool"; done
  export PATH="$archive_bin:$PATH"
  : > "$FAKE_ARCHIVE_LOG"
  kame ./out/dist/archive/archive.tar.gz ./out/dist/archive/archive.tar.bz2 ./out/dist/archive/archive.tar.xz > "$work/archive-tool-version-first.log" 2>&1 || { cat "$work/archive-tool-version-first.log"; exit 1; }
  [[ $(grep -c '^tar$' "$FAKE_ARCHIVE_LOG") == 3 && $(grep -c '^gzip$' "$FAKE_ARCHIVE_LOG") == 1 && $(grep -c '^bzip2$' "$FAKE_ARCHIVE_LOG") == 1 && $(grep -c '^xz$' "$FAKE_ARCHIVE_LOG") == 1 ]]
  [[ $(head -n 1 out/run/.sdk/bzip2-version.txt) == 'bzip2 fixture-v1' ]]
  if kame do run --lang kash ./sdk/src/km/sdk/std/process.kash -c '(std-tool-version! args.0 (slice 1 args))' -- ./out/run/.sdk/empty-version.txt true > "$work/archive-empty-version.log" 2>&1; then exit 1; fi
  [[ ! -e out/run/.sdk/empty-version.txt && -z $(find out/run/.sdk -name 'empty-version.txt.*' -print -quit) ]]
  kame ./out/dist/archive/archive.tar.gz ./out/dist/archive/archive.tar.bz2 ./out/dist/archive/archive.tar.xz > "$work/archive-tool-version-repeat.log" 2>&1 || { cat "$work/archive-tool-version-repeat.log"; exit 1; }
  [[ $(wc -l < "$FAKE_ARCHIVE_LOG") == 6 ]]
  printf 'fixture-v2\n' > "$version_data/gzip"
  kame ./out/dist/archive/archive.tar.gz ./out/dist/archive/archive.tar.bz2 ./out/dist/archive/archive.tar.xz > "$work/archive-gzip-version-change.log" 2>&1 || { cat "$work/archive-gzip-version-change.log"; exit 1; }
  [[ $(grep -c '^tar$' "$FAKE_ARCHIVE_LOG") == 4 && $(grep -c '^gzip$' "$FAKE_ARCHIVE_LOG") == 2 && $(grep -c '^bzip2$' "$FAKE_ARCHIVE_LOG") == 1 && $(grep -c '^xz$' "$FAKE_ARCHIVE_LOG") == 1 ]]
  printf 'fixture-v2\n' > "$version_data/tar"
  kame ./out/dist/archive/archive.tar.gz ./out/dist/archive/archive.tar.bz2 ./out/dist/archive/archive.tar.xz > "$work/archive-tar-version-change.log" 2>&1 || { cat "$work/archive-tar-version-change.log"; exit 1; }
  [[ $(grep -c '^tar$' "$FAKE_ARCHIVE_LOG") == 7 && $(grep -c '^gzip$' "$FAKE_ARCHIVE_LOG") == 3 && $(grep -c '^bzip2$' "$FAKE_ARCHIVE_LOG") == 2 && $(grep -c '^xz$' "$FAKE_ARCHIVE_LOG") == 2 ]]
)

ln -s lib/py/project/__init__.py out/dist/rejected-link
if kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-check-dist-members! args.0 (slice 1 args))' -- ./out/dist rejected-link > "$work/archive-symlink.log" 2>&1; then exit 1; fi
mkdir "$work/publish-external"
printf 'external\n' > "$work/publish-external/data"
ln -s "$work/publish-external" out/dist/rejected-parent
if kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-check-dist-members! args.0 (slice 1 args))' -- ./out/dist rejected-parent/data > "$work/archive-parent-link.log" 2>&1; then exit 1; fi

# Python inventories dereference file/directory links without retaining checkout links.
(
  mkdir -p "$work/python-links/source/py/project" "$work/python-links/source/py/shared"
  cd "$work/python-links"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["py"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_DEPS = ./vendor
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
PROJECT = "python-links"
(include ./sdk/src/km/sdk.kmk)
KM
  mkdir -p vendor/dependency/src/py/dependency/__pycache__ vendor/dependency/shared
  mkdir -p "$work/python-development/src/py/development"
  printf 'value = 1\n' > source/py/project/__init__.py
  printf 'value = 4\n' > source/py/shared/value.py
  ln -s ../shared source/py/project/alias
  ln -s project/__init__.py source/py/linked.py
  ln -s linked.py source/py/chained.py
  printf 'value = 2\n' > vendor/dependency/src/py/dependency/__init__.py
  printf 'value = 5\n' > vendor/dependency/shared/value.py
  printf 'package data\n' > vendor/dependency/shared/template.txt
  ln -s ../../../shared vendor/dependency/src/py/dependency/alias
  printf 'hidden data\n' > vendor/dependency/src/py/dependency/.hidden.txt
  : > vendor/dependency/src/py/dependency/empty.txt
  printf 'bytecode\n' > vendor/dependency/src/py/dependency/__pycache__/ignored.pyc
  printf 'bytecode\n' > vendor/dependency/src/py/dependency/ignored.pyc
  printf 'value = 3\n' > "$work/python-development/src/py/development/__init__.py"
  ln -s "$work/python-development" vendor/development
  : > "$FAKE_LOG"
  kame -j 8 dist > "$work/python-links.log" 2>&1 || { cat "$work/python-links.log"; exit 1; }
  [[ -z $(find out/dist -type l -print -quit) ]]
  cmp source/py/linked.py out/dist/lib/py/linked.py
  cmp source/py/chained.py out/dist/lib/py/chained.py
  cmp source/py/shared/value.py out/dist/lib/py/project/alias/value.py
  cmp vendor/dependency/shared/template.txt out/dist/lib/py/dependency/alias/template.txt
  [[ -f out/dist/lib/py/dependency/.hidden.txt && -f out/dist/lib/py/dependency/empty.txt ]]
  [[ ! -e out/dist/lib/py/dependency/__pycache__ && ! -e out/dist/lib/py/dependency/ignored.pyc ]]
  ! grep -Eq '^(uv|bun|curl) ' "$FAKE_LOG"
  before=$(stat -c '%i %y' out/dist/lib/py/chained.py)
  kame dist > "$work/python-links-repeat.log" 2>&1 || { cat "$work/python-links-repeat.log"; exit 1; }
  [[ $(stat -c '%i %y' out/dist/lib/py/chained.py) == "$before" ]]
  cp -p source/py/project/__init__.py source-timestamp
  printf 'value = 9\n' > source/py/project/__init__.py
  touch -r source-timestamp source/py/project/__init__.py
  kame dist > "$work/python-file-link-edit.log" 2>&1 || { cat "$work/python-file-link-edit.log"; exit 1; }
  grep -q 'value = 9' out/dist/lib/py/chained.py
  printf 'value = 1\n' > source/py/project/__init__.py
  kame dist > "$work/python-file-link-restore.log" 2>&1 || { cat "$work/python-file-link-restore.log"; exit 1; }
  rm source-timestamp
  rm source/py/linked.py
  ln -s shared/value.py source/py/linked.py
  kame dist > "$work/python-file-link-retarget.log" 2>&1 || { cat "$work/python-file-link-retarget.log"; exit 1; }
  grep -q 'value = 4' out/dist/lib/py/linked.py
  grep -q 'value = 4' out/dist/lib/py/chained.py
  rm source/py/linked.py
  ln -s project/__init__.py source/py/linked.py
  kame dist > "$work/python-file-link-reset.log" 2>&1 || { cat "$work/python-file-link-reset.log"; exit 1; }
  chmod 755 vendor/dependency/shared/value.py
  kame dist > "$work/python-links-mode.log" 2>&1 || { cat "$work/python-links-mode.log"; exit 1; }
  [[ -x out/dist/lib/py/dependency/alias/value.py ]]
  printf 'value = 6\n' > vendor/dependency/shared/value.py
  kame dist > "$work/python-links-edit.log" 2>&1 || { cat "$work/python-links-edit.log"; exit 1; }
  grep -q 'value = 6' out/dist/lib/py/dependency/alias/value.py
  # Imports/package data remain usable with all source checkouts unavailable.
  mv source source-unavailable
  mv vendor vendor-unavailable
  mv "$work/python-development" "$work/python-development-unavailable"
  (cd "$work" && PYTHONPATH="$work/python-links/out/dist/lib/py" python3 -B -S -c 'import project, linked, chained, dependency, development; from project.alias import value as projectAlias; from dependency.alias import value as dependencyAlias; from pathlib import Path; assert project.value + dependency.value + development.value == 6; assert linked.value == chained.value == 1; assert projectAlias.value == 4 and dependencyAlias.value == 6; assert (Path(dependency.__file__).parent / "alias/template.txt").read_text() == "package data\n"')
  mv source-unavailable source
  mv vendor-unavailable vendor
  mv "$work/python-development-unavailable" "$work/python-development"
  # Removed sources leave the publication manifest, not an SDK deletion claim.
  rm vendor/dependency/shared/template.txt
  printf 'removed soon\n' > vendor/dependency/src/py/dependency/removed.txt
  kame dist > "$work/python-before-removal.log" 2>&1 || { cat "$work/python-before-removal.log"; exit 1; }
  rm vendor/dependency/src/py/dependency/removed.txt
  printf 'consumer edit\n' > out/dist/lib/py/dependency/removed.txt
  printf 'unmanaged\n' > out/dist/lib/py/unmanaged.txt
  kame DIST_FORMATS=gz dist-archive > "$work/python-removal-archive.log" 2>&1 || { cat "$work/python-removal-archive.log"; exit 1; }
  tar -tzf out/dist/archive/python-links.tar.gz > "$work/python-members"
  ! grep -Eq 'template.txt|removed.txt|unmanaged.txt|\.pyc|__pycache__' "$work/python-members"
  kame do clean > "$work/python-stale-clean.log" 2>&1 || { cat "$work/python-stale-clean.log"; exit 1; }
  [[ $(cat out/dist/lib/py/dependency/removed.txt) == 'consumer edit' ]]
  [[ $(cat out/dist/lib/py/unmanaged.txt) == unmanaged ]]
  grep -q 'context-unverifiable' "$work/python-stale-clean.log"
  # The authored prune boundary removes only unchanged copies with creation receipts.
  kame do plan py-dist-prune > "$work/python-prune-plan.log" 2>&1 || { cat "$work/python-prune-plan.log"; exit 1; }
  kame -n py-dist-prune > "$work/python-prune-dry-run.log" 2>&1 || { cat "$work/python-prune-dry-run.log"; exit 1; }
  [[ -f out/dist/lib/py/dependency/alias/template.txt ]]
  if kame py-dist-prune > "$work/python-prune-conflict.log" 2>&1; then exit 1; fi
  [[ ! -e out/dist/lib/py/dependency/alias/template.txt ]]
  [[ $(cat out/dist/lib/py/dependency/removed.txt) == 'consumer edit' ]]
  [[ $(cat out/dist/lib/py/unmanaged.txt) == unmanaged ]]
  grep -q 'preserving a modified or replaced output' "$work/python-prune-conflict.log"
  rm out/dist/lib/py/dependency/removed.txt
  kame py-dist-prune > "$work/python-prune-repeat.log" 2>&1 || { cat "$work/python-prune-repeat.log"; exit 1; }
  [[ -s out/dist/lib/py/project/__init__.py && -s out/dist/lib/py/unmanaged.txt ]]
  # Competing dependency/project producers fail before overwriting that destination.
  mkdir -p vendor/other/src/py/project
  printf 'value = 99\n' > vendor/other/src/py/project/__init__.py
  printf 'preserve collision\n' > out/dist/lib/py/project/__init__.py
  if kame dist > "$work/python-collision.log" 2>&1; then exit 1; fi
  grep -q 'expected one Python distribution source' "$work/python-collision.log"
  [[ $(cat out/dist/lib/py/project/__init__.py) == 'preserve collision' ]]
  rm vendor/other/src/py/project/__init__.py
  ln -s absent.txt vendor/dependency/src/py/dependency/dangling.txt
  if kame dist > "$work/python-dangling.log" 2>&1; then exit 1; fi
  grep -q 'Python source is dangling' "$work/python-dangling.log"
  rm vendor/dependency/src/py/dependency/dangling.txt
  mkfifo vendor/dependency/src/py/dependency/pipe
  ln -s pipe vendor/dependency/src/py/dependency/pipe-link
  if kame dist > "$work/python-special-link.log" 2>&1; then exit 1; fi
  grep -q 'not a regular file' "$work/python-special-link.log"
  rm vendor/dependency/src/py/dependency/pipe-link vendor/dependency/src/py/dependency/pipe
  ln -s . vendor/dependency/src/py/dependency/cycle
  if kame dist > "$work/python-cycle.log" 2>&1; then exit 1; fi
  grep -Eq 'EVAL_DEPTH|FS_ERR' "$work/python-cycle.log"
  rm vendor/dependency/src/py/dependency/cycle
)

# Python receipt ownership never adopts legacy files or follows cleanup links.
(
  mkdir -p "$work/python-prune/source/py/package"
  cd "$work/python-prune"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["py"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_DIST = ./out/dist
PY_DIST_OWNERSHIP = ./metadata/python
(include ./sdk/src/km/sdk.kmk)
KM
  for name in kept stale changed mode replaced link parent corrupt; do
    printf 'value = 1\n' > "source/py/package/$name.py"
  done
  mkdir -p out/dist/lib/py/package
  printf 'legacy user output\n' > out/dist/lib/py/package/kept.py
  if kame ./out/dist/lib/py/package/kept.py > "$work/python-unmanaged-copy.log" 2>&1; then exit 1; fi
  [[ $(cat out/dist/lib/py/package/kept.py) == 'legacy user output' ]]
  grep -q 'preserving unmanaged or modified output' "$work/python-unmanaged-copy.log"
  cp source/py/package/kept.py out/dist/lib/py/package/kept.py
  if kame ./out/dist/lib/py/package/kept.py > "$work/python-unmanaged-identical.log" 2>&1; then exit 1; fi
  cmp source/py/package/kept.py out/dist/lib/py/package/kept.py
  rm out/dist/lib/py/package/kept.py
  kame -j 8 dist py-dist-prune > "$work/python-owned-build.log" 2>&1 || { cat "$work/python-owned-build.log"; exit 1; }
  [[ $(find metadata/python -name '*.json' | wc -l) == 8 ]]
  printf 'preserve selected user edit\n' > out/dist/lib/py/package/kept.py
  if kame ./out/dist/lib/py/package/kept.py > "$work/python-modified-copy.log" 2>&1; then exit 1; fi
  [[ $(cat out/dist/lib/py/package/kept.py) == 'preserve selected user edit' ]]
  # Pruning protects selected members without rebuilding or overwriting them.
  kame py-dist-prune > "$work/python-prune-selected.log" 2>&1 || { cat "$work/python-prune-selected.log"; exit 1; }
  [[ $(cat out/dist/lib/py/package/kept.py) == 'preserve selected user edit' ]]
  for name in stale changed mode replaced link parent corrupt; do rm "source/py/package/$name.py"; done
  printf 'user work\n' > out/dist/lib/py/package/changed.py
  chmod 755 out/dist/lib/py/package/mode.py
  cp out/dist/lib/py/package/replaced.py replaced-copy
  mv replaced-copy out/dist/lib/py/package/replaced.py
  printf 'external user work\n' > "$work/python-prune-external"
  rm out/dist/lib/py/package/link.py
  ln -s "$work/python-prune-external" out/dist/lib/py/package/link.py
  chmod 777 metadata/python
  if kame py-dist-prune > "$work/python-prune-state-permissions.log" 2>&1; then exit 1; fi
  [[ -s out/dist/lib/py/package/stale.py ]]
  chmod 700 metadata/python
  # A malformed record prevents *all* pruning, even of a valid unchanged stale file.
  printf '{}\n' > metadata/python/corrupt.json
  if kame py-dist-prune > "$work/python-prune-bad-record.log" 2>&1; then exit 1; fi
  [[ -s out/dist/lib/py/package/stale.py && -s out/dist/lib/py/package/corrupt.py ]]
  rm metadata/python/corrupt.json
  python3 -c 'import json, sys; from pathlib import Path; record = json.loads(next(Path("metadata/python").glob("*.json")).read_text()); record["output"] = sys.argv[1]; Path("metadata/python/forged.json").write_text(json.dumps(record))' "$work/python-prune-external"
  if kame py-dist-prune > "$work/python-prune-forged-record.log" 2>&1; then exit 1; fi
  [[ -s out/dist/lib/py/package/stale.py && $(cat "$work/python-prune-external") == 'external user work' ]]
  rm metadata/python/forged.json
  if kame py-dist-prune > "$work/python-prune-preserve.log" 2>&1; then exit 1; fi
  [[ ! -e out/dist/lib/py/package/stale.py && ! -e out/dist/lib/py/package/corrupt.py ]]
  [[ $(cat out/dist/lib/py/package/changed.py) == 'user work' ]]
  [[ -x out/dist/lib/py/package/mode.py && -f out/dist/lib/py/package/replaced.py ]]
  [[ -L out/dist/lib/py/package/link.py && $(cat "$work/python-prune-external") == 'external user work' ]]
  # Alternate distribution roots sharing one ledger cannot prune each other.
  kame PATH_DIST=./other-dist ./other-dist/lib/py/package/kept.py > "$work/python-other-root.log" 2>&1 || { cat "$work/python-other-root.log"; exit 1; }
  kame PATH_DIST=./other-dist --set 'SOURCES_PY=[]' py-dist-prune > "$work/python-other-root-prune.log" 2>&1 || { cat "$work/python-other-root-prune.log"; exit 1; }
  [[ ! -e other-dist/lib/py/package/kept.py && -s out/dist/lib/py/package/changed.py ]]
  # Symlinked output parents are refused; the external tree remains untouched.
  mkdir -p source/py/linked-parent
  printf 'owned\n' > source/py/linked-parent/file.py
  kame ./out/dist/lib/py/linked-parent/file.py > "$work/python-prune-parent-build.log" 2>&1 || { cat "$work/python-prune-parent-build.log"; exit 1; }
  rm source/py/linked-parent/file.py
  mv out/dist/lib/py/linked-parent "$work/python-owned-parent"
  ln -s "$work/python-owned-parent" out/dist/lib/py/linked-parent
  if kame py-dist-prune > "$work/python-prune-parent-link.log" 2>&1; then exit 1; fi
  [[ $(cat "$work/python-owned-parent/file.py") == owned && -L out/dist/lib/py/linked-parent ]]
  # State directories/receipts themselves cannot redirect reads or ownership updates.
  ln -s metadata/python linked-state
  if kame PY_DIST_OWNERSHIP=./linked-state py-dist-prune > "$work/python-prune-state-link.log" 2>&1; then exit 1; fi
  ln -s "$work/python-prune-external" metadata/python/receipt.json
  if kame py-dist-prune > "$work/python-prune-receipt-link.log" 2>&1; then exit 1; fi
  [[ $(cat "$work/python-prune-external") == 'external user work' ]]
  [[ -z $(find out/dist -name '.py-copy-*' -print -quit) ]]
)

# Appdeploy membership is selected, missing selections skip, and modes survive.
printf '#!/bin/sh\nexit 0\n' > source/sh/second.sh
chmod 640 source/sh/second.sh
printf '#!/bin/sh\nexit 0\n' > source/sh/unselected.sh
kame --set 'SDK_MODULES=["py" "appdeploy"]' --set 'APPDEPLOY_SCRIPTS=["second" "absent"]' dist-archive > "$work/appdeploy.log" 2>&1 || { cat "$work/appdeploy.log"; exit 1; }
[[ $(stat -c %a out/dist/second.sh) == 640 && ! -e out/dist/absent.sh && ! -e out/dist/unselected.sh ]]
tar -tzf out/dist/archive/sample.tar.gz > "$work/appdeploy-members"
grep -q '^second.sh$' "$work/appdeploy-members"
! grep -Eq '^(launch|absent|unselected).sh$' "$work/appdeploy-members"
chmod 750 source/sh/second.sh
kame --set 'SDK_MODULES=["py" "appdeploy"]' --set 'APPDEPLOY_SCRIPTS=["second" "absent"]' dist > "$work/appdeploy-mode.log" 2>&1 || { cat "$work/appdeploy-mode.log"; exit 1; }
[[ $(stat -c %a out/dist/second.sh) == 750 ]] || { printf 'Mode-only source change left stale output permissions\n' >&2; exit 1; }
timestamp=$(stat -c %y out/dist/second.sh)
touch source/sh/second.sh
kame --set 'SDK_MODULES=["py" "appdeploy"]' --set 'APPDEPLOY_SCRIPTS=["second" "absent"]' dist > "$work/appdeploy-touch.log" 2>&1 || { cat "$work/appdeploy-touch.log"; exit 1; }
[[ $(stat -c %y out/dist/second.sh) == "$timestamp" ]]
kame --set 'SDK_MODULES=["py" "appdeploy"]' --set 'APPDEPLOY_SCRIPTS=["second" "absent"]' dist-archive > "$work/archive-mode.log" 2>&1 || { cat "$work/archive-mode.log"; exit 1; }
tar -tvzf out/dist/archive/sample.tar.gz > "$work/archive-updated-modes"
grep -q -- '-rwxr-x--- 0/0.* second.sh$' "$work/archive-updated-modes"
kame --set 'SDK_MODULES=["py" "appdeploy"]' --set 'APPDEPLOY_SCRIPTS=[]' dist-archive > "$work/appdeploy-removed.log" 2>&1 || { cat "$work/appdeploy-removed.log"; exit 1; }
if tar -tzf out/dist/archive/sample.tar.gz | grep -q '^second.sh$'; then exit 1; fi
printf 'owned\n' > user-config
kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-link-config! args.0 args.1)' -- "$sdk/etc/_editorconfig" user-config
[[ $(cat user-config) == owned ]]
printf 'original\n' > config-source
kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-link-config! args.0 args.1)' -- ./config-source managed-config
printf 'refreshed\n' > config-source
kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-link-config! args.0 args.1)' -- ./config-source managed-config
[[ $(cat managed-config) == refreshed ]]
if kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-link-config! args.0 args.1)' -- "$sdk/etc/_editorconfig" managed-config 2>/dev/null; then exit 1; fi
[[ $(cat managed-config) == refreshed ]]
mkdir outside
ln -s outside linked
if kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" -c '(std-link-config! args.0 args.1)' -- "$sdk/etc/_editorconfig" linked/config 2>/dev/null; then exit 1; fi
if SECRETS_TEST=data bash "$sdk/src/km/sdk/secrets/export-env.sh" linked/secret SECRETS_TEST 2>/dev/null; then exit 1; fi
TIDY_STATUS=1 kame build > "$work/tidy-warning.log" 2>&1 || { cat "$work/tidy-warning.log"; exit 1; }
if TIDY_STATUS=2 kame build > "$work/tidy-fatal.log" 2>&1; then printf 'Fatal Tidy status accepted\n'; exit 1; fi

# Collision policy is explicit, not accidental producer precedence.
mkdir -p source/html/xml source/css/compiled
cp source/html/index.html source/html/xml/page.html
if kame --set 'SDK_MODULES=["www"]' dist > "$work/html-collision.log" 2>&1; then exit 1; fi
rm source/html/xml/page.html
printf 'conflict\n' > source/css/compiled/theme.css
if kame --set 'SDK_MODULES=["www"]' dist > "$work/css-collision.log" 2>&1; then exit 1; fi
rm source/css/compiled/theme.css
printf 'not selected\n' > source/unlisted.txt
if kame --set 'SDK_MODULES=["www"]' ./out/run/www/unlisted.txt > "$work/runtime-selection.log" 2>&1; then exit 1; fi
[[ ! -e out/run/www/unlisted.txt ]]
kame --set 'SDK_MODULES=["www"]' build run > "$work/www-only.log" 2>&1 || { cat "$work/www-only.log"; exit 1; }
kame --set 'SDK_MODULES=["cljs"]' build > "$work/cljs-only.log" 2>&1 || { cat "$work/cljs-only.log"; exit 1; }
kame --set 'SDK_MODULES=[]' test > "$work/std-only.log" 2>&1 || { cat "$work/std-only.log"; exit 1; }
printf '#!/bin/bash\nexit 23\n' > spec/failing.test.sh
if kame --set 'SDK_MODULES=[]' test > "$work/shell-failure.log" 2>&1; then exit 1; fi
rm spec/failing.test.sh

# Shell source/option overrides, direct-task prep ordering, and failure propagation.
cat >> Makefile.kmk <<'KM'
fixture-shell-prep :
	bash ./prepare-shell.sh
KM
printf '#!/usr/bin/env bash\n: > shell-prepared\n' > prepare-shell.sh
: > "$FAKE_LOG"
REQUIRE_PREP_MARKER=$PWD/shell-prepared kame --set 'SDK_MODULES=["sh"]' --set 'PREP_ALL=["fixture-shell-prep"]' --set 'TESTS_SH=[]' SH_CHECK_BIN=custom-shellcheck --set 'SH_CHECK_OPTS=["--severity=warning" "--exclude=SC1091"]' sh-audit > "$work/sh-source.log" 2>&1 || { cat "$work/sh-source.log"; exit 1; }
grep -q '^custom-shellcheck <--severity=warning> <--exclude=SC1091> .*<./source/sh/launch.sh>' "$FAKE_LOG"
! grep -q '<./spec/imports.test.sh>' "$FAKE_LOG"
rm shell-prepared
: > "$FAKE_LOG"
REQUIRE_PREP_MARKER=$PWD/shell-prepared kame --set 'SDK_MODULES=["sh"]' --set 'PREP_ALL=["fixture-shell-prep"]' --set 'SOURCES_SH=[]' --set 'SH_FMT_OPTS=["-d" "-i" "4"]' sh-fmt sh-audit > "$work/sh-tests-only.log" 2>&1 || { cat "$work/sh-tests-only.log"; exit 1; }
grep -q '^shfmt <-d> <-i> <4> <./spec/imports.test.sh>$' "$FAKE_LOG"
grep -q '^shellcheck <./spec/imports.test.sh>$' "$FAKE_LOG"
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["sh"]' --set 'SH_SOURCES=["./source/sh/launch.sh"]' sh-audit > "$work/sh-audit-override.log" 2>&1 || { cat "$work/sh-audit-override.log"; exit 1; }
grep -q '^shellcheck <./source/sh/launch.sh>$' "$FAKE_LOG"
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["sh"]' --set 'SH_SOURCES=[]' sh-audit sh-fmt > "$work/sh-empty.log" 2>&1 || { cat "$work/sh-empty.log"; exit 1; }
! grep -Eq '^(shellcheck|shfmt)' "$FAKE_LOG"
for tool in shellcheck shfmt; do
  if FAIL_SHELL_TOOL=$tool kame --set 'SDK_MODULES=["sh"]' --set 'SH_SOURCES=["./source/sh/launch.sh"]' sh-audit sh-fmt > "$work/sh-failure-$tool.log" 2>&1; then exit 1; fi
done

# Package preparation preserves requirement argv and blocks consumers on failure.
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["py" "js"]' py-prep js-prep > "$work/packages-empty.log" 2>&1 || { cat "$work/packages-empty.log"; exit 1; }
! grep -Eq '^(uv|bun)' "$FAKE_LOG"
kame --set 'SDK_MODULES=["py"]' --set 'USE_PYTHON=["fixture[feature]==1.2.3" "other>=2"]' PY_VERSION=3.13 PY_BIN=fixture-python py-test > "$work/python-packages.log" 2>&1 || { cat "$work/python-packages.log"; exit 1; }
grep -q '^uv <venv> <--allow-existing> <--python> <3.13> <./.venv>$' "$FAKE_LOG"
grep -q '^uv <pip> <install> <--python> <./.venv> <fixture\[feature\]==1.2.3> <other>=2>$' "$FAKE_LOG"
grep -q '^uv <run> <--python> <3.13> <--with> <pytest> <fixture-python> <-m> <pytest>' "$FAKE_LOG"
venv_line=$(grep -n '^uv <venv>' "$FAKE_LOG" | cut -d: -f1)
install_line=$(grep -n '^uv <pip>' "$FAKE_LOG" | cut -d: -f1)
test_line=$(grep -n '^uv <run>' "$FAKE_LOG" | cut -d: -f1)
(( venv_line < install_line && install_line < test_line ))
mkdir "$work/external-venv"
printf 'preserve external environment\n' > "$work/external-venv/marker"
mv .venv "$work/project-venv"
ln -s "$work/external-venv" .venv
: > "$FAKE_LOG"
if kame --set 'SDK_MODULES=["py"]' USE_PYTHON=fixture py-prep > "$work/python-venv-symlink.log" 2>&1; then exit 1; fi
! grep -q '^uv' "$FAKE_LOG"
[[ $(cat "$work/external-venv/marker") == 'preserve external environment' ]]
rm .venv
mv "$work/project-venv" .venv
for phase in venv pip; do
  : > "$FAKE_LOG"
  if FAIL_PY_PREP=$phase kame --set 'SDK_MODULES=["py"]' USE_PYTHON=fixture py-test > "$work/python-package-failure-$phase.log" 2>&1; then exit 1; fi
  ! grep -q '^uv <run>' "$FAKE_LOG"
done
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["py"]' PY_VERSION=3.13 --set 'PY_BANDIT_OPTS=["-ll" "--skip" "B101"]' py-check py-typecheck py-fmt py-audit > "$work/python-tools.log" 2>&1 || { cat "$work/python-tools.log"; exit 1; }
grep -q '^uv <run> <--python> <3.13> <ruff> <check> <--fix>' "$FAKE_LOG"
grep -q '^uv <fmt> <./source/py/project/__init__.py>$' "$FAKE_LOG"
grep -q '^uv <run> <--python> <3.13> <ty> <check>' "$FAKE_LOG"
grep -q '^uv <run> <--python> <3.13> <bandit> <-r> .*<-ll> <--skip> <B101>$' "$FAKE_LOG"
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["js"]' --set 'USE_NODE=["fixture@1.2.3" "@fixture/scoped@2"]' js-check > "$work/node-packages.log" 2>&1 || { cat "$work/node-packages.log"; exit 1; }
grep -q '^bun <add> <fixture@1.2.3> <@fixture/scoped@2>$' "$FAKE_LOG"
add_line=$(grep -n '^bun <add>' "$FAKE_LOG" | cut -d: -f1)
check_line=$(grep -n '^bun <x>' "$FAKE_LOG" | head -n 1 | cut -d: -f1)
(( add_line < check_line ))
: > "$FAKE_LOG"
if FAIL_NODE_PREP=1 kame --set 'SDK_MODULES=["js"]' USE_NODE=fixture js-check > "$work/node-package-failure.log" 2>&1; then exit 1; fi
! grep -q '^bun <x>' "$FAKE_LOG"

# Literal compiler outputs must prepare tools/packages without a phase wrapper.
(
  mkdir "$work/direct-artifacts"
  cd "$work/direct-artifacts"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["js" "cljs" "www" "mise" "tools" "py"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_BUILD = ./out/build
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
PROJECT = "direct"
USE_TOOLS = "multiplex"
USE_NODE = ["fixture@1"]
JS_BUNDLE_EXTERNAL = ["fixture-external"]
USE_PYTHON = ["fixture==1"]
PREP_ALL = ["unrelated-prep"]
(include ./sdk/src/km/sdk.kmk)
unrelated-prep :
	false
KM
  mkdir -p source/{ts/direct/server,cljs,html,xml,css}
  printf 'export const value: number = 1;\n' > source/ts/direct/index.ts
  printf 'console.log("server");\n' > source/ts/direct/server/index.ts
  printf '(ns direct)\n' > source/cljs/direct.cljs
  printf '<html><head></head><body>direct</body></html>\n' > source/html/index.html
  printf '<page/>\n' > source/xml/page.xml
  printf 'export default {};\n' > source/css/theme.js
  printf '[tools]\n' > mise.toml
  printf '{}\n' > package.json
  export REQUIRE_RUNTIME_MARKER=$PWD/runtime-ready REQUIRE_NODE_MARKER=$PWD/packages-ready
  outputs=(./out/dist/www/direct.min.js ./out/dist/www/direct.js ./out/dist/bin/direct-server
    ./out/build/lib/ts/direct/index.js ./out/dist/lib/ts/direct/index.js
    ./out/build/lib/cljs/direct.mjs ./out/build/html/index.html
    ./out/build/xml/page.html ./out/build/css/theme.css)
  : > "$FAKE_LOG"
  kame -j 8 "${outputs[@]}" py-prep > "$work/direct-artifacts.log" 2>&1 || { cat "$work/direct-artifacts.log"; exit 1; }
  for output in "${outputs[@]}"; do [[ -s "$output" ]]; done
  [[ -x out/dist/bin/direct-server && -x out/run/bin/mise && -x out/run/bin/multiplex ]]
  [[ $(grep -c '^mise <install>' "$FAKE_LOG") == 1 ]]
  [[ $(grep -c '^bun <add>' "$FAKE_LOG") == 1 ]]
  grep -q '^bun <build> <./source/ts/direct/index.ts> .*<--minify>.*<--external> <fixture-external>' "$FAKE_LOG"
  debug_command=$(grep -F '<--entry-naming=direct.[ext]>' "$FAKE_LOG")
  [[ "$debug_command" != *'<--minify>'* && "$debug_command" == *'<--external> <fixture-external>'* ]]
  installs=$(grep -n '^mise <install>' "$FAKE_LOG" | cut -d: -f1)
  first_consumer=$(grep -nE '^(bun|uv) ' "$FAKE_LOG" | head -n 1 | cut -d: -f1)
  (( installs < first_consumer ))
  builds=$(grep -Ec '^bun <(build|x|-e)>|^(tidy|xsltproc) ' "$FAKE_LOG")
  downloads=$(grep -c '^curl' "$FAKE_LOG")
  kame -j 8 "${outputs[@]}" > "$work/direct-repeat.log" 2>&1 || { cat "$work/direct-repeat.log"; exit 1; }
  [[ $(grep -Ec '^bun <(build|x|-e)>|^(tidy|xsltproc) ' "$FAKE_LOG") == "$builds" ]]
  [[ $(grep -c '^curl' "$FAKE_LOG") == "$downloads" ]]
  rm "${outputs[@]}" "$REQUIRE_RUNTIME_MARKER" "$REQUIRE_NODE_MARKER"
  : > "$FAKE_LOG"
  if FAIL_MISE_PREP=1 kame -j 8 "${outputs[@]}" py-prep > "$work/direct-runtime-failure.log" 2>&1; then exit 1; fi
  ! grep -Eq '^(bun|uv|tidy|xsltproc) ' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if FAIL_NODE_PREP=1 kame -j 8 "${outputs[@]:0:6}" ./out/build/css/theme.css > "$work/direct-package-failure.log" 2>&1; then exit 1; fi
  ! grep -Eq '^bun <(build|x|-e)>' "$FAKE_LOG"
  for output in "${outputs[@]}"; do [[ ! -e "$output" ]]; done
  : > "$FAKE_LOG"
  if FAIL_TOOL_DOWNLOAD=1 kame --set 'SDK_MODULES=["js" "tools"]' PATH_RUN=./failed-tools "${outputs[0]}" > "$work/direct-download-failure.log" 2>&1; then exit 1; fi
  ! grep -q '^bun' "$FAKE_LOG"
  [[ ! -e ${outputs[0]} && ! -e failed-tools/bin/multiplex ]]
  # Standalone web/Squint producers do not assume the JS module is loaded.
  unset REQUIRE_NODE_MARKER
  : > "$FAKE_LOG"
  kame --set 'SDK_MODULES=["cljs" "mise"]' CLJS_BUILD_PATH=./out/standalone-cljs ./out/standalone-cljs/direct.mjs > "$work/direct-standalone-cljs.log" 2>&1 || { cat "$work/direct-standalone-cljs.log"; exit 1; }
  kame --set 'SDK_MODULES=["www" "mise"]' PATH_BUILD=./out/standalone-www ./out/standalone-www/css/theme.css > "$work/direct-standalone-www.log" 2>&1 || { cat "$work/direct-standalone-www.log"; exit 1; }
  [[ -s out/standalone-cljs/direct.mjs && -s out/standalone-www/css/theme.css ]]
  builds=$(grep -c '^bun ' "$FAKE_LOG")
  cp -p package.json package-timestamp
  printf '{"name":"standalone","version":"2"}\n' > package.json
  touch -r package-timestamp package.json
  rm package-timestamp
  kame --set 'SDK_MODULES=["cljs" "mise"]' CLJS_BUILD_PATH=./out/standalone-cljs ./out/standalone-cljs/direct.mjs > "$work/direct-standalone-cljs-config.log" 2>&1 || { cat "$work/direct-standalone-cljs-config.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == $((builds + 1)) ]]
  builds=$((builds + 1))
  kame --set 'SDK_MODULES=["www" "mise"]' PATH_BUILD=./out/standalone-www ./out/standalone-www/css/theme.css > "$work/direct-standalone-www-config.log" 2>&1 || { cat "$work/direct-standalone-www-config.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == $((builds + 1)) ]]
  builds=$((builds + 1))
  kame --set 'SDK_MODULES=["cljs" "mise"]' CLJS_BUILD_PATH=./out/standalone-cljs ./out/standalone-cljs/direct.mjs > "$work/direct-standalone-cljs-config-repeat.log" 2>&1 || { cat "$work/direct-standalone-cljs-config-repeat.log"; exit 1; }
  kame --set 'SDK_MODULES=["www" "mise"]' PATH_BUILD=./out/standalone-www ./out/standalone-www/css/theme.css > "$work/direct-standalone-www-config-repeat.log" 2>&1 || { cat "$work/direct-standalone-www-config-repeat.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == "$builds" ]]
  export FAKE_BUN_VERSION=fixture-v2
  kame --set 'SDK_MODULES=["cljs" "mise"]' CLJS_BUILD_PATH=./out/standalone-cljs ./out/standalone-cljs/direct.mjs > "$work/direct-standalone-cljs-version.log" 2>&1 || { cat "$work/direct-standalone-cljs-version.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == $((builds + 1)) && $(cat out/run/.sdk/bun-version.txt) == fixture-v2 ]]
  builds=$((builds + 1))
  kame --set 'SDK_MODULES=["www" "mise"]' PATH_BUILD=./out/standalone-www ./out/standalone-www/css/theme.css > "$work/direct-standalone-www-version.log" 2>&1 || { cat "$work/direct-standalone-www-version.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == $((builds + 1)) ]]
  builds=$((builds + 1))
  kame --set 'SDK_MODULES=["cljs" "mise"]' CLJS_BUILD_PATH=./out/standalone-cljs ./out/standalone-cljs/direct.mjs > "$work/direct-standalone-cljs-version-repeat.log" 2>&1 || { cat "$work/direct-standalone-cljs-version-repeat.log"; exit 1; }
  kame --set 'SDK_MODULES=["www" "mise"]' PATH_BUILD=./out/standalone-www ./out/standalone-www/css/theme.css > "$work/direct-standalone-www-version-repeat.log" 2>&1 || { cat "$work/direct-standalone-www-version-repeat.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == "$builds" ]]
  ! grep -Eq '^bun <add>|^uv ' "$FAKE_LOG"
  : > "$FAKE_LOG"
  export FAKE_BUN_VERSION=fixture-v1
  kame --set 'SDK_MODULES=["js"]' --set 'USE_NODE=[]' PATH_RUN=./out/no-prep-run PATH_DIST=./out/no-prep ./out/no-prep/direct.min.js > "$work/direct-no-prep-version-first.log" 2>&1 || { cat "$work/direct-no-prep-version-first.log"; exit 1; }
  [[ $(cat out/no-prep-run/.sdk/bun-version.txt) == fixture-v1 && $(grep -c '^bun <build>' "$FAKE_LOG") == 1 ]]
  kame --set 'SDK_MODULES=["js"]' --set 'USE_NODE=[]' PATH_RUN=./out/no-prep-run PATH_DIST=./out/no-prep ./out/no-prep/direct.min.js > "$work/direct-no-prep-version-repeat.log" 2>&1 || { cat "$work/direct-no-prep-version-repeat.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == 1 ]]
  FAKE_BUN_VERSION=fixture-v2 kame --set 'SDK_MODULES=["js"]' --set 'USE_NODE=[]' PATH_RUN=./out/no-prep-run PATH_DIST=./out/no-prep ./out/no-prep/direct.min.js > "$work/direct-no-prep-version-change.log" 2>&1 || { cat "$work/direct-no-prep-version-change.log"; exit 1; }
  [[ $(cat out/no-prep-run/.sdk/bun-version.txt) == fixture-v2 && $(grep -c '^bun <build>' "$FAKE_LOG") == 2 ]]
  FAKE_BUN_VERSION=fixture-v2 kame --set 'SDK_MODULES=["js"]' --set 'USE_NODE=[]' PATH_RUN=./out/no-prep-run PATH_DIST=./out/no-prep ./out/no-prep/direct.min.js > "$work/direct-no-prep-version-change-repeat.log" 2>&1 || { cat "$work/direct-no-prep-version-change-repeat.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == 2 ]]
  : > "$FAKE_LOG"
  kame --set 'SDK_MODULES=["www"]' WWW_TIDY_BIN=tidy-v1 PATH_RUN=./out/tidy-version-run PATH_BUILD=./out/tidy-version-build ./out/tidy-version-build/html/index.html > "$work/direct-tidy-version-first.log" 2>&1 || { cat "$work/direct-tidy-version-first.log"; exit 1; }
  [[ $(cat out/tidy-version-run/.sdk/tidy-version.txt) == 'HTML Tidy tidy-v1' && $(grep -c '^tidy-v1 ' "$FAKE_LOG") == 1 ]]
  kame --set 'SDK_MODULES=["www"]' WWW_TIDY_BIN=tidy-v1 PATH_RUN=./out/tidy-version-run PATH_BUILD=./out/tidy-version-build ./out/tidy-version-build/html/index.html > "$work/direct-tidy-version-repeat.log" 2>&1 || { cat "$work/direct-tidy-version-repeat.log"; exit 1; }
  [[ $(grep -c '^tidy-v1 ' "$FAKE_LOG") == 1 ]]
  kame --set 'SDK_MODULES=["www"]' WWW_TIDY_BIN=tidy-v2 PATH_RUN=./out/tidy-version-run PATH_BUILD=./out/tidy-version-build ./out/tidy-version-build/html/index.html > "$work/direct-tidy-version-change.log" 2>&1 || { cat "$work/direct-tidy-version-change.log"; exit 1; }
  [[ $(cat out/tidy-version-run/.sdk/tidy-version.txt) == 'HTML Tidy tidy-v2' && $(grep -c '^tidy-v2 ' "$FAKE_LOG") == 1 ]]
  : > "$FAKE_LOG"
  kame --set 'SDK_MODULES=["www"]' WWW_XSLT_BIN=xsltproc-v1 PATH_RUN=./out/xsltproc-version-run PATH_BUILD=./out/xsltproc-version-build ./out/xsltproc-version-build/xml/page.html > "$work/direct-xsltproc-version-first.log" 2>&1 || { cat "$work/direct-xsltproc-version-first.log"; exit 1; }
  [[ $(cat out/xsltproc-version-run/.sdk/xsltproc-version.txt) == xsltproc-v1 && $(grep -c '^xsltproc-v1 ' "$FAKE_LOG") == 1 ]]
  kame --set 'SDK_MODULES=["www"]' WWW_XSLT_BIN=xsltproc-v1 PATH_RUN=./out/xsltproc-version-run PATH_BUILD=./out/xsltproc-version-build ./out/xsltproc-version-build/xml/page.html > "$work/direct-xsltproc-version-repeat.log" 2>&1 || { cat "$work/direct-xsltproc-version-repeat.log"; exit 1; }
  [[ $(grep -c '^xsltproc-v1 ' "$FAKE_LOG") == 1 ]]
  kame --set 'SDK_MODULES=["www"]' WWW_XSLT_BIN=xsltproc-v2 PATH_RUN=./out/xsltproc-version-run PATH_BUILD=./out/xsltproc-version-build ./out/xsltproc-version-build/xml/page.html > "$work/direct-xsltproc-version-change.log" 2>&1 || { cat "$work/direct-xsltproc-version-change.log"; exit 1; }
  [[ $(cat out/xsltproc-version-run/.sdk/xsltproc-version.txt) == xsltproc-v2 && $(grep -c '^xsltproc-v2 ' "$FAKE_LOG") == 1 ]]
 )

# Legacy CLJS selection and dotted extensions map to declared outputs beneath configured roots.
(
  mkdir -p "$work/cljs-compat/code/nested"
  cd "$work/cljs-compat"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["cljs"]
SDK_CONFIGS = []
CLJS_SOURCE_PATH = ./code
CLJS_BUILD_PATH = ./out/modules
SOURCES_CLJS = [./code/selected.cljs]
CLJS_EXTENSION = ".mjs"
(include ./sdk/src/km/sdk.kmk)
KM
  for name in selected excluded 'with space' nested/dependency; do
    printf '(def example 1)\n' > "code/$name.cljs"
  done
  : > "$FAKE_LOG"
  kame do plan build > "$work/cljs-compat-plan.log" 2>&1 || { cat "$work/cljs-compat-plan.log"; exit 1; }
  kame -n build > "$work/cljs-compat-dry.log" 2>&1 || { cat "$work/cljs-compat-dry.log"; exit 1; }
  ! grep -q '^bun ' "$FAKE_LOG"
  [[ ! -d out ]]
  kame build > "$work/cljs-compat-legacy.log" 2>&1 || { cat "$work/cljs-compat-legacy.log"; exit 1; }
  [[ -s out/modules/selected.mjs && ! -e out/modules/selected..mjs && ! -e out/modules/excluded.mjs ]]
  grep -q '<--paths> <./code> <--extension> <.mjs>' "$FAKE_LOG"
  builds=$(grep -c '^bun ' "$FAKE_LOG")
  [[ "$builds" == 1 ]]
  kame build > "$work/cljs-compat-repeat.log" 2>&1 || { cat "$work/cljs-compat-repeat.log"; exit 1; }
  printf '(def excluded 2)\n' > code/excluded.cljs
  kame build > "$work/cljs-compat-unselected-edit.log" 2>&1 || { cat "$work/cljs-compat-unselected-edit.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == "$builds" ]]
  cp -p code/selected.cljs timestamp
  printf '(def example 2)\n' > code/selected.cljs
  touch -r timestamp code/selected.cljs
  kame build > "$work/cljs-compat-selected-edit.log" 2>&1 || { cat "$work/cljs-compat-selected-edit.log"; exit 1; }
  [[ $(grep -c '^bun ' "$FAKE_LOG") == $((builds + 1)) ]]
  kame CLJS_EXTENSION=mjs build > "$work/cljs-compat-bare.log" 2>&1 || { cat "$work/cljs-compat-bare.log"; exit 1; }
  [[ -s out/modules/selected.mjs && ! -e out/modules/selected..mjs ]]
  kame CLJS_EXTENSION=.js build > "$work/cljs-compat-js.log" 2>&1 || { cat "$work/cljs-compat-js.log"; exit 1; }
  [[ -s out/modules/selected.js && ! -e out/modules/selected..js ]]
  : > "$FAKE_LOG"
  kame SOURCES_CLJS=./code/excluded.cljs build > "$work/cljs-compat-text-selection.log" 2>&1 || { cat "$work/cljs-compat-text-selection.log"; exit 1; }
  [[ -s out/modules/excluded.mjs && $(grep -c '^bun ' "$FAKE_LOG") == 1 ]]
  kame --set 'SOURCES_CLJS=["./code/with space.cljs"]' build > "$work/cljs-compat-space.log" 2>&1 || { cat "$work/cljs-compat-space.log"; exit 1; }
  [[ -s 'out/modules/with space.mjs' ]]
  : > "$FAKE_LOG"
  kame --set 'SOURCES_CLJS=[]' build > "$work/cljs-compat-empty.log" 2>&1 || { cat "$work/cljs-compat-empty.log"; exit 1; }
  ! grep -q '^bun ' "$FAKE_LOG"
  printf '(def outside 1)\n' > outside.cljs
  if kame --set 'SOURCES_CLJS=["./outside.cljs"]' build > "$work/cljs-compat-outside.log" 2>&1; then exit 1; fi
  grep -q 'SOURCES_CLJS must contain .cljs paths beneath CLJS_SOURCE_PATH' "$work/cljs-compat-outside.log"
  for extension in . ../js mjs/path ''; do
    if kame "CLJS_EXTENSION=$extension" build > "$work/cljs-compat-invalid-extension.log" 2>&1; then exit 1; fi
    grep -q 'CLJS_EXTENSION must be a filename extension' "$work/cljs-compat-invalid-extension.log"
  done
  if kame --set CLJS_EXTENSION=42 build > "$work/cljs-compat-extension-type.log" 2>&1; then exit 1; fi
  ! grep -q '^bun ' "$FAKE_LOG"
  cat > shared.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["cljs"]
SDK_CONFIGS = []
CLJS_SOURCE_PATH = ./code
CLJS_BUILD_PATH = ./out/shared
SOURCES_CLJS = [./code/nested/dependency.cljs]
(include ./sdk/src/km/sdk.kmk)
KM
  kame -f ./shared.kmk build > "$work/cljs-compat-shared-selection.log" 2>&1 || { cat "$work/cljs-compat-shared-selection.log"; exit 1; }
  [[ -s out/shared/nested/dependency.mjs && ! -e out/shared/selected.mjs ]]
)

# TypeScript checks select the actual package, honor command wrapping and stop gates on failure.
(
  mkdir -p "$work/js-typecheck/source/js" "$work/js-typecheck/source/ts" "$work/js-typecheck/prepared"
  cd "$work/js-typecheck"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["js"]
SDK_CONFIGS = []
PATH_SRC = ./source
CMD = ["env" "SDK_TSC_CONTEXT=fixture"]
JS_BIN = "./custom bun"
(include ./sdk/src/km/sdk.kmk)
after-check : check
	printf "passed\n" > ./gate-passed
KM
  cat > 'custom bun' <<'SH'
#!/usr/bin/env bash
exec "$FAKE_BIN/bun" "$@"
SH
  chmod +x 'custom bun'
  printf 'export const example = 1;\n' > source/js/example.js
  printf 'export const example: number = 1;\n' > source/ts/example.ts
  : > "$FAKE_LOG"
  kame js-typecheck > "$work/js-typecheck-no-config.log" 2>&1 || { cat "$work/js-typecheck-no-config.log"; exit 1; }
  ! grep -q '^bun ' "$FAKE_LOG"
  printf '{"compilerOptions":{"strict":true}}\n' > tsconfig.json
  kame js-typecheck > "$work/js-typecheck-explicit.log" 2>&1 || { cat "$work/js-typecheck-explicit.log"; exit 1; }
  grep -q '^bun <x> <--package> <typescript> <tsc> <--noEmit>$' "$FAKE_LOG"
  grep -q '^tsc-context <fixture>$' "$FAKE_LOG"
  ! grep -q '@biomejs/biome' "$FAKE_LOG"
  : > "$FAKE_LOG"
  kame js-check > "$work/js-check-typescript.log" 2>&1 || { cat "$work/js-check-typescript.log"; exit 1; }
  [[ $(grep -c '^bun <x> <@biomejs/biome>' "$FAKE_LOG") == 2 ]]
  [[ $(grep -c '^bun <x> <--package> <typescript> <tsc> <--noEmit>$' "$FAKE_LOG") == 1 ]]
  : > "$FAKE_LOG"
  if FAKE_TSC_STATUS=42 kame after-check > "$work/js-check-typescript-failure.log" 2>&1; then exit 1; fi
  [[ ! -e gate-passed ]]
  grep -q '^bun <x> <--package> <typescript> <tsc>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if FAIL_BIOME=1 kame js-check > "$work/js-check-biome-failure.log" 2>&1; then exit 1; fi
  ! grep -q '<typescript> <tsc>' "$FAKE_LOG"
  if FAKE_TSC_STATUS=42 kame js-typecheck > "$work/js-typecheck-failure.log" 2>&1; then exit 1; fi
  mv tsconfig.json prepared/tsconfig.json
  export FAKE_BUN_PREP_FILES=$PWD/prepared
  : > "$FAKE_LOG"
  kame do plan --set 'USE_NODE=["typescript@fixture"]' js-typecheck > "$work/js-typecheck-plan.log" 2>&1 || { cat "$work/js-typecheck-plan.log"; exit 1; }
  kame -n USE_NODE=typescript@fixture js-typecheck > "$work/js-typecheck-dry.log" 2>&1 || { cat "$work/js-typecheck-dry.log"; exit 1; }
  [[ ! -e tsconfig.json ]]
  ! grep -q '^bun ' "$FAKE_LOG"
  kame USE_NODE=typescript@fixture js-typecheck > "$work/js-typecheck-prepared-config.log" 2>&1 || { cat "$work/js-typecheck-prepared-config.log"; exit 1; }
  cmp prepared/tsconfig.json tsconfig.json
  [[ $(grep -c '^bun <add> <typescript@fixture>$' "$FAKE_LOG") == 1 ]]
  grep -q '^bun <x> <--package> <typescript> <tsc> <--noEmit>$' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if FAIL_NODE_PREP=1 kame USE_NODE=typescript@fixture js-typecheck > "$work/js-typecheck-prep-failure.log" 2>&1; then exit 1; fi
  ! grep -q '<typescript> <tsc>' "$FAKE_LOG"
  unset FAKE_BUN_PREP_FILES
  rm tsconfig.json
  : > "$FAKE_LOG"
  kame --set 'SOURCES_JS=[]' --set 'SOURCES_TS=[]' js-check js-typecheck > "$work/js-typecheck-empty.log" 2>&1 || { cat "$work/js-typecheck-empty.log"; exit 1; }
  ! grep -q '^bun ' "$FAKE_LOG"
)

# Package-created/edited/removed config must be observed after prep, without recompiling unchanged artifacts.
(
  mkdir -p "$work/post-prep-config/source/ts/project" "$work/post-prep-config/source/css" "$work/post-prep-config/source/cljs" "$work/post-prep-config/prepared"
  cd "$work/post-prep-config"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["js" "cljs" "www"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_BUILD = ./out/build
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
PROJECT = "project"
USE_NODE = ["fake-package"]
JS_SERVER_ENTRY = ./source/ts/project/server.ts
PREP_ALL += ["unrelated-fail"]
(include ./sdk/src/km/sdk.kmk)
unrelated-fail :
	false
KM
  printf 'export const example = 1;\n' > source/ts/project/index.ts
  printf 'console.log("server");\n' > source/ts/project/server.ts
  printf 'export default {};\n' > source/css/theme.js
  printf '(def example 1)\n' > source/cljs/example.cljs
  printf '{"dependencies":{}}\n' > prepared/package.json
  printf 'initial lock\n' > prepared/bun.lock
  printf '{"extends":"./tsconfig.base.json","compilerOptions":{"target":"ES2020"}}\n' > prepared/tsconfig.json
  printf '{"compilerOptions":{"strict":true}}\n' > prepared/tsconfig.base.json
  printf '{}\n' > prepared/squint.edn
  export FAKE_BUN_VERSION=fixture-v1
  export FAKE_BUN_PREP_FILES=$PWD/prepared
  outputs=(./out/build/lib/ts/project/index.js ./out/dist/lib/ts/project/index.js
    ./out/dist/www/project.min.js ./out/dist/www/project.js ./out/dist/bin/project-server
    ./out/build/css/theme.css ./out/build/lib/cljs/example.mjs)
  state=out/run/.sdk/js-config.json
  : > "$FAKE_LOG"
  kame do plan "${outputs[@]}" > "$work/post-prep-config-plan.log" 2>&1 || { cat "$work/post-prep-config-plan.log"; exit 1; }
  kame -n "${outputs[@]}" > "$work/post-prep-config-dry.log" 2>&1 || { cat "$work/post-prep-config-dry.log"; exit 1; }
  [[ ! -e "$state" && ! -e package.json ]]
  ! grep -q '^bun ' "$FAKE_LOG"
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-fresh.log" 2>&1 || { cat "$work/post-prep-config-fresh.log"; exit 1; }
  for file in "${outputs[@]}" "$state" out/run/.sdk/bun-version.txt; do [[ -s "$file" ]]; done
  [[ $(cat out/run/.sdk/bun-version.txt) == fixture-v1 ]]
  [[ $(grep -c '^bun <add>' "$FAKE_LOG") == 1 ]]
  builds=$(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG")
  [[ "$builds" == 7 ]]
  grep -Fq 'bun <build> <--external> <*> <./source/ts/project/index.ts>' "$FAKE_LOG"
  python3 - <<'PY'
import hashlib,json,pathlib
records = json.loads(pathlib.Path('out/run/.sdk/js-config.json').read_text())
digests = {row['path']: row['digest'] for row in records}
for path in ('./package.json', './bun.lock', './tsconfig.json', './tsconfig.base.json'):
    assert digests[path] == hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()
assert all(set(row) == {'path', 'digest'} for row in records)
PY
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-repeat.log" 2>&1 || { cat "$work/post-prep-config-repeat.log"; exit 1; }
  [[ $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == "$builds" && $(grep -c '^bun <add>' "$FAKE_LOG") == 2 ]]
  export FAKE_BUN_VERSION=fixture-v2
  kame -j 8 "${outputs[@]}" > "$work/post-prep-tool-version-change.log" 2>&1 || { cat "$work/post-prep-tool-version-change.log"; exit 1; }
  [[ $(cat out/run/.sdk/bun-version.txt) == fixture-v2 && $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == $((builds + 7)) ]]
  builds=$((builds + 7))
  kame -j 8 "${outputs[@]}" > "$work/post-prep-tool-version-repeat.log" 2>&1 || { cat "$work/post-prep-tool-version-repeat.log"; exit 1; }
  [[ $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == "$builds" ]]
  cp -p prepared/tsconfig.base.json timestamp
  printf '{"compilerOptions":{"strict":false}}\n' > prepared/tsconfig.base.json
  touch -r timestamp prepared/tsconfig.base.json
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-edit.log" 2>&1 || { cat "$work/post-prep-config-edit.log"; exit 1; }
  [[ $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == $((builds + 7)) ]]
  builds=$((builds + 7))
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-edit-repeat.log" 2>&1 || { cat "$work/post-prep-config-edit-repeat.log"; exit 1; }
  [[ $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == "$builds" ]]
  # Membership is part of the snapshot too, not just the bytes of previously known files.
  rm prepared/bun.lock
  printf '{"checkJs":true}\n' > prepared/jsconfig.json
  printf '{:elide-imports true}\n' > prepared/squint.edn
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-members.log" 2>&1 || { cat "$work/post-prep-config-members.log"; exit 1; }
  [[ ! -e bun.lock && -e jsconfig.json && $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == $((builds + 7)) ]]
  builds=$((builds + 7))
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-members-repeat.log" 2>&1 || { cat "$work/post-prep-config-members-repeat.log"; exit 1; }
  [[ $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == "$builds" ]]
  # Squint's own config is discovered after the barrier without invalidating unrelated JS/CSS.
  printf '{:elide-imports false}\n' > prepared/squint.edn
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-squint.log" 2>&1 || { cat "$work/post-prep-config-squint.log"; exit 1; }
  [[ $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == $((builds + 1)) ]]
  builds=$((builds + 1))
  before=$(sha256sum "$state" "${outputs[@]}")
  if FAIL_NODE_PREP=1 kame -j 8 "${outputs[@]}" > "$work/post-prep-config-failure.log" 2>&1; then exit 1; fi
  [[ $(sha256sum "$state" "${outputs[@]}") == "$before" && $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == "$builds" ]]
  rm "$state"
  kame -j 8 "${outputs[@]}" > "$work/post-prep-config-missing-state.log" 2>&1 || { cat "$work/post-prep-config-missing-state.log"; exit 1; }
  [[ $(sha256sum "$state" "${outputs[@]}") == "$before" && $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == "$builds" ]]
  rm "$state"
  printf 'external user data\n' > "$work/config-state-external"
  ln -s "$work/config-state-external" "$state"
  if kame -j 8 "${outputs[@]}" > "$work/post-prep-config-state-link.log" 2>&1; then exit 1; fi
  [[ $(cat "$work/config-state-external") == 'external user data' && -L "$state" ]]
  [[ $(grep -Ec '^bun <(build|-e|x)>' "$FAKE_LOG") == "$builds" ]]
)

# Bundle output groups close publication over declared CSS/maps/assets, not directory scans.
(
  mkdir -p "$work/js-sidecars/source/ts/assets/server" "$work/js-sidecars/source/html" "$work/js-sidecars/source/css" "$work/js-sidecars/source/static"
  cd "$work/js-sidecars"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["js" "www" "cloudflare"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_BUILD = ./out/build
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
PROJECT = "assets"
WWW_DIST_PATH = ./out/dist/site
WWW_BUNDLE = :true
JS_BUNDLE_OUTPUT = ./out/dist/site/scripts/app.min.js
JS_BUNDLE_DEBUG_OUTPUT = ./out/dist/site/scripts/app.js
JS_BUNDLE_SIDECARS = [./out/dist/site/scripts/app.min.css ./out/dist/site/scripts/app.min.js.map ./out/dist/site/scripts/app.min.assets/logo.svg]
JS_BUNDLE_DEBUG_SIDECARS = [./out/dist/site/scripts/app.css ./out/dist/site/scripts/app.js.map ./out/dist/site/scripts/app.assets/logo.svg]
JS_SERVER_SIDECARS = [./out/dist/bin/assets-server.map]
JS_BUNDLE_OPTS = ["--sourcemap=external" "--asset-naming=app.min.assets/[name].[ext]"]
JS_BUNDLE_DEBUG_OPTS = ["--sourcemap=external" "--asset-naming=app.assets/[name].[ext]"]
JS_SERVER_OPTS = ["--sourcemap=external"]
(include ./sdk/src/km/sdk.kmk)
KM
  printf 'import "../../css/project.css"; import logo from "../../static/logo.svg"; console.log(logo);\n' > source/ts/assets/index.ts
  printf 'console.log("server");\n' > source/ts/assets/server/index.ts
  printf '<html><head></head><body>assets</body></html>\n' > source/html/index.html
  printf 'body {}\n' > source/css/project.css
  printf '<svg/>\n' > source/static/logo.svg
  export FAKE_BUN_CSS=1 FAKE_BUN_ASSET=1
  : > "$FAKE_LOG"
  kame do plan dist-archive > "$work/js-sidecars-plan.log" 2>&1 || { cat "$work/js-sidecars-plan.log"; exit 1; }
  kame -n dist-archive > "$work/js-sidecars-dry-run.log" 2>&1 || { cat "$work/js-sidecars-dry-run.log"; exit 1; }
  ! grep -Eq '^(bun|wrangler) ' "$FAKE_LOG"
  if kame ./out/dist/site/lib/json/not-present.json > "$work/js-sidecars-missing-source.log" 2>&1; then exit 1; fi
  [[ ! -e out/dist/site/lib/json/not-present.json ]]
  kame -j 8 dist-archive > "$work/js-sidecars.log" 2>&1 || { cat "$work/js-sidecars.log"; exit 1; }
  group=(out/dist/site/scripts/app.min.js out/dist/site/scripts/app.min.css out/dist/site/scripts/app.min.js.map out/dist/site/scripts/app.min.assets/logo.svg)
  for file in "${group[@]}" out/dist/bin/assets-server out/dist/bin/assets-server.map; do [[ -s "$file" ]]; done
  [[ -x out/dist/bin/assets-server ]]
  grep -Fq 'href="scripts/app.min.css"' out/dist/site/index.html
  grep -Fq 'src="scripts/app.min.js"' out/dist/site/index.html
  tar -tzf out/dist/archive/assets.tar.gz > "$work/js-sidecar-members"
  for file in "${group[@]}" out/dist/bin/assets-server.map; do grep -Fxq "${file#out/dist/}" "$work/js-sidecar-members"; done
  ! grep -Eq '^site/scripts/app\.(js|css|assets/)' "$work/js-sidecar-members"
  kame --set 'CLOUDFLARE_COMMAND=["wrangler"]' CLOUDFLARE_PAGES_PATH=./out/dist/site cloudflare-deploy-pages > "$work/js-sidecar-pages.log" 2>&1 || { cat "$work/js-sidecar-pages.log"; exit 1; }
  grep -q '^wrangler <pages> <deploy> <./out/dist/site>' "$FAKE_LOG"
  kame js-bundle-debug > "$work/js-sidecars-debug.log" 2>&1 || { cat "$work/js-sidecars-debug.log"; exit 1; }
  [[ -s out/dist/site/scripts/app.js && -s out/dist/site/scripts/app.css && -s out/dist/site/scripts/app.js.map && -s out/dist/site/scripts/app.assets/logo.svg ]]
  # Return to the original build configuration after Pages-specific CLI overrides.
  kame -j 8 dist js-bundle-debug > "$work/js-sidecars-warm.log" 2>&1 || { cat "$work/js-sidecars-warm.log"; exit 1; }
  builds=$(grep -c '^bun <build>' "$FAKE_LOG")
  kame -j 8 dist js-bundle-debug > "$work/js-sidecars-repeat.log" 2>&1 || { cat "$work/js-sidecars-repeat.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == "$builds" ]]
  rm out/dist/site/scripts/app.min.css
  kame ./out/dist/site/scripts/app.min.js > "$work/js-sidecars-missing.log" 2>&1 || { cat "$work/js-sidecars-missing.log"; exit 1; }
  [[ -s out/dist/site/scripts/app.min.css && $(grep -c '^bun <build>' "$FAKE_LOG") == $((builds + 1)) ]]
  builds=$(grep -c '^bun <build>' "$FAKE_LOG")
  touch source/css/project.css
  kame ./out/dist/site/scripts/app.min.js > "$work/js-sidecars-touch.log" 2>&1 || { cat "$work/js-sidecars-touch.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == "$builds" ]]
  cp -p source/css/project.css css-timestamp
  printf 'body { color: red; }\n' > source/css/project.css
  touch -r css-timestamp source/css/project.css
  kame ./out/dist/site/scripts/app.min.js > "$work/js-sidecars-css-edit.log" 2>&1 || { cat "$work/js-sidecars-css-edit.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == $((builds + 1)) ]]
  # Removing a declared sidecar excludes it from publication, not an ownership claim.
  kame --set 'JS_BUNDLE_SIDECARS=["./out/dist/site/scripts/app.min.css" "./out/dist/site/scripts/app.min.assets/logo.svg"]' --set 'JS_BUNDLE_OPTS=["--asset-naming=app.min.assets/[name].[ext]"]' DIST_FORMATS=gz dist-archive > "$work/js-sidecars-removal.log" 2>&1 || { cat "$work/js-sidecars-removal.log"; exit 1; }
  [[ -s out/dist/site/scripts/app.min.js.map ]]
  tar -tzf out/dist/archive/assets.tar.gz > "$work/js-sidecars-removed-members"
  ! grep -Fxq site/scripts/app.min.js.map "$work/js-sidecars-removed-members"
  before=$(sha256sum "${group[@]}")
  for failure in FAKE_BUN_EXTRA FAKE_BUN_OMIT_CSS FAKE_BUN_LINK FAIL_BUN_AFTER_EMIT; do
    if env "$failure=1" FAKE_BUN_CONTENT=corrupt kame js-bundle > "$work/js-sidecars-$failure.log" 2>&1; then exit 1; fi
    [[ $(sha256sum "${group[@]}") == "$before" ]]
    [[ -z $(find out -type d -name 'app.min.js.*' -print -quit) ]]
  done
  : > "$FAKE_LOG"
  if kame --set 'JS_BUNDLE_SIDECARS=["./outside.css"]' js-bundle > "$work/js-sidecars-outside.log" 2>&1; then exit 1; fi
  [[ ! -e outside.css ]]
  ! grep -q '^bun ' "$FAKE_LOG"
  # A literal bundle sidecar may override WWW's broader CSS copy rule.
  kame do plan --set 'JS_BUNDLE_OUTPUT="./out/dist/site/app.min.js"' --set 'JS_BUNDLE_SIDECARS=["./out/dist/site/lib/css/project.css"]' ./out/dist/site/lib/css/project.css > "$work/js-sidecars-specific.log" 2>&1 || { cat "$work/js-sidecars-specific.log"; exit 1; }
  kame --set 'WWW_BUNDLE_STYLES=["./out/dist/site/scripts/app.min.css" "./out/dist/site/lib/css/project.css"]' www-bundle > "$work/js-sidecars-project-style.log" 2>&1 || { cat "$work/js-sidecars-project-style.log"; exit 1; }
  grep -Fq 'href="lib/css/project.css"' out/dist/site/index.html
  if kame --set 'WWW_BUNDLE_STYLES=["./out/dist/site/undeclared.css"]' www-bundle > "$work/js-sidecars-style-selection.log" 2>&1; then exit 1; fi
  grep -q 'WWW_BUNDLE_STYLES must be declared DIST_ALL files' "$work/js-sidecars-style-selection.log"
  cat >> Makefile.kmk <<'KM'
DIST_ALL += [./out/dist/outside.css]
./out/dist/outside.css : ; [shell: kame]
	"body {}\n"
KM
  : > "$FAKE_LOG"
  if kame --set 'WWW_BUNDLE_STYLES=["./out/dist/outside.css"]' --set 'CLOUDFLARE_COMMAND=["wrangler"]' CLOUDFLARE_PAGES_PATH=./out/dist/site cloudflare-deploy-pages > "$work/js-sidecars-outside-style.log" 2>&1; then exit 1; fi
  grep -q 'requires WWW_BUNDLE_STYLES inside' "$work/js-sidecars-outside-style.log"
  ! grep -q '^wrangler <pages> <deploy>' "$FAKE_LOG"
)

# Debug web pages are opt-in, share page generation, and publish their declared group.
(
  mkdir -p "$work/web-debug/source/ts/debug" "$work/web-debug/source/html" "$work/web-debug/source/css"
  cd "$work/web-debug"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["js" "www" "cloudflare"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_BUILD = ./out/build
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
PROJECT = "debug"
WWW_DIST_PATH = ./out/dist/site
JS_BUNDLE_SIDECARS = [./out/dist/site/debug.min.css]
JS_BUNDLE_DEBUG_OUTPUT = ./out/dist/site/scripts/debug.js
JS_BUNDLE_DEBUG_SIDECARS = [./out/dist/site/scripts/debug.css ./out/dist/site/scripts/debug.js.map]
JS_BUNDLE_DEBUG_OPTS = ["--sourcemap=external"]
CLOUDFLARE_COMMAND = ["wrangler"]
CLOUDFLARE_PAGES_PATH = ./out/dist/site
DIST_FORMATS = "gz"
(include ./sdk/src/km/sdk.kmk)
KM
  printf 'console.log("debug");\n' > source/ts/debug/index.ts
  printf '<html><head>\n<script type="importmap">\n{}\n</script>\n<script type="module">\nimport "source";\n</script>\n</head><body>shared template</body></html>\n' > source/html/index.html
  printf '<html><head></head><body>authored debug page</body></html>\n' > source/html/index.debug.html
  printf 'body {}\n' > source/css/site.css
  : > "$FAKE_LOG"
  if kame www-bundle-debug > "$work/web-debug-mode.log" 2>&1; then exit 1; fi
  grep -q 'enable debug bundle mode' "$work/web-debug-mode.log"
  ! grep -q '^bun ' "$FAKE_LOG"
  debug=(--set WWW_BUNDLE_DEBUG=:true)
  kame do plan "${debug[@]}" www-bundle-debug > "$work/web-debug-plan.log" 2>&1 || { cat "$work/web-debug-plan.log"; exit 1; }
  kame "${debug[@]}" -n www-bundle-debug > "$work/web-debug-dry.log" 2>&1 || { cat "$work/web-debug-dry.log"; exit 1; }
  ! grep -q '^bun ' "$FAKE_LOG"
  [[ ! -d out/dist ]]
  export FAKE_BUN_CSS=1
  kame "${debug[@]}" -j 8 dist-archive > "$work/web-debug-dist.log" 2>&1 || { cat "$work/web-debug-dist.log"; exit 1; }
  page=out/dist/site/index.debug.html
  grep -Fq 'src="scripts/debug.js"' "$page"
  grep -Fq 'href="scripts/debug.css"' "$page"
  grep -q 'shared template' "$page"
  ! grep -Eq 'importmap|import "source"|authored debug page|min.js' "$page"
  grep -q 'importmap' out/dist/site/index.html
  grep '^bun <build> <./source/ts/debug/index.ts> <--bundle>' "$FAKE_LOG" | grep -vq '<--minify>'
  tar -tzf out/dist/archive/debug.tar.gz > "$work/web-debug-members"
  for file in site/index.debug.html site/scripts/debug.js site/scripts/debug.css site/scripts/debug.js.map; do grep -Fxq "$file" "$work/web-debug-members"; done
  kame "${debug[@]}" www-bundle-debug > "$work/web-debug-warm.log" 2>&1 || { cat "$work/web-debug-warm.log"; exit 1; }
  builds=$(grep -c '^bun <build>' "$FAKE_LOG")
  kame "${debug[@]}" www-bundle-debug > "$work/web-debug-repeat.log" 2>&1 || { cat "$work/web-debug-repeat.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == "$builds" ]]
  rm out/dist/site/scripts/debug.js.map
  kame "${debug[@]}" www-bundle-debug > "$work/web-debug-missing.log" 2>&1 || { cat "$work/web-debug-missing.log"; exit 1; }
  [[ -s out/dist/site/scripts/debug.js.map && $(grep -c '^bun <build>' "$FAKE_LOG") == $((builds + 1)) ]]
  kame "${debug[@]}" --set WWW_BUNDLE=:true dist > "$work/web-debug-both.log" 2>&1 || { cat "$work/web-debug-both.log"; exit 1; }
  grep -Fq 'src="debug.min.js"' out/dist/site/index.html
  grep -Fq 'src="scripts/debug.js"' "$page"
  kame "${debug[@]}" --set 'WWW_BUNDLE_DEBUG_STYLES=["./out/dist/site/scripts/debug.css" "./out/dist/site/lib/css/site.css"]' www-bundle-debug > "$work/web-debug-styles.log" 2>&1 || { cat "$work/web-debug-styles.log"; exit 1; }
  grep -Fq 'href="lib/css/site.css"' "$page"
  before=$(sha256sum "$page")
  if kame "${debug[@]}" --set 'WWW_BUNDLE_DEBUG_STYLES=["./out/dist/site/undeclared.css"]' www-bundle-debug > "$work/web-debug-invalid-style.log" 2>&1; then exit 1; fi
  grep -q 'WWW_BUNDLE_DEBUG_STYLES must be declared' "$work/web-debug-invalid-style.log"
  [[ $(sha256sum "$page") == "$before" ]]
  if FAIL_BUN_AFTER_EMIT=1 kame "${debug[@]}" --force www-bundle-debug > "$work/web-debug-compiler-failure.log" 2>&1; then exit 1; fi
  [[ $(sha256sum "$page") == "$before" ]]
  : > "$FAKE_LOG"
  kame "${debug[@]}" cloudflare-deploy-pages > "$work/web-debug-pages.log" 2>&1 || { cat "$work/web-debug-pages.log"; exit 1; }
  grep -q '^wrangler <pages> <deploy> <./out/dist/site>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if kame "${debug[@]}" JS_BUNDLE_DEBUG_OUTPUT=./out/dist/outside.js --set 'JS_BUNDLE_DEBUG_SIDECARS=["./out/dist/outside.css"]' --set 'JS_BUNDLE_DEBUG_OPTS=[]' cloudflare-deploy-pages > "$work/web-debug-outside.log" 2>&1; then exit 1; fi
  grep -q 'requires JS_BUNDLE_DEBUG_OUTPUT inside' "$work/web-debug-outside.log"
  ! grep -q '^wrangler <pages> <deploy>' "$FAKE_LOG"
  cat >> Makefile.kmk <<'KM'
DIST_ALL += [./out/dist/outside-style.css]
./out/dist/outside-style.css : ; [shell: kame]
	"body {}\n"
KM
  : > "$FAKE_LOG"
  if kame "${debug[@]}" --set 'WWW_BUNDLE_DEBUG_STYLES=["./out/dist/outside-style.css"]' cloudflare-deploy-pages > "$work/web-debug-outside-style.log" 2>&1; then exit 1; fi
  grep -q 'requires WWW_BUNDLE_DEBUG_STYLES inside' "$work/web-debug-outside-style.log"
  ! grep -q '^wrangler <pages> <deploy>' "$FAKE_LOG"
  kame dist-archive > "$work/web-debug-disabled.log" 2>&1 || { cat "$work/web-debug-disabled.log"; exit 1; }
  grep -q 'authored debug page' "$page"
  tar -tzf out/dist/archive/debug.tar.gz > "$work/web-debug-disabled-members"
  ! grep -q '^site/scripts/debug\.' "$work/web-debug-disabled-members"
  [[ -s out/dist/site/scripts/debug.js ]]
)

# Pages defaults inherit the selected web root; explicit overrides and no-www fallback remain usable.
(
  mkdir -p "$work/pages-defaults/source/html" "$work/pages-standalone"
  cd "$work/pages-defaults"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["www" "cloudflare"]
SDK_CONFIGS = []
PATH_SRC = ./source
PATH_BUILD = ./out/build
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
WWW_DIST_PATH = ./out/dist/custom-site
CLOUDFLARE_COMMAND = ["wrangler"]
(include ./sdk/src/km/sdk.kmk)
KM
  printf '<html><head></head><body>configured root</body></html>\n' > source/html/index.html
  : > "$FAKE_LOG"
  kame -n cloudflare-deploy-pages > "$work/pages-defaults-dry.log" 2>&1 || { cat "$work/pages-defaults-dry.log"; exit 1; }
  ! grep -Eq '^(wrangler|tidy) ' "$FAKE_LOG"
  kame cloudflare-deploy-pages > "$work/pages-defaults.log" 2>&1 || { cat "$work/pages-defaults.log"; exit 1; }
  [[ -s out/dist/custom-site/index.html && ! -d out/dist/www ]]
  grep -q '^wrangler <pages> <deploy> <./out/dist/custom-site>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  kame CLOUDFLARE_PAGES_PATH=./out/dist cloudflare-deploy-pages > "$work/pages-defaults-explicit.log" 2>&1 || { cat "$work/pages-defaults-explicit.log"; exit 1; }
  grep -q '^wrangler <pages> <deploy> <./out/dist>' "$FAKE_LOG"
  printf 'unmanaged\n' > out/dist/custom-site/stale.txt
  : > "$FAKE_LOG"
  if kame cloudflare-deploy-pages > "$work/pages-defaults-stale.log" 2>&1; then exit 1; fi
  grep -q 'Pages directory must contain exactly' "$work/pages-defaults-stale.log"
  [[ $(cat out/dist/custom-site/stale.txt) == unmanaged ]]
  ! grep -q '^wrangler <pages> <deploy>' "$FAKE_LOG"
  cd "$work/pages-standalone"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["cloudflare"]
SDK_CONFIGS = []
PATH_DIST = ./out/dist
DIST_ALL = [./out/dist/www/index.html]
CLOUDFLARE_COMMAND = ["wrangler"]
(include ./sdk/src/km/sdk.kmk)
./out/dist/www/index.html : ; [shell: kame]
	"<html>standalone Pages</html>\n"
KM
  : > "$FAKE_LOG"
  kame cloudflare-deploy-pages > "$work/pages-standalone.log" 2>&1 || { cat "$work/pages-standalone.log"; exit 1; }
  grep -q '^wrangler <pages> <deploy> <./out/dist/www>' "$FAKE_LOG"
)

# Secrets use a fake producer and an exact-byte environment consumer.
cat > fake-secrets <<'SH'
#!/usr/bin/env bash
[[ $# == 2 && "$1" == get && "$2" == 'fake key;not-code' ]] || exit 19
printf 'retrieved\n' >> fake-secret-requests
printf ' leading\t"$HOME";$(false)\ntrailing \n\n'
[[ ${FAIL_SECRET:-0} == 0 ]] || exit 17
SH
chmod +x fake-secrets
cat >> Makefile.kmk <<'KM'
secret-consumer : secrets-prep
	:env $SECRETS_ENV bash ./secret-consumer.sh
KM
cat > secret-consumer.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
expected=$' leading\t"$HOME";$(false)\ntrailing \n'
[[ "$SDK_SECRET" == "$expected" ]]
printf 'consumed\n' > secret-consumed
SH
before=$(wc -l < "$FAKE_LOG")
kame -n --set 'SDK_MODULES=["secrets"]' secret-consumer > "$work/dry-secrets.log" 2>&1 || { cat "$work/dry-secrets.log"; exit 1; }
kame do plan --set 'SDK_MODULES=["secrets"]' secrets-export > "$work/plan-secrets.log" 2>&1 || { cat "$work/plan-secrets.log"; exit 1; }
kame -n --set 'SDK_MODULES=["tools"]' USE_TOOLS=multiplex prep > "$work/dry-tools.log" 2>&1 || { cat "$work/dry-tools.log"; exit 1; }
kame -n --set 'SDK_MODULES=["release"]' release > "$work/dry-release.log" 2>&1 || { cat "$work/dry-release.log"; exit 1; }
[[ ! -e fake-secret-requests && ! -e secret-consumed && ! -e out/run/secrets.env ]]
[[ $(wc -l < "$FAKE_LOG") == "$before" ]]
kame --set 'SDK_MODULES=["secrets"]' secret-consumer > "$work/secrets.log" 2>&1 || { cat "$work/secrets.log"; exit 1; }
[[ -f secret-consumed ]]
rm -f fake-secret-requests
if kame --set 'SDK_MODULES=["secrets"]' --set 'SECRETS_EXPORTS=["BAD-NAME": "key"]' secret-consumer > "$work/secrets-invalid-name.log" 2>&1; then exit 1; fi
[[ ! -e fake-secret-requests ]]
rm secret-consumed
if FAIL_SECRET=1 kame --set 'SDK_MODULES=["secrets"]' secret-consumer > "$work/secrets-failure.log" 2>&1; then exit 1; fi
[[ ! -e secret-consumed ]]
! grep -q 'leading' "$work/secrets.log"
! grep -q 'leading' "$work/secrets-failure.log"
kame --set 'SDK_MODULES=["secrets"]' secrets-export > "$work/export.log" 2>&1 || { cat "$work/export.log"; exit 1; }
[[ $(stat -c %a out/run/secrets.env) == 600 ]]
bash -c 'source out/run/secrets.env; bash ./secret-consumer.sh'

# No real Git tag/push or rsync: the fake binaries record ordering and gates.
printf '1.2.3\n' > VERSION
revision=$(printf '%040d' 1)
for gate in check test dist; do
  : > "$FAKE_LOG"
  if FAIL_GATE=$gate kame --set 'SDK_MODULES=["py" "js" "release"]' RELEASE_REVISION="$revision" RELEASE_DEPLOY_URI=fake:destination release > "$work/release-$gate.log" 2>&1; then cat "$work/release-$gate.log"; exit 1; fi
  ! grep -Eq '^git <(tag|push)>|^rsync' "$FAKE_LOG"
done
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["py" "js" "release"]' RELEASE_REVISION="$revision" RELEASE_DEPLOY_URI=fake:destination release > "$work/release.log" 2>&1 || { cat "$work/release.log"; exit 1; }
grep -q "^git <tag> <--> <v1.2.3> <$revision>" "$FAKE_LOG"
grep -q '^rsync' "$FAKE_LOG"
! grep -q stale "$FAKE_LOG"
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["py" "js" "release"]' RELEASE_REMOTE=fixture-remote RELEASE_REVISION="$revision" RELEASE_DEPLOY_URI=fake:direct release-deploy > "$work/release-direct.log" 2>&1 || { cat "$work/release-direct.log"; exit 1; }
grep -q '^git <remote> <get-url> <--push> <--> <fixture-remote>' "$FAKE_LOG"
grep -q '^rsync .*<fake:direct>' "$FAKE_LOG"
! grep -Eq '^git <(tag|push)>' "$FAKE_LOG"

# Source synchronization and cleanup preserve Terraform state and other files.
mkdir -p source/tf out/run/terraform/staging/.terraform
printf 'resource "fake" "one" {}\n' > source/tf/main.tf
printf 'state\n' > out/run/terraform/staging/terraform.tfstate
printf 'keep\n' > out/run/terraform/staging/unrelated.txt
kame --set 'SDK_MODULES=["tf"]' tf-plan workspace=staging > "$work/tf.log" 2>&1 || { cat "$work/tf.log"; exit 1; }
cmp source/tf/main.tf out/run/terraform/staging/main.tf
grep -q '<workspace> <select> <staging>' "$FAKE_LOG"
rm source/tf/main.tf
printf 'new\n' > source/tf/new.tf
kame --set 'SDK_MODULES=["tf"]' tf-plan workspace=staging > "$work/tf-new.log" 2>&1 || { cat "$work/tf-new.log"; exit 1; }
[[ ! -e out/run/terraform/staging/main.tf && -f out/run/terraform/staging/new.tf ]]
kame --set 'SDK_MODULES=["tf"]' tf-clean workspace=staging > "$work/tf-clean.log" 2>&1 || { cat "$work/tf-clean.log"; exit 1; }
[[ ! -e out/run/terraform/staging/new.tf && -s out/run/terraform/staging/terraform.tfstate && -s out/run/terraform/staging/unrelated.txt && -d out/run/terraform/staging/.terraform ]]
if kame --set 'SDK_MODULES=["tf"]' tf-clean workspace=../escape > "$work/tf-unsafe.log" 2>&1; then exit 1; fi
if kame --set 'SDK_MODULES=[]' PATH_RUN=./source help > "$work/unsafe-root.log" 2>&1; then exit 1; fi

# Terraform operations share typed context; no real CLI/backend/authentication runs.
(
  mkdir -p "$work/tf-operations/source/tf" "$work/tf-operations/backend" "$work/tf-operations/vars"
  cd "$work/tf-operations"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["tf" "mise"]
SDK_CONFIGS = []
USE_TOOLS = []
PATH_SRC = ./source
PATH_RUN = ./out/run
TF_RUN_PATH = "./out/terraform work"
MISE_BIN = ./fake-tools/mise
TF_BIN = "custom-terraform"
NO_INTERACTIVE = "1"
TF_BACKEND_FILES = [./backend/base.hcl "./backend/later layer.hcl"]
TF_BACKEND_CONFIG = ["path=state/final.tfstate"]
TF_VAR_FILES = ["./vars/base values.tfvars" ./vars/override.tfvars]
TF_ENV = [SDK_TF_CONTEXT: "fixture" AWS_PROFILE: "fixture-profile" AWS_REGION: "fixture-region" AWS_ENDPOINT_URL: "https://example.invalid" TF_VAR_mode: "fixture" TF_WORKSPACE: "record-wrong"]
TF_SHELL = [(abspath ./shell-probe) "literal;$(touch SHELL-PWNED)"]
(include ./sdk/src/km/sdk.kmk)
KM
  mkdir fake-tools
  ln -s "$FAKE_BIN/mise" fake-tools/mise
  printf '[tools]\n' > mise.toml
  printf '# fresh\nterraform { required_version = ">= 1.5" }\n' > source/tf/main.tf
  printf 'variable "name" { type = string }\n' > source/tf/variables.tf
  printf 'terraform {\n  backend "local" {}\n}\n' > source/tf/backend.tf
  printf 'name = "auto"\n' > source/tf/default.auto.tfvars
  printf 'path = "state/base.tfstate"\n' > backend/base.hcl
  printf 'path = "state/later.tfstate"\n' > 'backend/later layer.hcl'
  printf 'name = "base"\n' > 'vars/base values.tfvars'
  printf 'name = "override"\n' > vars/override.tfvars
  export TF_REQUIRE_INIT=1 TF_WORKSPACE=caller-wrong FAKE_MISE_TF_WORKSPACE=wrapper-wrong TF_EXPECT_SOURCE='# fresh'
  for task in tf-init tf-reinit; do
    : > "$FAKE_LOG"
    kame "$task" workspace=staging > "$work/$task.log" 2>&1 || { cat "$work/$task.log"; exit 1; }
    grep -Fq "<-backend-config=$PWD/backend/base.hcl> <-backend-config=$PWD/backend/later layer.hcl> <-backend-config=path=state/final.tfstate>" "$FAKE_LOG"
    grep -q '<workspace> <select> <-or-create> <staging>' "$FAKE_LOG"
    grep -q '^tf-context <unset> <fixture-profile> <fixture-region> <https://example.invalid> <fixture>$' "$FAKE_LOG"
    ! grep -q -- '-migrate-state' "$FAKE_LOG"
    if [[ "$task" == tf-reinit ]]; then grep -q '<init> <-reconfigure> <-input=false>' "$FAKE_LOG"; fi
  done
  root='out/terraform work/staging'
  mkdir -p "$root/.terraform/providers"
  printf 'backend state\n' > "$root/terraform.tfstate"
  printf 'provider data\n' > "$root/.terraform/providers/keep"
  printf 'unmanaged\n' > "$root/unrelated.txt"
  for task in tf-plan tf-destroy-plan tf-apply tf-destroy tf-refresh tf-list tf-output tf-schema; do
    printf '# %s\nterraform { required_version = ">= 1.5" }\n' "$task" > source/tf/main.tf
    TF_EXPECT_SOURCE=$(head -n 1 source/tf/main.tf)
    : > "$FAKE_LOG"
    kame "$task" workspace=staging > "$work/operations-$task.log" 2>&1 || { cat "$work/operations-$task.log"; exit 1; }
    cmp source/tf/main.tf "$root/main.tf"
    grep -q '<workspace> <select> <staging>' "$FAKE_LOG"
    grep -q '^tf-context <unset> <fixture-profile> <fixture-region> <https://example.invalid> <fixture>$' "$FAKE_LOG"
    [[ $(cat "$root/terraform.tfstate") == 'backend state' && -s "$root/.terraform/providers/keep" ]]
    case "$task" in
      tf-plan|tf-destroy-plan|tf-apply|tf-destroy|tf-refresh)
        grep -Fq "<-var-file=$PWD/vars/base values.tfvars> <-var-file=$PWD/vars/override.tfvars>" "$FAKE_LOG"
        grep -q '<-input=false>' "$FAKE_LOG"
        ! grep -q -- '-auto-approve' "$FAKE_LOG"
        ;;
    esac
    case "$task" in
      tf-destroy-plan) grep -q '<plan> <-destroy>' "$FAKE_LOG" ;;
      tf-refresh) grep -q '<apply> <-refresh-only>' "$FAKE_LOG" ;;
      tf-schema) grep -q '<providers> <schema> <-json>' "$FAKE_LOG" ;;
    esac
  done
  : > "$FAKE_LOG"
  address='example_object.item["literal;$(touch IMPORT-PWNED)"]'
  resource='id with spaces;$(touch IMPORT-PWNED)'
  kame --set 'TF_IMPORT=[address: "example_object.item[\"literal;$(touch IMPORT-PWNED)\"]" id: "id with spaces;$(touch IMPORT-PWNED)"]' tf-import workspace=staging > "$work/tf-import.log" 2>&1 || { cat "$work/tf-import.log"; exit 1; }
  grep -Fq "<$address> <$resource>" "$FAKE_LOG"
  [[ ! -e IMPORT-PWNED && ! -e "$root/IMPORT-PWNED" ]]
  kame tf-import workspace=staging address=example_object.item id=fixture-id > "$work/tf-import-simple.log" 2>&1 || { cat "$work/tf-import-simple.log"; exit 1; }
  : > "$FAKE_LOG"
  if kame tf-import workspace=staging address=-bad id=fixture > "$work/tf-import-invalid.log" 2>&1; then exit 1; fi
  ! grep -q '^custom-terraform ' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if kame tf-unlock workspace=staging lock=fixture-lock > "$work/tf-unlock-confirmation.log" 2>&1; then exit 1; fi
  ! grep -q '^custom-terraform ' "$FAKE_LOG"
  kame tf-unlock workspace=staging lock=fixture-lock force=yes > "$work/tf-unlock.log" 2>&1 || { cat "$work/tf-unlock.log"; exit 1; }
  grep -q '<force-unlock> <-force> <fixture-lock>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  kame NO_INTERACTIVE=0 tf-unlock workspace=staging lock=fixture-lock > "$work/tf-unlock-interactive-contract.log" 2>&1 || { cat "$work/tf-unlock-interactive-contract.log"; exit 1; }
  grep -q '<force-unlock> <fixture-lock>' "$FAKE_LOG"
  ! grep -q '<-force>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if FAIL_TF_SELECT=1 kame tf-plan workspace=staging > "$work/tf-select-failure.log" 2>&1; then exit 1; fi
  ! grep -q '<plan>' "$FAKE_LOG"
  grep -q 'run kame tf-init workspace=staging explicitly' "$work/tf-select-failure.log"
  : > "$FAKE_LOG"
  if FAIL_TF_OP=plan kame tf-plan workspace=staging > "$work/tf-operation-failure.log" 2>&1; then exit 1; fi
  [[ $(grep -c '^custom-terraform .*<plan>' "$FAKE_LOG") == 1 ]]
  ! grep -q '<init>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if kame tf-plan workspace=uninitialized > "$work/tf-missing-init.log" 2>&1; then exit 1; fi
  ! grep -q '<plan>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if FAIL_TF_OP=init kame tf-init workspace=staging > "$work/tf-init-failure.log" 2>&1; then exit 1; fi
  ! grep -q '<workspace>' "$FAKE_LOG"
  cat > shell-probe <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ "$PWD" == "$TF_TEST_PROJECT/out/terraform work/staging" && "$TF_WORKSPACE" == staging ]]
[[ "$PYTHONPATH" == "$TF_TEST_PROJECT/source/py"* && "$AWS_PROFILE" == fixture-profile ]]
[[ "$1" == 'literal;$(touch SHELL-PWNED)' ]]
SH
  chmod +x shell-probe
  TF_TEST_PROJECT=$PWD kame tf-shell workspace=staging > "$work/tf-shell-context.log" 2>&1 || { cat "$work/tf-shell-context.log"; exit 1; }
  [[ ! -e SHELL-PWNED && ! -e "$root/SHELL-PWNED" ]]
  : > "$FAKE_LOG"
  kame tf-output workspace=staging format=json > "$work/tf-output-json.log" 2>&1 || { cat "$work/tf-output-json.log"; exit 1; }
  grep -q '<output> <-json>' "$FAKE_LOG"
  # Logging is opt-in, private, failure-preserving and excludes export payloads.
  operation_log="$root/.sdk-operations.log"
  [[ ! -e "$operation_log" ]]
  FAKE_TF_MESSAGES=1 kame --set 'TF_LOG_OPERATIONS=:true' tf-plan workspace=staging > "$work/tf-logged-plan.log" 2>&1 || { cat "$work/tf-logged-plan.log"; exit 1; }
  for message in 'fake operation stdout' 'fake operation stderr'; do
    grep -Fq "$message" "$operation_log"
    grep -Fq "$message" "$work/tf-logged-plan.log"
  done
  grep -Fq '[sdk-terraform operation status=0]' "$operation_log"
  ! grep -q 'fixture-profile\|fixture-region\|fixture-key\|<-var-file' "$operation_log"
  ROOT=$root python3 - <<'PY'
import os
from pathlib import Path
assert (Path(os.environ["ROOT"]) / ".sdk-operations.log").stat().st_mode & 0o777 == 0o600
PY
  chmod 644 "$operation_log"
  kame TF_LOG_OPERATIONS=1 tf-init workspace=staging > "$work/tf-logged-init.log" 2>&1 || { cat "$work/tf-logged-init.log"; exit 1; }
  grep -Fq '[sdk-terraform init status=0]' "$operation_log"
  grep -Fq 'fake operation stdout' "$operation_log"
  [[ $(stat -c %a "$operation_log") == 600 ]]
  : > "$FAKE_LOG"
  if FAIL_TF_SELECT=1 kame TF_LOG_OPERATIONS=1 tf-plan workspace=staging > "$work/tf-logged-selection-failure.log" 2>&1; then exit 1; fi
  grep -Fq '[sdk-terraform select status=37]' "$operation_log"
  grep -q 'status 37' "$work/tf-logged-selection-failure.log"
  ! grep -q '<plan>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  if FAIL_TF_OP=plan kame TF_LOG_OPERATIONS=1 tf-plan workspace=staging > "$work/tf-logged-operation-failure.log" 2>&1; then exit 1; fi
  grep -Fq '[sdk-terraform operation status=36]' "$operation_log"
  grep -q 'status 36' "$work/tf-logged-operation-failure.log"
  grep -q 'fake partial output' "$operation_log"
  [[ $(grep -c '^custom-terraform .*<plan>' "$FAKE_LOG") == 1 ]]
  ! grep -q '<init>' "$FAKE_LOG"
  mv "$operation_log" "$root/operation-log.saved"
  for kind in symlink hardlink directory fifo; do
    case "$kind" in
      symlink) ln -s operation-log.saved "$operation_log" ;;
      hardlink) ln "$root/operation-log.saved" "$operation_log" ;;
      directory) mkdir "$operation_log" ;;
      fifo) mkfifo "$operation_log" ;;
    esac
    : > "$FAKE_LOG"
    if kame TF_LOG_OPERATIONS=1 tf-plan workspace=staging > "$work/tf-log-invalid-$kind.log" 2>&1; then exit 1; fi
    ! grep -q '^custom-terraform ' "$FAKE_LOG"
    grep -q 'operation logging failed' "$work/tf-log-invalid-$kind.log"
    if [[ "$kind" == directory ]]; then rmdir "$operation_log"; else rm "$operation_log"; fi
  done
  mv "$root/operation-log.saved" "$operation_log"
  cp "$operation_log" fixture-operations.log
  # Cancellation, producer death and concurrent append keep the log truthful.
  mkdir -p log-probe
  printf 'probe\n' > log-probe/.sdk-operations.log
  chmod 600 log-probe/.sdk-operations.log
  probe_log=$PWD/log-probe/.sdk-operations.log
  log_helper="$sdk/src/km/sdk/tf/tf-log.py"
  cat > slow-command <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$$" > "$SLOW_PID"
printf 'slow start\n'
printf 'slow stderr\n' >&2
exec sleep 30
SH
  chmod +x slow-command
  cat > emit-lines <<'SH'
#!/usr/bin/env bash
for i in $(seq 1 200); do printf 'line-%s-%s\n' "$TAG" "$i"; done
SH
  chmod +x emit-lines
  SLOW_PID=$PWD/slow.pid python3 "$log_helper" "$probe_log" operation ./slow-command > "$work/tf-log-cancel.log" 2>&1 &
  logger=$!
  for _ in $(seq 1 100); do [[ -s slow.pid ]] && break; sleep 0.05; done
  [[ -s slow.pid ]]
  kill -TERM "$logger"
  if wait "$logger"; then exit 1; fi
  ! kill -0 "$(cat slow.pid)" 2>/dev/null
  grep -Fq '[sdk-terraform operation]' "$probe_log"
  grep -Fq 'slow start' "$probe_log"
  ! grep -q 'status=' "$probe_log"
  grep -q 'operation logging interrupted' "$work/tf-log-cancel.log"
  # The interrupted file stays appendable: a later run records its own phase.
  TAG=recovery python3 "$log_helper" "$probe_log" operation ./emit-lines > /dev/null 2>&1 || exit 1
  [[ $(grep -c 'status=' "$probe_log") == 1 ]]
  grep -Fq '[sdk-terraform operation status=0]' "$probe_log"
  [[ $(grep -c 'line-recovery' "$probe_log") == 200 ]]
  : > "$probe_log"
  rm -f slow.pid
  SLOW_PID=$PWD/slow.pid python3 "$log_helper" "$probe_log" operation ./slow-command > "$work/tf-log-killed.log" 2>&1 &
  logger=$!
  for _ in $(seq 1 100); do [[ -s slow.pid ]] && break; sleep 0.05; done
  [[ -s slow.pid ]]
  kill -KILL "$(cat slow.pid)"
  if wait "$logger"; then exit 1; fi
  grep -Fq '[sdk-terraform operation status=137]' "$probe_log"
  : > "$probe_log"
  TAG=alpha python3 "$log_helper" "$probe_log" operation ./emit-lines > /dev/null 2>&1 &
  TAG=beta python3 "$log_helper" "$probe_log" operation ./emit-lines > /dev/null 2>&1 &
  wait
  [[ $(grep -c 'status=0' "$probe_log") == 2 ]]
  [[ $(grep -c 'line-alpha' "$probe_log") == 200 && $(grep -c 'line-beta' "$probe_log") == 200 ]]
  [[ $(stat -c %a "$probe_log") == 600 ]]
  : > "$FAKE_LOG"
  kame --set 'TF_LOG_OPERATIONS=:true' -n tf-plan workspace=log-dry-run > "$work/tf-log-dry-run.log" 2>&1 || { cat "$work/tf-log-dry-run.log"; exit 1; }
  [[ ! -e 'out/terraform work/log-dry-run' ]]
  ! grep -Eq '^(custom-terraform|mise) ' "$FAKE_LOG"
  # Explicit live-state export files: private, quoted, validated and failure-safe.
  for name in outputs.json outputs.sh providers.json .sdk-operations.log; do
    printf 'reserved source must not replace export\n' > "source/tf/$name"
  done
  python3 - <<'PY'
import json
from pathlib import Path
payload = "quotes ' \" ;$(touch EXPORT-PWNED) `touch EXPORT-PWNED`\nsecond line\tend"
values = {"text": payload, "number": 3, "flag": True, "nothing": None,
          "nested": {"items": [1, "two"]}, "PATH": "/fixture/not-a-path"}
data = {name: {"sensitive": False, "type": "dynamic", "value": value} for name, value in values.items()}
data["secret"] = {"sensitive": True, "type": "string", "value": "fake-sensitive-marker"}
Path("fixture-outputs.json").write_text(json.dumps(data), encoding="utf-8")
for name, text in {
    "malformed": "{partial",
    "array": "[]",
    "duplicate": '{"a":1,"a":2}',
    "record": '{"a":{"value":"x"}}',
    "marker": '{"a":{"sensitive":"no","type":"string","value":"x"}}',
    "name": '{"bad-name":{"sensitive":false,"type":"string","value":"x"}}',
    "nul": '{"a":{"sensitive":false,"type":"string","value":"\\u0000"}}',
    "nonfinite": '{"a":{"sensitive":false,"type":"number","value":NaN}}',
    "precision": '{"a":{"sensitive":false,"type":"number","value":0.1234567890123456789}}',
    "overflow": '{"a":{"sensitive":false,"type":"number","value":1e999}}',
}.items():
    Path(f"fixture-invalid-{name}.json").write_text(text, encoding="utf-8")
PY
  FAKE_TF_JSON=$PWD/fixture-outputs.json kame --set 'TF_LOG_OPERATIONS=:true' tf-export workspace=staging > "$work/tf-export.log" 2>&1 || { cat "$work/tf-export.log"; exit 1; }
  cmp fixture-operations.log "$operation_log"
  ! grep -q 'fake-sensitive-marker' "$operation_log"
  ! grep -q 'fake-sensitive-marker\|quotes.*touch' "$work/tf-export.log"
  cmp fixture-outputs.json "$root/outputs.json"
  ROOT=$root python3 - <<'PY'
import os
from pathlib import Path
root = Path(os.environ["ROOT"])
for name in ("outputs.json", "outputs.sh"):
    assert (root / name).stat().st_mode & 0o777 == 0o600
assert "TF_OUTPUT_secret" not in (root / "outputs.sh").read_text()
assert not list(root.glob(".sdk-tf-export-*"))
PY
  bash -c 'set -eu; source "$1/outputs.sh"; python3 - <<'"'"'PY'"'"'
import json, os
from pathlib import Path
data = json.loads(Path("fixture-outputs.json").read_text())
for name, output in data.items():
    if output["sensitive"]:
        assert "TF_OUTPUT_" + name not in os.environ
    else:
        value = os.environ["TF_OUTPUT_" + name]
        assert value == output["value"] if isinstance(output["value"], str) else json.loads(value) == output["value"]
assert os.environ["PATH"] != "/fixture/not-a-path"
PY
' sdk-export-probe "$root"
  [[ ! -e EXPORT-PWNED && ! -e "$root/EXPORT-PWNED" ]]
  : > "$FAKE_LOG"
  FAKE_TF_JSON=$PWD/fixture-outputs.json kame tf-export workspace=staging > "$work/tf-export-repeat.log" 2>&1 || { cat "$work/tf-export-repeat.log"; exit 1; }
  [[ $(grep -c '^custom-terraform .*<output>' "$FAKE_LOG") == 1 ]]
  cp "$root/outputs.json" fixture-previous.json
  cp "$root/outputs.sh" fixture-previous.sh
  for invalid in fixture-invalid-*.json; do
    if FAKE_TF_JSON=$PWD/$invalid kame tf-export workspace=staging > "$work/tf-export-invalid.log" 2>&1; then exit 1; fi
    cmp fixture-previous.json "$root/outputs.json"
    cmp fixture-previous.sh "$root/outputs.sh"
  done
  for failure in output workspace; do
    if FAIL_TF_OP=$failure kame tf-export workspace=staging > "$work/tf-export-failure.log" 2>&1; then exit 1; fi
    cmp fixture-previous.json "$root/outputs.json"
    cmp fixture-previous.sh "$root/outputs.sh"
  done
  mv "$root/outputs.sh" "$root/outputs.saved"
  ln -s outputs.saved "$root/outputs.sh"
  : > "$FAKE_LOG"
  if kame tf-export workspace=staging > "$work/tf-export-symlink.log" 2>&1; then exit 1; fi
  ! grep -q '^custom-terraform ' "$FAKE_LOG"
  [[ -L "$root/outputs.sh" ]]
  rm "$root/outputs.sh"
  ln "$root/outputs.saved" "$root/outputs.sh"
  if kame tf-export workspace=staging > "$work/tf-export-hardlink.log" 2>&1; then exit 1; fi
  rm "$root/outputs.sh"
  mv "$root/outputs.saved" "$root/outputs.sh"
  kame tf-export workspace=staging kind=schema > "$work/tf-export-schema.log" 2>&1 || { cat "$work/tf-export-schema.log"; exit 1; }
  ROOT=$root python3 - <<'PY'
import json, os
from pathlib import Path
path = Path(os.environ["ROOT"]) / "providers.json"
assert json.loads(path.read_text()) == {"format_version": "1.0", "provider_schemas": {}}
assert path.stat().st_mode & 0o777 == 0o600
PY
  cp "$root/providers.json" fixture-schema.json
  if FAKE_TF_JSON=$PWD/fixture-outputs.json kame tf-export workspace=staging kind=schema > "$work/tf-export-schema-invalid.log" 2>&1; then exit 1; fi
  cmp fixture-schema.json "$root/providers.json"
  if FAIL_TF_OP=providers kame tf-export workspace=staging kind=schema > "$work/tf-export-schema-failure.log" 2>&1; then exit 1; fi
  cmp fixture-schema.json "$root/providers.json"
  : > "$FAKE_LOG"
  kame do plan tf-export > "$work/tf-export-plan.log" 2>&1 || { cat "$work/tf-export-plan.log"; exit 1; }
  kame -n tf-export workspace=staging > "$work/tf-export-dry-run.log" 2>&1 || { cat "$work/tf-export-dry-run.log"; exit 1; }
  kame -n tf-export workspace=export-dry-run > "$work/tf-export-fresh-dry-run.log" 2>&1 || { cat "$work/tf-export-fresh-dry-run.log"; exit 1; }
  [[ ! -e 'out/terraform work/export-dry-run' ]]
  ! grep -Eq '^(custom-terraform|mise) ' "$FAKE_LOG"
  : > "$FAKE_LOG"
  kame --set 'TF_FLAGS=["-lock-timeout=3s"]' tf-plan workspace=staging > "$work/tf-operation-flags.log" 2>&1 || { cat "$work/tf-operation-flags.log"; exit 1; }
  grep -Fq "<-var-file=$PWD/vars/override.tfvars> <-lock-timeout=3s>" "$FAKE_LOG"
  : > "$FAKE_LOG"
  kame --set 'TF_GLOBAL_FLAGS=["-chdir=./source/tf"]' --set 'TF_FLAGS=["-json"]' tf-info > "$work/tf-global-flags.log" 2>&1 || { cat "$work/tf-global-flags.log"; exit 1; }
  grep -q '^custom-terraform <-chdir=./source/tf> <version> <-json>' "$FAKE_LOG"
  for task in tf-fmt tf-lint; do
    : > "$FAKE_LOG"
    kame --set 'TF_FLAGS=["-diff"]' "$task" > "$work/$task-context.log" 2>&1 || { cat "$work/$task-context.log"; exit 1; }
    grep -q '<fmt> .*<-diff> <./source/tf>' "$FAKE_LOG"
    ! grep -q '<workspace>' "$FAKE_LOG"
  done
  mv backend/base.hcl backend/base-unavailable.hcl
  : > "$FAKE_LOG"
  if kame tf-reinit workspace=staging > "$work/tf-missing-backend.log" 2>&1; then exit 1; fi
  ! grep -q '^custom-terraform ' "$FAKE_LOG"
  mv backend/base-unavailable.hcl backend/base.hcl
  mv source source-unavailable
  : > "$FAKE_LOG"
  kame --set 'TF_FLAGS=["-json"]' tf-info > "$work/tf-info.log" 2>&1 || { cat "$work/tf-info.log"; exit 1; }
  grep -q '<version> <-json>' "$FAKE_LOG"
  ! grep -q '<workspace>' "$FAKE_LOG"
  mv source-unavailable source
  : > "$FAKE_LOG"
  kame do plan tf-destroy-plan > "$work/tf-operations-plan.log" 2>&1 || { cat "$work/tf-operations-plan.log"; exit 1; }
  kame -n tf-plan workspace=staging > "$work/tf-operations-dry-run.log" 2>&1 || { cat "$work/tf-operations-dry-run.log"; exit 1; }
  ! grep -Eq '^(custom-terraform|mise) ' "$FAKE_LOG"
  kame tf-clean workspace=staging > "$work/tf-operations-clean.log" 2>&1 || { cat "$work/tf-operations-clean.log"; exit 1; }
  [[ ! -e "$root/main.tf" && ! -e "$root/default.auto.tfvars" && -s "$root/terraform.tfstate" && -s "$root/unrelated.txt" && -s "$root/.terraform/providers/keep" ]]
  cmp fixture-previous.json "$root/outputs.json"
  cmp fixture-previous.sh "$root/outputs.sh"
  cmp fixture-schema.json "$root/providers.json"
  cmp fixture-operations.log "$operation_log"
)

# Configured package-manager defaults apply to direct installs as well as prep.
(
  mkdir -p "$work/tool-manager-defaults"
  cd "$work/tool-manager-defaults"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["tools"]
SDK_CONFIGS = []
USE_TOOLS = ["fixture-choice"]
TOOLS_MANAGER = "deb"
TOOLS_WHITELIST = ./whitelist
PATH_RUN = ./out/run
(include ./sdk/src/km/sdk.kmk)
KM
  printf 'fixture-choice=brew:brew-package:fake-brew-choice,deb:deb-package:fake-deb-choice\n' > whitelist
  for manager in brew deb; do
    printf '#!/bin/sh\nexit 0\n' > "$FAKE_BIN/fake-$manager-choice"
    chmod +x "$FAKE_BIN/fake-$manager-choice"
  done
  : > "$FAKE_LOG"
  kame -n tool-install name=fixture-choice > "$work/tool-manager-dry.log" 2>&1 || { cat "$work/tool-manager-dry.log"; exit 1; }
  [[ ! -e out/run/bin/fixture-choice ]]
  kame tool-install name=fixture-choice > "$work/tool-manager-default.log" 2>&1 || { cat "$work/tool-manager-default.log"; exit 1; }
  [[ $(realpath out/run/bin/fixture-choice) == "$FAKE_BIN/fake-deb-choice" ]]
  kame PATH_RUN=./out/prep prep > "$work/tool-manager-prep.log" 2>&1 || { cat "$work/tool-manager-prep.log"; exit 1; }
  [[ $(realpath out/prep/bin/fixture-choice) == "$FAKE_BIN/fake-deb-choice" ]]
  kame PATH_RUN=./out/explicit tool-install name=fixture-choice manager=brew > "$work/tool-manager-explicit.log" 2>&1 || { cat "$work/tool-manager-explicit.log"; exit 1; }
  [[ $(realpath out/explicit/bin/fixture-choice) == "$FAKE_BIN/fake-brew-choice" ]]
  kame PATH_RUN=./out/cli TOOLS_MANAGER=brew tool-install name=fixture-choice > "$work/tool-manager-cli.log" 2>&1 || { cat "$work/tool-manager-cli.log"; exit 1; }
  [[ $(realpath out/cli/bin/fixture-choice) == "$FAKE_BIN/fake-brew-choice" ]]
  kame PATH_RUN=./out/auto tool-install name=fixture-choice manager=auto > "$work/tool-manager-auto.log" 2>&1 || { cat "$work/tool-manager-auto.log"; exit 1; }
  [[ $(realpath out/auto/bin/fixture-choice) == "$FAKE_BIN/fake-brew-choice" ]]
  if kame PATH_RUN=./out/invalid TOOLS_MANAGER=invalid tool-install name=fixture-choice > "$work/tool-manager-invalid.log" 2>&1; then exit 1; fi
  grep -q 'Unknown package manager: invalid' "$work/tool-manager-invalid.log"
  [[ ! -e out/invalid/bin/fixture-choice ]]
  ! grep -Eq '^(brew|curl|git-deps) ' "$FAKE_LOG"
)

# Whitelist prep, alias selection and pinned download reuse, all via fake tools.
printf 'fixture-tool=brew:fixture-package:fake-real-tool\n' > whitelist
kame --set 'SDK_MODULES=["tools"]' USE_TOOLS=fixture-tool TOOLS_MANAGER=brew TOOLS_WHITELIST=./whitelist prep > "$work/tools.log" 2>&1 || { cat "$work/tools.log"; exit 1; }
[[ -L out/run/bin/fixture-tool ]]
grep -q '^brew <install> <fixture-package>' "$FAKE_LOG"
kame --set 'SDK_MODULES=["tools"]' USE_TOOLS=multiplex prep > "$work/download.log" 2>&1 || { cat "$work/download.log"; exit 1; }
downloads=$(grep -c '^curl' "$FAKE_LOG")
kame --set 'SDK_MODULES=["tools"]' USE_TOOLS=multiplex prep > "$work/download-repeat.log" 2>&1 || { cat "$work/download-repeat.log"; exit 1; }
[[ $(grep -c '^curl' "$FAKE_LOG") == "$downloads" ]]
kame --set 'SDK_MODULES=["tools"]' USE_TOOLS=multiplex TOOL_MULTIPLEX_COMMIT=fixture-pin prep > "$work/download-pin.log" 2>&1 || { cat "$work/download-pin.log"; exit 1; }
[[ $(grep -c '^curl' "$FAKE_LOG") == $((downloads + 1)) ]]

# Manifest provisioning is missing-only, explicit about selection, and source-ready.
(
  mkdir "$work/manifest-deps"
  cd "$work/manifest-deps"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["tools" "py"]
SDK_CONFIGS = []
USE_TOOLS = []
PATH_DEPS = ./vendor
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
(include ./sdk/src/km/sdk.kmk)
KM
  : > "$FAKE_LOG"
  kame prep > "$work/manifest-absent.log" 2>&1 || { cat "$work/manifest-absent.log"; exit 1; }
  ! grep -Eq '^(curl|git-deps) ' "$FAKE_LOG"
  printf 'vendor/fresh fake://fresh main revision\n' > .gitdeps
  kame do plan dist > "$work/manifest-plan.log" 2>&1 || { cat "$work/manifest-plan.log"; exit 1; }
  kame -n dist > "$work/manifest-dry-run.log" 2>&1 || { cat "$work/manifest-dry-run.log"; exit 1; }
  ! grep -Eq '^(curl|git-deps) ' "$FAKE_LOG"
  GIT_DEPS_FILE=./wrong GIT_DEPS_SOURCE=unsupported kame -j 8 dist > "$work/manifest-first.log" 2>&1 || { cat "$work/manifest-first.log"; exit 1; }
  [[ -s out/dist/lib/py/fresh/__init__.py && -x out/run/bin/git-deps ]]
  grep -q '^gitdeps-context </dev/null> <file>$' "$FAKE_LOG"
  grep -q '^gitdeps-context <./.gitdeps> <file>$' "$FAKE_LOG"
  grep -q '^git-deps <checkout> <--missing>$' "$FAKE_LOG"
  grep -q 'fe25f00641507c945bbf9bd63696a1f847d2416e/src/sh/git-deps.sh' "$FAKE_LOG"
  : > "$FAKE_LOG"
  kame -j 8 dist > "$work/manifest-repeat.log" 2>&1 || { cat "$work/manifest-repeat.log"; exit 1; }
  ! grep -Eq '^(curl|gitdeps-clone) ' "$FAKE_LOG"
  # Existing user/development paths, including dangling links, stay untouched.
  mkdir -p vendor/dirty/.git vendor/detached/.git "$work/manifest-development/src/py/development"
  printf 'user work\n' > vendor/dirty/marker
  printf 'detached-revision\n' > vendor/detached/.git/HEAD
  printf 'value = 7\n' > "$work/manifest-development/src/py/development/__init__.py"
  ln -s "$work/manifest-development" vendor/development
  ln -s "$work/manifest-does-not-exist" vendor/dangling
  for dependency in dirty detached development dangling added; do
    printf 'vendor/%s fake://%s different-branch different-revision\n' "$dependency" "$dependency" >> .gitdeps
  done
  : > "$FAKE_LOG"
  kame -j 8 dist > "$work/manifest-edit.log" 2>&1 || { cat "$work/manifest-edit.log"; exit 1; }
  [[ -s out/dist/lib/py/added/__init__.py ]]
  [[ $(cat vendor/dirty/marker) == 'user work' && $(cat vendor/detached/.git/HEAD) == detached-revision ]]
  [[ -L vendor/development && -L vendor/dangling && ! -e vendor/dangling ]]
  [[ $(cat "$work/manifest-development/src/py/development/__init__.py") == 'value = 7' ]]
  [[ $(grep -c '^gitdeps-clone' "$FAKE_LOG") == 1 ]]
  grep -q '^gitdeps-clone <vendor/added>$' "$FAKE_LOG"
  printf 'vendor/jjpackage fake://jjpackage main revision\n' > .jjdeps
  kame prep > "$work/manifest-precedence.log" 2>&1 || { cat "$work/manifest-precedence.log"; exit 1; }
  [[ ! -e vendor/jjpackage ]]
  kame GITDEPS_FILE=./.jjdeps dist > "$work/manifest-explicit-jj.log" 2>&1 || { cat "$work/manifest-explicit-jj.log"; exit 1; }
  [[ -s out/dist/lib/py/jjpackage/__init__.py ]]
  rm .gitdeps
  printf 'vendor/jjadded fake://jjadded main revision\n' >> .jjdeps
  kame dist > "$work/manifest-auto-jj.log" 2>&1 || { cat "$work/manifest-auto-jj.log"; exit 1; }
  [[ -s out/dist/lib/py/jjadded/__init__.py ]]
  : > "$FAKE_LOG"
  kame GITDEPS_FILE= prep > "$work/manifest-disabled.log" 2>&1 || { cat "$work/manifest-disabled.log"; exit 1; }
  ! grep -q '^git-deps' "$FAKE_LOG"
  printf 'vendor/custom fake://custom main revision\n' > custom.manifest
  : > "$FAKE_LOG"
  kame GITDEPS_BIN="$FAKE_BIN/git-deps" GITDEPS_FILE=./custom.manifest PATH_RUN=./external-tool --set 'USE_TOOLS=["git-deps"]' dist tool-install name=git-deps > "$work/manifest-overrides.log" 2>&1 || { cat "$work/manifest-overrides.log"; exit 1; }
  [[ -s out/dist/lib/py/custom/__init__.py && ! -e external-tool/bin/git-deps ]]
  ! grep -q '^curl' "$FAKE_LOG"
  for failure in LEGACY_GITDEPS FAIL_GITDEPS_HELP FAIL_GITDEPS; do
    : > "$FAKE_LOG"
    if env "$failure=1" kame PATH_DIST=./failed-dist GITDEPS_FILE=./custom.manifest dist > "$work/manifest-failure-$failure.log" 2>&1; then exit 1; fi
    [[ ! -e failed-dist/lib/py/fresh/__init__.py ]]
    ! grep -q '^gitdeps-clone' "$FAKE_LOG"
    if [[ "$failure" != FAIL_GITDEPS ]]; then ! grep -q '^git-deps <checkout> <--missing>' "$FAKE_LOG"; fi
  done
  grep -q 'requires git-deps checkout --missing' "$work/manifest-failure-LEGACY_GITDEPS.log"
  : > "$FAKE_LOG"
  if kame GITDEPS_FILE=./missing.manifest prep > "$work/manifest-missing.log" 2>&1; then exit 1; fi
  ! grep -q '^git-deps' "$FAKE_LOG"
  rm .jjdeps
  : > "$FAKE_LOG"
  kame prep > "$work/manifest-removed.log" 2>&1 || { cat "$work/manifest-removed.log"; exit 1; }
  ! grep -q '^git-deps' "$FAKE_LOG"
  [[ -s vendor/fresh/src/py/fresh/__init__.py && -L vendor/development ]]
)

# Provisioning must expose a new dependency to the first distribution invocation.
kame --set 'SDK_MODULES=["py" "github"]' USE_GITHUB=owner/pkg@fixture GITHUB_BASE_URL=https://example.invalid dist > "$work/github.log" 2>&1 || { cat "$work/github.log"; exit 1; }
[[ -s out/dist/lib/py/pkg/__init__.py ]]
printf 'development work\n' > vendor/pkg/unrelated.txt
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["github"]' USE_GITHUB=owner/pkg@fixture GITHUB_BASE_URL=https://example.invalid prep > "$work/github-repeat.log" 2>&1 || { cat "$work/github-repeat.log"; exit 1; }
! grep -q '<checkout>' "$FAKE_LOG"
[[ $(cat vendor/pkg/unrelated.txt) == 'development work' ]]
if FAKE_GITHUB_REMOTE=https://example.invalid/other/pkg.git kame --set 'SDK_MODULES=["github"]' USE_GITHUB=owner/pkg GITHUB_BASE_URL=https://example.invalid prep > "$work/github-conflict.log" 2>&1; then exit 1; fi

# Managed mise override is used for tool installation and actual command invocation.
ln -s "$FAKE_BIN/vendor" mise
printf '[tools]\n' > mise.toml
kame --set 'SDK_MODULES=["py" "mise"]' MISE_BIN=./mise check > "$work/mise.log" 2>&1 || { cat "$work/mise.log"; exit 1; }
grep -q '^mise <install>' "$FAKE_LOG"
grep -q '^mise <x> <--> <uv>' "$FAKE_LOG"
rm mise.toml

# mise inventories local config shapes, but never selects environments or grants trust.
(
  mkdir -p "$work/mise-matrix/source/py" "$work/mise-matrix/fake-tools"
  cd "$work/mise-matrix"
  ln -s "$sdk" sdk
  ln -s "$FAKE_BIN/mise" fake-tools/mise
  printf 'value = 1\n' > source/py/sample.py
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["mise" "py"]
SDK_CONFIGS = []
USE_TOOLS = []
PATH_SRC = ./source
PATH_RUN = ./out/run
MISE_BIN = ./fake-tools/mise
(include ./sdk/src/km/sdk.kmk)
KM
  configs=(mise.toml .mise.toml mise.local.toml .mise.local.toml .tool-versions
    mise/config.toml .mise/config.toml .config/mise.toml .config/mise/config.toml
    mise/config.local.toml .mise/config.local.toml .config/mise.local.toml
    .config/mise/config.local.toml mise.production.toml .mise.production.toml
    mise.production.local.toml .mise.production.local.toml mise/config.production.toml
    .mise/config.production.local.toml .config/mise.production.toml
    .config/mise/config.production.local.toml .config/mise/conf.d/tools.toml)
  for config in "${configs[@]}"; do
    mkdir -p "$(dirname "$config")"
    if [[ "$config" == .tool-versions ]]; then printf 'python 3.13\n' > "$config"
    else printf '[tools]\n' > "$config"; fi
    : > "$FAKE_LOG"
    MISE_ENV=production kame py-check > "$work/mise-config.log" 2>&1 || { printf 'Config: %s\n' "$config"; cat "$work/mise-config.log"; exit 1; }
    grep -q '^mise <install>' "$FAKE_LOG"
    grep -q '^mise <x> <--> <uv>' "$FAKE_LOG"
    grep -q '^mise-env <production>$' "$FAKE_LOG"
    ! grep -q '^mise <trust>' "$FAKE_LOG"
    rm "$config"
  done
  printf '[tools]\n' > mise.toml
  : > "$FAKE_LOG"
  kame --set 'MISE_CONFIGS=[]' py-check > "$work/mise-disabled.log" 2>&1 || { cat "$work/mise-disabled.log"; exit 1; }
  ! grep -q '^mise ' "$FAKE_LOG"
  grep -q '^uv <run>' "$FAKE_LOG"
  : > "$FAKE_LOG"
  kame mise-trust > "$work/mise-trust.log" 2>&1 || { cat "$work/mise-trust.log"; exit 1; }
  grep -q '^mise <trust>$' "$FAKE_LOG"
  ! grep -Eq '^mise <install>|^uv ' "$FAKE_LOG"
  if FAIL_MISE_TRUST=1 kame mise-trust > "$work/mise-trust-failure.log" 2>&1; then exit 1; fi
  : > "$FAKE_LOG"
  if FAIL_MISE_PREP=1 kame NO_INTERACTIVE=1 py-check > "$work/mise-untrusted.log" 2>&1; then exit 1; fi
  ! grep -Eq '^mise <trust>|^uv ' "$FAKE_LOG"
  kame mise-prep > "$work/mise-alias.log" 2>&1 || { cat "$work/mise-alias.log"; exit 1; }
  rm mise.toml
  # Environment/directory config content is a compiler input, not just a prep hint.
  mkdir -p source/ts .config/mise
  printf 'export const value: number = 1;\n' > source/ts/sample.ts
  printf '[tools]\n' > .config/mise/config.production.toml
  : > "$FAKE_LOG"
  kame --set 'SDK_MODULES=["mise" "js"]' ./build/lib/ts/sample.js > "$work/mise-config-build.log" 2>&1 || { cat "$work/mise-config-build.log"; exit 1; }
  builds=$(grep -c '^bun <build>' "$FAKE_LOG")
  touch .config/mise/config.production.toml
  kame --set 'SDK_MODULES=["mise" "js"]' ./build/lib/ts/sample.js > "$work/mise-config-reuse.log" 2>&1 || { cat "$work/mise-config-reuse.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == "$builds" ]]
  cp -p .config/mise/config.production.toml config-timestamp
  printf '# changed\n' >> .config/mise/config.production.toml
  touch -r config-timestamp .config/mise/config.production.toml
  kame --set 'SDK_MODULES=["mise" "js"]' ./build/lib/ts/sample.js > "$work/mise-config-change.log" 2>&1 || { cat "$work/mise-config-change.log"; exit 1; }
  [[ $(grep -c '^bun <build>' "$FAKE_LOG") == $((builds + 1)) ]]
  rm .config/mise/config.production.toml config-timestamp
  : > "$FAKE_LOG"
  kame --set 'MISE_CONFIGS=[]' USE_TOOLS=mise prep > "$work/mise-binary-only.log" 2>&1 || { cat "$work/mise-binary-only.log"; exit 1; }
  ! grep -q '^mise ' "$FAKE_LOG"
  # Test actual managed-output publication using only the fake upstream installer.
  kame ./out/run/bin/mise > "$work/mise-installer.log" 2>&1 || { cat "$work/mise-installer.log"; exit 1; }
  [[ -x out/run/bin/mise && ! -L out/run/bin/mise ]]
  grep -q '^mise-installer <v2026.1.5>' "$FAKE_LOG"
  downloads=$(grep -c '^curl' "$FAKE_LOG")
  kame ./out/run/bin/mise > "$work/mise-installer-repeat.log" 2>&1 || { cat "$work/mise-installer-repeat.log"; exit 1; }
  [[ $(grep -c '^curl' "$FAKE_LOG") == "$downloads" ]]
  kame MISE_VERSION=vfixture ./out/run/bin/mise > "$work/mise-installer-pin.log" 2>&1 || { cat "$work/mise-installer-pin.log"; exit 1; }
  [[ $(grep -c '^curl' "$FAKE_LOG") == $((downloads + 1)) ]]
  grep -q '^mise-installer <vfixture>' "$FAKE_LOG"
  before=$(sha256sum out/run/bin/mise)
  for failure in fail empty nonexecutable symlink; do
    if FAKE_MISE_INSTALL=$failure kame MISE_VERSION=vfailed ./out/run/bin/mise > "$work/mise-installer-$failure.log" 2>&1; then exit 1; fi
    [[ $(sha256sum out/run/bin/mise) == "$before" && ! -L out/run/bin/mise ]]
    [[ -z $(find out/run/bin -name 'mise.*' -print -quit) ]]
  done
  if FAIL_TOOL_DOWNLOAD=1 kame MISE_VERSION=vfailed ./out/run/bin/mise > "$work/mise-installer-download.log" 2>&1; then exit 1; fi
  [[ $(sha256sum out/run/bin/mise) == "$before" ]]
  [[ -z $(find out/run/bin -name 'mise.*' -print -quit) ]]
  if FAKE_MISE_INSTALL=fail kame PATH_RUN=./fresh-run ./fresh-run/bin/mise > "$work/mise-installer-fresh-failure.log" 2>&1; then exit 1; fi
  [[ ! -e fresh-run/bin/mise && -z $(find fresh-run/bin -name 'mise.*' -print -quit) ]]
  mkdir "$work/mise-external-bin"
  ln -s "$work/mise-external-bin" out/linked
  : > "$FAKE_LOG"
  if kame PATH_RUN=./out/linked ./out/linked/bin/mise > "$work/mise-installer-parent-link.log" 2>&1; then exit 1; fi
  ! grep -q '^curl' "$FAKE_LOG"
  [[ ! -e "$work/mise-external-bin/bin/mise" ]]
  [[ -z $(find "$work/mise-external-bin" -type f -print -quit) ]]
)

# Skills cloned during prep are discovered in the same invocation.
(
  mkdir -p "$work/opencode-fresh/vendor"
  cd "$work/opencode-fresh"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["github" "opencode"]
SDK_CONFIGS = []
PATH_DEPS = ./vendor
USE_GITHUB = ["owner/skills@fixture"]
GITHUB_BASE_URL = "https://example.invalid"
(include ./sdk/src/km/sdk.kmk)
KM
  FAKE_GITHUB_SKILL=1 kame prep > "$work/opencode-cloned-skill.log" 2>&1 || { cat "$work/opencode-cloned-skill.log"; exit 1; }
  [[ -L .opencode/skills/fetched && -L .agents/skills/fetched ]]
)

# Dependency-provided skills reach both destinations. No user link is removed.
mkdir -p vendor/pkg/docs/skills/fixture
printf -- '---\nname: fixture\ndescription: fake skill\n---\n' > vendor/pkg/docs/skills/fixture/SKILL.md
kame --set 'SDK_MODULES=["opencode"]' prep > "$work/opencode.log" 2>&1 || { cat "$work/opencode.log"; exit 1; }
[[ -L .opencode/skills/fixture && -L .agents/skills/fixture ]]
printf 'user content\n' > .opencode/skills/user-owned
kame --set 'SDK_MODULES=["opencode"]' prep > "$work/opencode-repeat.log" 2>&1 || { cat "$work/opencode-repeat.log"; exit 1; }
[[ -s .opencode/skills/user-owned ]]
if kame --set 'SDK_MODULES=["opencode"]' OPENCODE_SKILLS=absent prep > "$work/opencode-missing.log" 2>&1; then exit 1; fi
[[ ! -L .opencode/skills/absent ]]

# Selected SDK assets and dependency assets share explicit ownership rules.
mkdir -p assets/skills/sdk-fixture assets/agents assets/rules duplicate-skills/fixture
printf -- '---\nname: sdk-fixture\ndescription: fixture\n---\n' > assets/skills/sdk-fixture/SKILL.md
printf 'Fixture agent\n' > assets/agents/helper.md
printf 'Fixture rule\n' > assets/rules/rule.md
cp vendor/pkg/docs/skills/fixture/SKILL.md duplicate-skills/fixture/SKILL.md
kame --set 'SDK_MODULES=["opencode"]' OPENCODE_ASSETS_PATH=./assets OPENCODE_SKILLS=sdk-fixture OPENCODE_AGENTS=helper OPENCODE_RULES=rule prep > "$work/opencode-assets.log" 2>&1 || { cat "$work/opencode-assets.log"; exit 1; }
[[ -L .opencode/skills/sdk-fixture && -L .agents/skills/sdk-fixture && -L .opencode/agents/helper.md && -L .opencode/rules/rule.md ]]
[[ ! -L .opencode/skills/fixture && ! -L .agents/skills/fixture ]]
kame --set 'SDK_MODULES=["opencode"]' OPENCODE_ASSETS_PATH=./assets opencode-list > "$work/opencode-list.log" 2>&1 || { cat "$work/opencode-list.log"; exit 1; }
grep -q 'sdk-fixture/SKILL.md' "$work/opencode-list.log"
grep -q 'agents/helper.md' "$work/opencode-list.log"
kame --set 'SDK_MODULES=["opencode"]' --set 'OPENCODE_SKILLS=[]' --set 'OPENCODE_AGENTS=[]' --set 'OPENCODE_RULES=[]' --set OPENCODE_REQUIRE_CLI=:false OPENCODE_BIN=missing-opencode prep > "$work/opencode-assets-only.log" 2>&1 || { cat "$work/opencode-assets-only.log"; exit 1; }
[[ ! -L .opencode/skills/sdk-fixture && ! -L .agents/skills/sdk-fixture && ! -L .opencode/agents/helper.md && ! -L .opencode/rules/rule.md ]]
ln -sT "$(realpath vendor/pkg/docs/skills/fixture)" .opencode/skills/fixture
kame --set 'SDK_MODULES=["opencode"]' prep > "$work/opencode-unowned.log" 2>&1 || { cat "$work/opencode-unowned.log"; exit 1; }
rm .agents/skills/fixture
printf 'user replacement\n' > .agents/skills/fixture
kame --set 'SDK_MODULES=["opencode"]' --set 'OPENCODE_SKILLS=[]' prep > "$work/opencode-deselect.log" 2>&1 || { cat "$work/opencode-deselect.log"; exit 1; }
[[ -L .opencode/skills/fixture && $(cat .agents/skills/fixture) == 'user replacement' && -s .opencode/skills/user-owned ]]
if kame --set 'SDK_MODULES=["opencode"]' --set 'OPENCODE_SKILL_ROOTS=["./vendor/pkg/docs/skills" "./duplicate-skills"]' prep > "$work/opencode-collision.log" 2>&1; then exit 1; fi
grep -q 'expected exactly one skill source' "$work/opencode-collision.log"

# AWS shells use only fake credential values and never access a real cache.
ln -s "$FAKE_BIN/vendor" aws
cat > inspect-aws.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ "$AWS_REGION" == fixture-region && "$AWS_PROFILE" == fixture-profile ]]
[[ "$AWS_ENDPOINT_URL" == http://fixture.invalid ]]
if [[ "$EXPECT_MODE" == static ]]; then
  [[ "$AWS_SESSION_TOKEN" == fixture-token && "$AWS_ACCESS_KEY_ID" == fixture-key ]]
else
  [[ ! -v AWS_SESSION_TOKEN && ! -v AWS_ACCESS_KEY_ID && ! -v AWS_SECRET_ACCESS_KEY ]]
fi
SH
for mode in static sso; do
  EXPECT_MODE=$mode AWS_SESSION_TOKEN=fixture-token AWS_ACCESS_KEY_ID=fixture-key AWS_SECRET_ACCESS_KEY=fixture-secret kame --set 'SDK_MODULES=["aws"]' AWS_BIN=./aws AWS_AUTH_MODE="$mode" AWS_ACCOUNT=123 AWS_ROLE=Admin AWS_REGION=fixture-region AWS_PROFILE=fixture-profile AWS_PROVIDER_URL=http://fixture.invalid --set 'AWS_SHELL=["bash" "./inspect-aws.sh"]' aws-shell > "$work/aws-$mode.log" 2>&1 || { cat "$work/aws-$mode.log"; exit 1; }
done
kame --set 'SDK_MODULES=["aws"]' AWS_BIN=./aws aws-sso-auth account=123 role=Admin > "$work/aws-auth.log" 2>&1 || { cat "$work/aws-auth.log"; exit 1; }
grep -q '^aws <sso> <login> <--profile> <Admin-123>' "$FAKE_LOG"

# AWS installation is entirely fake: host probes, download, extraction and vendor CLI.
(
  mkdir -p "$work/aws-install/host-tools"
  cd "$work/aws-install"
  ln -s "$sdk" sdk
  ln -s "$FAKE_BIN/vendor" host-tools/uname
  ln -s "$FAKE_BIN/vendor" host-tools/unzip
  export PATH="$PWD/host-tools:$PATH"
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = ["aws"]
SDK_CONFIGS = []
USE_TOOLS = []
PATH_RUN = ./out/run
(include ./sdk/src/km/sdk.kmk)
KM
  : > "$FAKE_LOG"
  kame do plan aws-update > "$work/aws-install-plan.log" 2>&1 || { cat "$work/aws-install-plan.log"; exit 1; }
  kame -n aws-install > "$work/aws-install-dry-run.log" 2>&1 || { cat "$work/aws-install-dry-run.log"; exit 1; }
  ! grep -Eq '^(curl|unzip|aws-installer|aws) ' "$FAKE_LOG"
  [[ ! -e out/run/tmp/awscliv2.zip && ! -e out/run/bin/aws ]]
  kame aws-install > "$work/aws-install-first.log" 2>&1 || { cat "$work/aws-install-first.log"; exit 1; }
  grep -q 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' "$FAKE_LOG"
  grep -Fq "aws-installer <--update> <--bin-dir> <$PWD/out/run/bin> <--install-dir> <$PWD/out/run/share/aws-cli>" "$FAKE_LOG"
  grep -q '^aws <--version>' "$FAKE_LOG"
  [[ $(readlink out/run/bin/aws) == "$PWD/out/run/share/aws-cli/v2/current/bin/aws" && -x out/run/bin/aws ]]
  ! compgen -G 'out/run/tmp/.sdk-aws.*' > /dev/null
  ! compgen -G 'out/run/tmp/awscliv2.zip.*' > /dev/null
  : > "$FAKE_LOG"
  kame aws-install > "$work/aws-install-repeat.log" 2>&1 || { cat "$work/aws-install-repeat.log"; exit 1; }
  ! grep -Eq '^(curl|unzip|aws-installer) ' "$FAKE_LOG"
  export AWS_FAKE_VERSION=fixture-v2
  kame aws-update > "$work/aws-install-update.log" 2>&1 || { cat "$work/aws-install-update.log"; exit 1; }
  [[ $(grep -c '^curl ' "$FAKE_LOG") == 1 && $(readlink out/run/share/aws-cli/v2/current) == fixture-v2 ]]
  cp out/run/tmp/awscliv2.zip previous-archive
  for flag in FAKE_AWS_DOWNLOAD=partial FAKE_AWS_DOWNLOAD=empty FAIL_AWS_ZIP=1; do
    if env "$flag" kame aws-update > "$work/aws-download-failure.log" 2>&1; then exit 1; fi
    cmp previous-archive out/run/tmp/awscliv2.zip
    [[ $(readlink out/run/share/aws-cli/v2/current) == fixture-v2 && -x out/run/bin/aws ]]
    ! compgen -G 'out/run/tmp/awscliv2.zip.*' > /dev/null
  done
  for flag in FAIL_AWS_EXTRACT=1 FAIL_AWS_INSTALL=1 FAKE_AWS_INSTALLER=missing FAKE_AWS_INSTALLER=nonexecutable FAKE_AWS_INSTALLER=symlink; do
    if env "$flag" kame aws-update > "$work/aws-install-failure.log" 2>&1; then exit 1; fi
    [[ -x out/run/bin/aws && $(readlink out/run/share/aws-cli/v2/current) == fixture-v2 ]]
    ! compgen -G 'out/run/tmp/.sdk-aws.*' > /dev/null
  done
  if FAIL_AWS_VERSION=1 kame aws-update > "$work/aws-install-version-failure.log" 2>&1; then exit 1; fi
  grep -q 'verification failed (status 45)' "$work/aws-install-version-failure.log"
  if FAKE_AWS_INSTALLER=empty kame PATH_RUN=./empty-install aws-install > "$work/aws-install-empty.log" 2>&1; then exit 1; fi
  grep -q 'installer did not produce the expected executable link' "$work/aws-install-empty.log"
  ! compgen -G 'empty-install/tmp/.sdk-aws.*' > /dev/null
  printf 'user content\n' > outside-cli
  rm out/run/bin/aws_completer
  ln -s "$PWD/outside-cli" out/run/bin/aws_completer
  if kame aws-update > "$work/aws-install-unmanaged.log" 2>&1; then exit 1; fi
  [[ $(cat outside-cli) == 'user content' && $(readlink out/run/bin/aws_completer) == "$PWD/outside-cli" ]]
  : > "$FAKE_LOG"
  FAKE_UNAME_ARCH=aarch64 kame PATH_RUN=./arm-install aws-install > "$work/aws-install-arm.log" 2>&1 || { cat "$work/aws-install-arm.log"; exit 1; }
  grep -q 'https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip' "$FAKE_LOG"
  for host in Darwin FreeBSD Linux; do
    : > "$FAKE_LOG"
    if FAKE_UNAME_OS=$host FAKE_UNAME_ARCH=riscv64 kame "PATH_RUN=./unsupported-$host" aws-install > "$work/aws-install-unsupported.log" 2>&1; then exit 1; fi
    grep -q 'supply AWS_BIN' "$work/aws-install-unsupported.log"
    ! grep -Eq '^(curl|unzip|aws-installer) ' "$FAKE_LOG"
    [[ ! -e unsupported-$host/tmp/awscliv2.zip ]]
  done
  : > "$FAKE_LOG"
  if kame 'PATH_RUN=./path with spaces' aws-install > "$work/aws-install-spaces.log" 2>&1; then exit 1; fi
  ! grep -Eq '^(curl|unzip|aws-installer) ' "$FAKE_LOG"
  cp "$FAKE_BIN/vendor" external-aws
  chmod +x external-aws
  FAKE_UNAME_OS=Darwin kame AWS_BIN=./external-aws aws-install > "$work/aws-install-external.log" 2>&1 || { cat "$work/aws-install-external.log"; exit 1; }
  if kame AWS_BIN=./external-aws aws-update > "$work/aws-update-external.log" 2>&1; then exit 1; fi
  ! grep -Eq '^(curl|unzip|aws-installer) ' "$FAKE_LOG"
)

# Deploy contract uses a fake Wrangler and refuses undeclared directory members.
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' --set 'CLOUDFLARE_COMMAND=["wrangler"]' cloudflare-deploy-pages > "$work/cloudflare.log" 2>&1 || { cat "$work/cloudflare.log"; exit 1; }
grep -q '^wrangler <pages> <deploy> <./out/dist/www>' "$FAKE_LOG"
printf 'stale\n' > out/dist/www/undeclared.txt
: > "$FAKE_LOG"
if kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' --set 'CLOUDFLARE_COMMAND=["wrangler"]' cloudflare-deploy-pages > "$work/cloudflare-stale.log" 2>&1; then exit 1; fi
! grep -q '^wrangler <pages>' "$FAKE_LOG"
rm out/dist/www/undeclared.txt

# Prefix lengths, empty module sets and metadata are executable contracts.
for prefix in '["env"]' '["env" "-u" "SDK_UNUSED"]'; do
  kame --set 'SDK_MODULES=["py"]' --set "CMD=$prefix" check > "$work/prefix.log" 2>&1 || { cat "$work/prefix.log"; exit 1; }
done
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["py"]' --set 'SOURCES_PY=[]' --set 'TESTS_PY=[]' --set 'TESTS_SH=[]' check test > "$work/empty.log" 2>&1 || { cat "$work/empty.log"; exit 1; }
! grep -Eq '^(uv|bun|curl|brew)' "$FAKE_LOG"
if kame --set 'SDK_MODULES=["unknown"]' help > "$work/unknown.log" 2>&1; then exit 1; fi
kame --set 'SDK_MODULES=[]' help-vars > "$work/help-vars.log" 2>&1 || { cat "$work/help-vars.log"; exit 1; }
grep -q 'PATH_SRC ?=' "$work/help-vars.log"
# Renamed settings are the only names: no legacy alias is defined.
kame --set 'SDK_MODULES=["py" "cljs"]' help-vars > "$work/help-vars-modules.log" 2>&1 || { cat "$work/help-vars-modules.log"; exit 1; }
grep -q 'PY_VERSION ?=' "$work/help-vars-modules.log"
grep -q 'PY_BANDIT_OPTS ?=' "$work/help-vars-modules.log"
grep -q 'CLJS_CONFIG_INPUT ?=' "$work/help-vars-modules.log"
! grep -q 'PYTHON_VERSION ?=' "$work/help-vars-modules.log"

# Diagnostics observe disk/source, not producers or secret-bearing definitions.
(
  mkdir -p "$work/diagnostics"
  cd "$work/diagnostics"
  ln -s "$sdk" sdk
  cat > Makefile.kmk <<'KM'
SDK_PATH = ./sdk
SDK_MODULES = []
SDK_CONFIGS = []
USE_TOOLS = []
NO_COLOR = "1"
PATH_SRC = "./source tree"
PATH_DEPS = "./deps tree"
PATH_RUN = ./out/run
PATH_DIST = ./out/dist
PROJECT = "project;$(touch DIAG-PWNED)"
COMPONENT = "source-component"
TENANCY = "fixture-tenancy"
ENVIRONMENT = "fixture-environment"
DEPLOYMENT = "fixture-deployment"
PROJECT_VERSION = (fail! "diagnostics must not evaluate version")
DIAGNOSTIC_LAZY = $(./forbidden)
TF_ENV = (fail! "diagnostics must not evaluate TF_ENV")
AWS_ENV = (fail! "diagnostics must not evaluate AWS_ENV")
SECRETS_BIN = ./forbidden
SECRETS_EXPORTS = [FIXTURE_TOKEN: "fixture-key"]
PROJECT_SHELL = ["bash" "./inspect-shell.sh" "literal;$(touch SHELL-PWNED)"]
MISE_BIN = ./tools/mise
DIST_ALL = [./out/dist/present.txt "./out/dist/space name.txt" ./out/dist/generated.txt ./out/dist/link ./out/dist/dangling ./out/dist/directory ./out/dist/present.txt]
(include ./sdk/src/km/sdk.kmk)
PREP_ALL += ["forbidden-prep"]
forbidden-prep :
	./forbidden
./out/dist/generated.txt :
	printf producer-ran > ./producer-ran
	printf generated > (first outputs)
show-dist-helper :
	(std-show-dist! ./out/dist/generated.txt)
KM
  cat > forbidden <<'SH'
#!/usr/bin/env bash
touch forbidden-ran
exit 94
SH
  chmod +x forbidden
  mkdir -p out/dist/directory bin out/run/bin 'source tree/py' 'source tree/js' 'deps tree/pkg/bin' 'deps tree/pkg/src/py' 'deps tree/pkg/src/js' caller-bin tools home
  printf 'hello\n' > out/dist/present.txt
  printf 'two\n' > 'out/dist/space name.txt'
  ln -s present.txt out/dist/link
  ln -s missing-target out/dist/dangling
  ln -s "$FAKE_BIN/vendor" tools/mise
  for path in bin/project-tool out/run/bin/runtime-tool 'deps tree/pkg/bin/dependency-tool' caller-bin/caller-tool; do
    printf '#!/bin/sh\nexit 0\n' > "$path"
    chmod +x "$path"
  done
  export PATH="$PWD/caller-bin:$PATH" PYTHONPATH="$PWD/inherited python" NODE_PATH="$PWD/inherited node" HOME="$PWD/home"
  : > "$FAKE_LOG"
  for modules in '[]' '["py" "tf" "secrets"]' '"py tf secrets"'; do
    kame --set "SDK_MODULES=$modules" PATH_SRC=./cli-source help-vars > "$work/diagnostics-vars.log" 2>&1 || { cat "$work/diagnostics-vars.log"; exit 1; }
    grep -Eq 'sdk/src/km/sdk/std.kmk:[0-9]+: PATH_SRC \?= ./src' "$work/diagnostics-vars.log"
    grep -q 'PROJECT_SHELL ?=' "$work/diagnostics-vars.log"
    ! grep -q 'cli-source\|fixture-key\|project;\|DIAGNOSTIC_LAZY' "$work/diagnostics-vars.log"
    if [[ "$modules" != '[]' ]]; then
      grep -q 'TF_BACKEND_FILES ?=' "$work/diagnostics-vars.log"
      grep -q 'SECRETS_ENV =' "$work/diagnostics-vars.log"
      grep -q 'PY_UV_BIN ?=' "$work/diagnostics-vars.log"
    else
      ! grep -q 'TF_BACKEND_FILES\|SECRETS_ENV =' "$work/diagnostics-vars.log"
    fi
  done
  kame help-vars > "$work/diagnostics-vars-default.log" 2>&1 || { cat "$work/diagnostics-vars-default.log"; exit 1; }
  kame dist-info > "$work/diagnostics-dist.log" 2>&1 || { cat "$work/diagnostics-dist.log"; exit 1; }
  grep -q '^6 ./out/dist/present.txt$' "$work/diagnostics-dist.log"
  [[ $(grep -c '^6 ./out/dist/present.txt$' "$work/diagnostics-dist.log") == 1 ]]
  grep -q '^4 ./out/dist/space name.txt$' "$work/diagnostics-dist.log"
  grep -q '^missing ./out/dist/generated.txt$' "$work/diagnostics-dist.log"
  grep -q '^symlink ./out/dist/link$' "$work/diagnostics-dist.log"
  grep -q '^symlink ./out/dist/dangling$' "$work/diagnostics-dist.log"
  grep -q '^not-file ./out/dist/directory$' "$work/diagnostics-dist.log"
  kame show-dist-helper > "$work/diagnostics-helper.log" 2>&1 || { cat "$work/diagnostics-helper.log"; exit 1; }
  grep -q '^missing ./out/dist/generated.txt$' "$work/diagnostics-helper.log"
  kame --set 'SDK_MODULES=["py" "secrets"]' dist-info > "$work/diagnostics-modules.log" 2>&1 || { cat "$work/diagnostics-modules.log"; exit 1; }
  if kame --set 'DIST_ALL=["outside.txt"]' dist-info > "$work/diagnostics-invalid-manifest.log" 2>&1; then exit 1; fi
  kame --set 'DIST_ALL=[]' dist-info > "$work/diagnostics-empty.log" 2>&1 || { cat "$work/diagnostics-empty.log"; exit 1; }
  [[ ! -e producer-ran && ! -e forbidden-ran && ! -e out/dist/generated.txt && ! -e DIAG-PWNED ]]
  ! grep -Eq '^(curl|uv|bun|mise|aws|custom-terraform) ' "$FAKE_LOG"
  cat > inspect-shell.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ "$PROJECT" == 'project;$(touch DIAG-PWNED)' && "$COMPONENT" == cli-component ]]
[[ "$TENANCY" == fixture-tenancy && "$ENVIRONMENT" == fixture-environment && "$DEPLOYMENT" == fixture-deployment && "$SDK_PATH" == ./sdk ]]
[[ ${PROBE_DEFAULT:-0} == 1 || "$1" == 'literal;$(touch SHELL-PWNED)' ]]
if [[ ${EXPECT_WRAPPER:-0} == 1 ]]; then
  [[ "$SDK_SHELL_WRAPPER" == 'typed wrapper data' && "$PYTHONPATH" == "$PWD/inherited python" && "$NODE_PATH" == "$PWD/inherited node" ]]
else
  [[ "$PYTHONPATH" == "$PWD/deps tree/pkg/src/py:$PWD/source tree/py:$PWD/inherited python" ]]
  [[ "$NODE_PATH" == "$PWD/deps tree/pkg/src/js:$PWD/source tree/js:$PWD/inherited node" ]]
  [[ $(command -v project-tool) == "$PWD/bin/project-tool" && $(command -v runtime-tool) == "$PWD/out/run/bin/runtime-tool" ]]
  [[ $(command -v dependency-tool) == "$PWD/deps tree/pkg/bin/dependency-tool" && $(command -v caller-tool) == "$PWD/caller-bin/caller-tool" ]]
fi
printf 'observed\n' >> shell-observed
exit "${SHELL_PROBE_STATUS:-0}"
SH
  kame do plan shell > "$work/diagnostics-shell-plan.log" 2>&1 || { cat "$work/diagnostics-shell-plan.log"; exit 1; }
  kame -n shell > "$work/diagnostics-shell-dry-run.log" 2>&1 || { cat "$work/diagnostics-shell-dry-run.log"; exit 1; }
  [[ ! -e shell-observed ]]
  PROJECT=caller-wrong COMPONENT=caller-wrong kame COMPONENT=cli-component shell > "$work/diagnostics-shell.log" 2>&1 || { cat "$work/diagnostics-shell.log"; exit 1; }
  [[ $(wc -l < shell-observed) == 1 ]]
  # An isolated controlling terminal exercises real default Bash startup, not a
  # piped-stdin command that this native runner silently disconnects.
  printf "PS1='SDK_SHELL_READY> '\n" > home/.bashrc
  python3 - <<'PY' > "$work/diagnostics-default-shell.log" 2>&1
import errno, os, pty, select, signal, time
pid, terminal = pty.fork()
if pid == 0:
    os.environ["PROBE_DEFAULT"] = "1"
    os.execvp("kame", ["kame", "COMPONENT=cli-component", "--set",
        'PROJECT_SHELL=["python3" "./sdk/src/km/sdk/std/project-shell.py"]', "shell"])
deadline = time.monotonic() + 20
output = bytearray()
sent = False
try:
    while True:
        if time.monotonic() > deadline:
            os.killpg(pid, signal.SIGKILL)
            raise RuntimeError("default shell terminal probe timed out: " + output.decode(errors="replace"))
        if select.select([terminal], [], [], 0.2)[0]:
            try:
                chunk = os.read(terminal, 65536)
            except OSError as error:
                if error.errno != errno.EIO:
                    raise
                break
            if not chunk:
                break
            output.extend(chunk)
            if b"SDK_SHELL_READY> " in output and not sent:
                os.write(terminal, b"source ./inspect-shell.sh\n")
                sent = True
    _, status = os.waitpid(pid, 0)
    assert os.waitstatus_to_exitcode(status) == 0, output.decode(errors="replace")
finally:
    os.close(terminal)
PY
  [[ $(wc -l < shell-observed) == 2 ]]
  # Ctrl-C and Ctrl-Z exercise real foreground-job cancellation and recovery.
  python3 - <<'PY' > "$work/diagnostics-shell-signals.log" 2>&1
import errno, os, pty, select, signal, time
pid, terminal = pty.fork()
if pid == 0:
    os.execvp("kame", ["kame", "COMPONENT=cli-component", "--set",
        'PROJECT_SHELL=["python3" "./sdk/src/km/sdk/std/project-shell.py"]', "shell"])
buffer = bytearray()
def pump(timeout):
    end = time.monotonic() + timeout
    seen = bytearray()
    while time.monotonic() < end:
        if select.select([terminal], [], [], 0.1)[0]:
            try:
                chunk = os.read(terminal, 65536)
            except OSError as error:
                if error.errno != errno.EIO:
                    raise
                return bytes(seen)
            if not chunk:
                return bytes(seen)
            buffer.extend(chunk)
            seen.extend(chunk)
            if b"SDK_SHELL_READY> " in seen:
                break
    return bytes(seen)
try:
    assert b"SDK_SHELL_READY> " in pump(20), buffer
    os.write(terminal, b"sleep 30 && : > interrupted-done\n")
    pump(1)
    os.write(terminal, b"\x03")
    assert b"SDK_SHELL_READY> " in pump(10), buffer
    os.write(terminal, b"sleep 30 && : > suspended-done\n")
    pump(1)
    os.write(terminal, b"\x1a")
    assert b"Stopped" in pump(10), buffer
    os.write(terminal, b"fg\n")
    pump(1)
    os.write(terminal, b"\x03")
    assert b"SDK_SHELL_READY> " in pump(10), buffer
    os.write(terminal, b"exit 0\n")
    pump(10)
    deadline = time.monotonic() + 10
    while True:
        child, status = os.waitpid(pid, os.WNOHANG)
        if child:
            break
        if time.monotonic() > deadline:
            os.kill(pid, signal.SIGKILL)
            raise RuntimeError("shell did not exit: " + buffer.decode(errors="replace"))
        time.sleep(0.1)
    assert os.waitstatus_to_exitcode(status) == 0, buffer
finally:
    os.close(terminal)
PY
  [[ ! -e interrupted-done && ! -e suspended-done ]]
  python3 - <<'PY' > "$work/diagnostics-shell-no-terminal.log" 2>&1
import subprocess
result = subprocess.run(["kame", "--set", 'PROJECT_SHELL=["python3" "./sdk/src/km/sdk/std/project-shell.py"]', "shell"],
    stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True, timeout=10)
assert result.returncode != 0 and b"a controlling terminal is required" in result.stdout, result.stdout
PY
  EXPECT_WRAPPER=1 kame COMPONENT=cli-component --set 'CMD=["env" "SDK_SHELL_WRAPPER=typed wrapper data"]' shell > "$work/diagnostics-shell-wrapper.log" 2>&1 || { cat "$work/diagnostics-shell-wrapper.log"; exit 1; }
  printf '[tools]\n' > mise.toml
  : > "$FAKE_LOG"
  kame --set 'SDK_MODULES=["mise" "secrets"]' COMPONENT=cli-component shell > "$work/diagnostics-shell-mise.log" 2>&1 || { cat "$work/diagnostics-shell-mise.log"; exit 1; }
  grep -q '^mise <x> <-->' "$FAKE_LOG"
  ! grep -Eq '^mise <install>|^(curl|uv|bun) ' "$FAKE_LOG"
  if SHELL_PROBE_STATUS=57 kame COMPONENT=cli-component shell > "$work/diagnostics-shell-failure.log" 2>&1; then exit 1; fi
  grep -q 'status 57' "$work/diagnostics-shell-failure.log"
  count=$(wc -l < shell-observed)
  if kame --set 'PROJECT_SHELL=[]' shell > "$work/diagnostics-shell-empty.log" 2>&1; then exit 1; fi
  [[ $(wc -l < shell-observed) == "$count" ]]
  [[ ! -e producer-ran && ! -e forbidden-ran && ! -e DIAG-PWNED && ! -e SHELL-PWNED ]]
)

cat >> Makefile.kmk <<'KM'
metadata-check : ; [env: [SDK_METADATA: "data with spaces"]]
	bash ./metadata.sh
KM
printf '#!/usr/bin/env bash\n[[ "$SDK_METADATA" == "data with spaces" ]]\n' > metadata.sh
kame --set 'SDK_MODULES=[]' metadata-check > "$work/metadata.log" 2>&1 || { cat "$work/metadata.log"; exit 1; }

# Content changes invalidate copies even with preserved source timestamps.
touch -r source/js/library/a.js "$work/timestamp"
printf 'export const value = 99;\n' > source/js/library/a.js
touch -r "$work/timestamp" source/js/library/a.js
kame --set 'SDK_MODULES=["js"]' dist > "$work/content-edit.log" 2>&1 || { cat "$work/content-edit.log"; exit 1; }
cmp source/js/library/a.js out/dist/lib/js/library/a.js
printf 'export const added = 1;\n' > source/js/library/added.js
kame --set 'SDK_MODULES=["js"]' dist > "$work/add.log" 2>&1 || { cat "$work/add.log"; exit 1; }
[[ -s out/dist/lib/js/library/added.js ]]
rm source/js/library/added.js
kame --set 'SDK_MODULES=["js"]' dist-archive > "$work/remove.log" 2>&1 || { cat "$work/remove.log"; exit 1; }
if tar -tzf out/dist/archive/sample.tar.gz | grep -q added; then exit 1; fi

# Bundle pages and ordinary HTML must never claim the same output producer.
mkdir -p source/js/sample
mkdir -p source/ts/sample/server
printf 'console.log("bundle");\n' > source/js/sample/index.js
printf 'console.log("typescript bundle");\n' > source/ts/sample/index.ts
printf 'console.log("server");\n' > source/ts/sample/server/index.ts
kame --set 'SDK_MODULES=["js" "www"]' --set WWW_BUNDLE=:true dist > "$work/bundle.log" 2>&1 || { cat "$work/bundle.log"; exit 1; }
grep -q 'src="sample.min.js"' out/dist/www/index.html
kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' --set WWW_BUNDLE=:true --set 'CLOUDFLARE_COMMAND=["wrangler"]' cloudflare-deploy-pages > "$work/cloudflare-bundle.log" 2>&1 || { cat "$work/cloudflare-bundle.log"; exit 1; }
: > "$FAKE_LOG"
if kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' --set WWW_BUNDLE=:true JS_BUNDLE_OUTPUT=./out/dist/outside-bundle.js --set 'CLOUDFLARE_COMMAND=["wrangler"]' cloudflare-deploy-pages > "$work/cloudflare-outside-bundle.log" 2>&1; then exit 1; fi
grep -q 'generated Pages index requires JS_BUNDLE_OUTPUT inside' "$work/cloudflare-outside-bundle.log"
! grep -q '^wrangler <pages>' "$FAKE_LOG"
[[ -x out/dist/bin/sample-server ]]
grep -q '^bun <build> <./source/ts/sample/index.ts> <--bundle> <--minify>' "$FAKE_LOG"
if kame --set 'SDK_MODULES=["js" "www"]' www-bundle > "$work/bundle-mode-required.log" 2>&1; then exit 1; fi
printf '<html><head></head><body>Authored bundle page</body></html>\n' > source/html/bundle.html
kame --set 'SDK_MODULES=["js" "www"]' dist > "$work/bundle-page.log" 2>&1 || { cat "$work/bundle-page.log"; exit 1; }
grep -q 'Authored bundle page' out/dist/www/bundle.html
! grep -q 'sample.min.js' out/dist/www/index.html
kame --set 'SDK_MODULES=["js" "www"]' --set WWW_BUNDLE=:true www-bundle > "$work/bundle-mode.log" 2>&1 || { cat "$work/bundle-mode.log"; exit 1; }
grep -q 'src="sample.min.js"' out/dist/www/index.html
kame --set 'SDK_MODULES=["js"]' JS_BUNDLE_ENTRY=./source/js/library/a.js JS_BUNDLE_OUTPUT=./out/dist/custom.mjs js-bundle > "$work/bundle-override.log" 2>&1 || { cat "$work/bundle-override.log"; exit 1; }
[[ -s out/dist/custom.mjs ]]
kame --set 'SDK_MODULES=["js"]' JS_BUILD_PATH=./out/alternate JS_DIST_PATH=./out/dist/alternate build dist > "$work/js-paths.log" 2>&1 || { cat "$work/js-paths.log"; exit 1; }
[[ -s out/alternate/ts/library/a.js && -s out/dist/alternate/js/library/a.js ]]
rm source/js/sample/index.js source/ts/sample/index.ts source/ts/sample/server/index.ts

# Squint observes new/changed config, extension changes and source-root overrides.
kame --set 'SDK_MODULES=["cljs"]' build > "$work/cljs-config-baseline.log" 2>&1 || { cat "$work/cljs-config-baseline.log"; exit 1; }
compiled=$(grep -c '^bun <x> <--package> <squint-cljs> <squint>' "$FAKE_LOG" || true)
printf '{}\n' > squint.edn
kame --set 'SDK_MODULES=["cljs"]' build > "$work/cljs-config-added.log" 2>&1 || { cat "$work/cljs-config-added.log"; exit 1; }
[[ $(grep -c '^bun <x> <--package> <squint-cljs> <squint>' "$FAKE_LOG") == $((compiled + 1)) ]]
touch squint.edn
kame --set 'SDK_MODULES=["cljs"]' build > "$work/cljs-config-touch.log" 2>&1 || { cat "$work/cljs-config-touch.log"; exit 1; }
[[ $(grep -c '^bun <x> <--package> <squint-cljs> <squint>' "$FAKE_LOG") == $((compiled + 1)) ]]
printf '{:elide-imports true}\n' > squint.edn
kame --set 'SDK_MODULES=["cljs"]' CLJS_EXTENSION=js build > "$work/cljs-extension.log" 2>&1 || { cat "$work/cljs-extension.log"; exit 1; }
[[ -s out/build/lib/cljs/nested/a.js ]]
mkdir -p alternative/cljs/nested
cp source/cljs/nested/a.cljs alternative/cljs/nested/a.cljs
kame --set 'SDK_MODULES=["cljs"]' CLJS_SOURCE_PATH=./alternative/cljs CLJS_BUILD_PATH=./out/alternative-cljs build > "$work/cljs-root.log" 2>&1 || { cat "$work/cljs-root.log"; exit 1; }
[[ -s out/alternative-cljs/nested/a.mjs ]]

# Version extension tasks run after the built-in metadata synchronization.
printf '{"name":"fixture","version":"old"}\n' > package.json
cat >> Makefile.kmk <<'KM'
fixture-version-task :
	bash ./version-hook.sh
KM
cat > version-hook.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ $(cat VERSION) == 2.3.4 ]]
grep -Eq '"version"[[:space:]]*:[[:space:]]*"2.3.4"' package.json
printf '2.3.4\n' > extra-version
SH
kame --set 'SDK_MODULES=["release"]' PROJECT_VERSION=2.3.4 --set 'RELEASE_VERSION_TASKS=["fixture-version-task"]' update-version > "$work/version.log" 2>&1 || { cat "$work/version.log"; exit 1; }
[[ $(cat extra-version) == 2.3.4 ]]
cp package.json "$work/package-original.json"
rm package.json
printf '{"version":"7.8.9"}\n' > "$work/external-package.json"
ln -s "$work/external-package.json" package.json
if kame --set 'SDK_MODULES=["release"]' PROJECT_VERSION=9.9.9 update-version > "$work/version-symlink.log" 2>&1; then exit 1; fi
[[ $(cat VERSION) == 2.3.4 ]]
grep -q '7.8.9' "$work/external-package.json"
rm package.json
cp "$work/package-original.json" package.json

# Standalone font conversion stages a complete fake-vendor batch before publishing CSS/fonts.
SDK_FONT_WEB_HELPER="$sdk/bin/sdk-font-web" FONT_WEB_FIXTURE="$work/font web helper" python3 - <<'PY'
import json, os, pathlib, shutil, subprocess
from urllib.parse import quote
root = pathlib.Path(os.environ["FONT_WEB_FIXTURE"])
root.mkdir()
helper = root / "sdk-font-web"
shutil.copy2(os.environ["SDK_FONT_WEB_HELPER"], helper)
project = root / "consumer with spaces"
project.mkdir()
record = root / "invocations.jsonl"
vendor = root / "fake fontforge"
vendor.write_text('''#!/usr/bin/env python3
import json, os, pathlib, signal, sys
assert sys.argv[1:3] == ["-lang=ff", "-c"]
script, source, *products = sys.argv[3:]
assert script == "Open($1);" + ";".join(f"Generate(${i+2})" for i in range(len(products))) + ";Close();", script
source = pathlib.Path(source)
assert source.is_absolute() and source.is_file()
with open(os.environ["FONT_WEB_RECORD"], "a") as stream:
    stream.write(json.dumps(sys.argv[1:]) + "\\n")
for product in products:
    path = pathlib.Path(product)
    assert path.is_absolute() and path.parent.name.startswith(".sdk-font-web-")
    path.write_bytes(b"converted:" + source.read_bytes() + path.suffix.encode())
(path.parent / (source.stem + ".afm")).write_text("disposable sidecar")
print("vendor stdout")
print("vendor stderr", file=sys.stderr)
mode = os.environ.get("FONT_WEB_MODE", "ok")
if mode == "missing": pathlib.Path(products[-1]).unlink()
if mode == "empty": pathlib.Path(products[0]).write_bytes(b"")
if mode == "link":
    pathlib.Path(products[0]).unlink()
    pathlib.Path(products[0]).symlink_to(source)
if mode == "extra": (path.parent / "undeclared.txt").write_text("unknown")
if mode == "fail" or (mode == "late-fail" and source.name == "Z-Bold.ttf"): sys.exit(41)
if mode == "signal": os.kill(os.getpid(), signal.SIGTERM)
''')
vendor.chmod(0o755)

def run(*args, code=0, **env):
    result = subprocess.run([str(helper), "--fontforge", str(vendor), *args], cwd=project,
        env={**os.environ, "FONT_WEB_RECORD": str(record), **env}, capture_output=True)
    assert result.returncode == code, (args, result)
    if code:
        assert result.stdout == b"", result
    return result

assert run("-o", "-").stdout == b'.stdkit-font-web {content:"N/A";}'
assert not record.exists()
# Existing font operands are CSS-only, including EOT/WOFF2, and may span directories.
(project / "existing fonts").mkdir()
(project / "other fonts").mkdir()
name = 'Quoted\'";$(touch PWNED)-ExtraLightItalic'
existing = project / "existing fonts" / (name + ".woff2")
existing.write_bytes(b"opaque woff2")
eot = project / "other fonts" / (name + ".eot")
eot.write_bytes(b"opaque eot")
result = run("--fontforge", "missing-fontforge", "-o", "-", str(existing), str(eot))
css = result.stdout.decode()
assert "font-weight: 100;" in css and "font-style: italic;" in css
assert "font-family: 'Quoted\\'\";$(touch PWNED)';" in css
assert quote(os.path.relpath(existing, project), safe="/") in css
assert quote(os.path.relpath(eot, project), safe="/") + "?#iefix" in css
assert "format('woff2')" in css and "format('embedded-opentype')" in css
assert not (project / "PWNED").exists() and not record.exists()
run("-o", "styles/fonts.css", str(existing), str(eot))
assert b'../existing%20fonts/' in (project / "styles/fonts.css").read_bytes()
duplicate = project / "other fonts" / existing.name
duplicate.write_bytes(b"other")
run("-o", "-", str(existing), str(duplicate), code=1)
assert not record.exists()
(project / "-leading.woff").write_bytes(b"opaque")
assert b"format('woff')" in run("-o", "-", "--", "-leading.woff").stdout

source = project / "src/fonts"
source.mkdir(parents=True)
(source / "Family-Regular.otf").write_bytes(b"OTF preferred")
(source / "Family-Regular.ttf").write_bytes(b"TTF unused")
(source / "Z-Bold.ttf").write_bytes(b"bold")
inputs = {p: p.read_bytes() for p in source.iterdir()}
destination = project / "lib/fonts"
destination.mkdir(parents=True)
(destination / "Stale-Regular.woff").write_bytes(b"unrelated")
(destination / "Family-Regular.afm").write_bytes(b"user sidecar")
result = run()
assert result.stdout == b"" and b"vendor stdout" in result.stderr
cssPath = project / "lib/css/fonts.css"
assert b"Stale" not in cssPath.read_bytes() and b"format('embedded-opentype')" not in cssPath.read_bytes()
products = [destination / (name + "." + ext) for name in ("Family-Regular", "Z-Bold") for ext in ("woff", "svg", "ttf")]
assert all(p.is_file() and p.read_bytes().startswith(b"converted:") for p in products)
assert (destination / "Family-Regular.woff").read_bytes() == b"converted:OTF preferred.woff"
assert (destination / "Family-Regular.afm").read_bytes() == b"user sidecar"
cssPath.chmod(0o640)
products[0].chmod(0o600)
mtimes = {p: p.stat().st_mtime_ns for p in [cssPath, *products]}
run()
assert all(p.stat().st_mtime_ns == stamp for p, stamp in mtimes.items())
assert cssPath.stat().st_mode & 0o777 == 0o640 and products[0].stat().st_mode & 0o777 == 0o600
before = {p: p.read_bytes() for p in [cssPath, *products]}
for mode, code in (("fail", 41), ("late-fail", 41), ("signal", 143), ("missing", 1), ("empty", 1), ("link", 1), ("extra", 1)):
    run(FONT_WEB_MODE=mode, code=code)
    assert all(p.read_bytes() == data for p, data in before.items()), mode
    assert not list(project.rglob(".sdk-font-web-*")), mode
run("--formats", "woff2,woff", "-o", "-", code=0)
assert (destination / "Family-Regular.woff2").is_file()
malicious = source / (name + ".ttf")
malicious.write_bytes(b"literal filename")
inputs[malicious] = malicious.read_bytes()
result = run("--formats", "woff", "-o", "-")
assert quote("lib/fonts/" + name + ".woff", safe="/").encode() in result.stdout
assert b"vendor stdout" not in result.stdout and not (project / "PWNED").exists()
run("--source", str(source), "--destination", "out fonts", "--formats", "woff", "-o", "custom site/fonts.css")
assert b"../out%20fonts/" in (project / "custom site/fonts.css").read_bytes()
count = len(record.read_text().splitlines())
for args in (("--formats", "eot"), ("--formats", "woff,woff"), ("--source", "missing"), ("--destination", "src/fonts"), ("-o", str(existing), str(existing))):
    run(*args, code=1)
    assert len(record.read_text().splitlines()) == count
(source / "linked.ttf").symlink_to(existing)
run(code=1)
(source / "linked.ttf").unlink()
linked = project / "linked output"
linked.symlink_to(root, target_is_directory=True)
run("-o", str(linked / "fonts.css"), code=1)
os.link(cssPath, project / "hardlinked.css")
run(code=1)
(project / "hardlinked.css").unlink()
run("--fontforge", str(root / "missing-fontforge"), code=1)
assert all(p.read_bytes() == contents for p, contents in inputs.items())
assert (destination / "Stale-Regular.woff").read_bytes() == b"unrelated"
assert not (root / "fonts.css").exists() and not list(project.rglob(".sdk-font-web-*"))
assert run("--help").returncode == 0
PY

# Standalone font-name helper runs from a copied executable without an SDK checkout.
: > "$FAKE_LOG"
SDK_FONT_HELPER="$sdk/bin/sdk-font-anonymize" FONT_FIXTURE="$work/font-helper" python3 - <<'PY'
import os, shutil, subprocess
from pathlib import Path

root = Path(os.environ["FONT_FIXTURE"])
root.mkdir()
standalone = root / "standalone bin"
standalone.mkdir()
helper = standalone / "sdk-font-anonymize"
shutil.copy2(os.environ["SDK_FONT_HELPER"], helper)
regular = "Fd20a17f542b5c90136e89f96f9fd485986584ded"
bold = "F15de69b96d0078e718a88e0576dffde9f658f42b"
family = "F4232b28cba2d00165c4e1492eb27a5df6ecfb492"
alias = "F53a02533c7b11cb094c61755f132d5e6bc42e569"
single = "F9e4d79504df47e28b4ce3ecc016f14e835758408"
single_family = "Fa6576738062bbd40cd87cb9f0962086f0ffa3b1d"
fonts = root / "font files"
styles = root / "style files"
fonts.mkdir()
styles.mkdir()
originals = {"Demo-Regular.woff": b"\x00\xfffont-regular", "Demo-Regular.woff2": b"\x00\xfefont-woff2",
    "Demo-Bold.ttf": b"\x00\xfdfont-bold", "F-Regular.woff": b"\x00\xfcfont-F", "Plain.ttf": b"skipped"}
for name, data in originals.items():
    (fonts / name).write_bytes(data)
(fonts / "Demo-Regular.woff").chmod(0o640)
(fonts / "nested").mkdir()
(fonts / "nested" / "Demo-Regular.woff").write_bytes(b"nested ignored")
css = styles / "literal;$(touch FONT-PWNED).css"
text = '@font-face{font-family:"Demo";src:url("../font files/Demo-Regular.woff2")}\r\n.x{font-family:DemoRegular;} .y{font-family:F;} .z{content:"DemoExtended ☃";}\r\n'
css.write_bytes(text.encode())
css.chmod(0o640)
(styles / "extra.pcss").write_text(".extra{font-family:Demo;}")

def invoke(*args):
    return subprocess.run([str(helper), *map(str, args)], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)

result = invoke("--fonts", fonts, "-f", fonts / "Demo-Bold.ttf", "--css", styles, "-c", css, "-vv")
assert result.returncode == 0, result.stderr
expected = text.replace("Demo-Regular", regular).replace("DemoRegular", alias).replace('"Demo"', '"' + family + '"').replace("family:F;", "family:" + single_family + ";")
assert css.read_bytes() == expected.encode()
assert (styles / "extra.pcss").read_text() == ".extra{font-family:" + family + ";}"
for name, data in originals.items():
    assert (fonts / name).read_bytes() == data
for source, target in (("Demo-Regular.woff", regular + ".woff"), ("Demo-Regular.woff2", regular + ".woff2"),
        ("Demo-Bold.ttf", bold + ".ttf"), ("F-Regular.woff", single + ".woff")):
    assert (fonts / target).read_bytes() == originals[source]
assert (fonts / (regular + ".woff")).stat().st_mode & 0o777 == 0o640
assert css.stat().st_mode & 0o777 == 0o640
assert not (fonts / "nested" / (regular + ".woff")).exists()
snapshot = {path: (path.read_bytes(), path.stat().st_mtime_ns) for path in [css, *fonts.glob("F*.woff*")]}
result = invoke("-f", fonts, "-c", styles)
assert result.returncode == 0, result.stderr
assert snapshot == {path: (path.read_bytes(), path.stat().st_mtime_ns) for path in snapshot}
assert not (root / "FONT-PWNED").exists()

for kind in ("conflict", "symlink", "dangling", "css-symlink", "css-hardlink", "bad-utf8", "missing"):
    case = root / kind
    case.mkdir()
    source = case / "Demo-Regular.woff"
    source.write_bytes(b"source bytes")
    target = case / (regular + ".woff")
    stylesheet = case / "font.css"
    stylesheet.write_bytes(b"font-family:Demo;")
    outside = case / "user-file"
    outside.write_bytes(b"preserved user content")
    if kind == "conflict":
        target.write_bytes(b"conflicting font")
    elif kind in {"symlink", "dangling"}:
        target.symlink_to(outside if kind == "symlink" else case / "not-created")
    elif kind == "css-symlink":
        stylesheet.unlink()
        stylesheet.symlink_to(outside)
    elif kind == "css-hardlink":
        outside.write_bytes(b"font-family:Demo;")
        stylesheet.unlink()
        os.link(outside, stylesheet)
    elif kind == "bad-utf8":
        stylesheet.write_bytes(b"\xfffont-family:Demo;")
    before = stylesheet.read_bytes()
    user_before = outside.read_bytes()
    result = invoke("-f", source if kind != "missing" else case / "Missing-Regular.woff", "-c", stylesheet)
    assert result.returncode != 0, (kind, result.stderr)
    assert stylesheet.read_bytes() == before and outside.read_bytes() == user_before
    if kind == "conflict":
        assert target.read_bytes() == b"conflicting font"
    elif kind in {"symlink", "dangling"}:
        assert target.is_symlink()
    else:
        assert not target.exists()

linked = root / "linked-fonts"
linked.symlink_to(fonts, target_is_directory=True)
assert invoke("-f", linked).returncode != 0
input_link = root / "Alias-Regular.woff"
input_link.symlink_to(fonts / "Demo-Regular.woff")
assert invoke("-f", input_link).returncode != 0
assert invoke("--help").returncode == 0
assert invoke().returncode == 0
assert not list(root.rglob(".sdk-font-*"))
PY
[[ ! -s "$FAKE_LOG" ]]

# Standalone selected-file typechecking uses a private, always-cleaned config.
SDK_TYPECHECK_HELPER="$sdk/bin/sdk-typecheck" TYPECHECK_FIXTURE="$work/typecheck-helper" python3 - <<'PY'
import json, os, shutil, subprocess
from pathlib import Path

root = Path(os.environ["TYPECHECK_FIXTURE"])
root.mkdir()
bin_dir = root / "standalone bin"
bin_dir.mkdir()
helper = bin_dir / "sdk-typecheck"
shutil.copy2(os.environ["SDK_TYPECHECK_HELPER"], helper)
tool_dir = root / "tool bin"
tool_dir.mkdir()
runner = tool_dir / "fake bun"
runner.write_text('''#!/usr/bin/env python3
import json, os, signal, sys
from pathlib import Path
assert sys.argv[1:6] == ["x", "--no-install", "--package", "typescript", "tsc"], sys.argv
assert sys.argv[6] == "--project" and sys.argv[8:] == ["--noEmit"], sys.argv
path = Path(sys.argv[7])
text = path.read_text()
entry = {"path": str(path), "cwd": str(Path.cwd()), "text": text, "mode": path.stat().st_mode & 0o777}
if path.name.startswith(".sdk-typecheck-"):
    entry["config"] = json.loads(text)
with open(os.environ["TYPECHECK_RECORD"], "a") as stream:
    stream.write(json.dumps(entry) + "\\n")
print("fake compiler stdout")
print("fake compiler stderr", file=sys.stderr)
if os.environ.get("TSC_SIGNAL"):
    os.kill(os.getpid(), signal.SIGTERM)
sys.exit(int(os.environ.get("TSC_STATUS", "0")))
''')
runner.chmod(0o755)
caller = root / "consumer cwd"
caller.mkdir()
project_dir = caller / "project settings"
project_dir.mkdir()
base = project_dir / "tsconfig.json"
base_text = '// JSONC belongs to TypeScript, not the helper\n{"compilerOptions":{"strict":true,"baseUrl":"./source"},"include":["old/**/*.ts"],"references":[{"path":"../other"}]}\n'
base.write_text(base_text)
default = caller / "tsconfig.json"
default.write_text('{"compilerOptions":{"strict":true}}\n')
sources = []
for name in ('first.ts', 'literal";$(touch TYPECHECK-PWNED).tsx', 'module.mts', 'common.cts', '-leading.ts'):
    path = caller / name
    path.write_text("export const fixture = true;\n")
    sources.append(path)
record = root / "invocations.jsonl"
environment = {**os.environ, "TYPECHECK_RECORD": str(record), "BUN": str(runner)}

def invoke(*args, **env):
    return subprocess.run([str(helper), *map(str, args)], cwd=caller, env={**environment, **env},
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)

result = invoke()
assert result.returncode == 0 and b"EOK" not in result.stdout, result.stderr
entry = json.loads(record.read_text().splitlines()[-1])
assert entry["path"] == str(default) and entry["cwd"] == str(caller) and "config" not in entry
result = invoke("--bun", runner, "--project", project_dir, *[path.name for path in sources[:-1]], sources[0].name, BUN="missing-overridden-bun")
assert result.returncode == 0 and result.stdout.endswith(b"EOK\n"), result.stderr
entry = json.loads(record.read_text().splitlines()[-1])
assert entry["cwd"] == str(project_dir) and entry["mode"] == 0o600
assert entry["config"] == {"extends": str(base), "files": [str(path) for path in sources[:-1]], "include": [], "exclude": []}
assert not Path(entry["path"]).exists() and base.read_text() == base_text
assert not (caller / "TYPECHECK-PWNED").exists()
result = invoke("--project", base, "--", sources[-1].name)
assert result.returncode == 0, result.stderr
assert json.loads(record.read_text().splitlines()[-1])["config"]["files"] == [str(sources[-1])]
for env, expected in (({"TSC_STATUS": "2"}, 2), ({"TSC_SIGNAL": "1"}, 143)):
    result = invoke("--project", base, sources[0], **env)
    assert result.returncode == expected and result.stdout.endswith(b"EFAIL\n"), result.stderr
    entry = json.loads(record.read_text().splitlines()[-1])
    assert not Path(entry["path"]).exists()
result = invoke(TSC_STATUS="3")
assert result.returncode == 3 and b"EFAIL" not in result.stdout
count = len(record.read_text().splitlines())
for args in (("--project", caller / "missing.json"), ("missing.ts",), ("README.md",), ("--bun", root / "missing-bun", sources[0])):
    assert invoke(*args).returncode != 0
    assert len(record.read_text().splitlines()) == count
default.unlink()
assert invoke().returncode != 0
assert invoke("--help").returncode == 0
assert not list(caller.rglob(".sdk-typecheck-*"))
assert base.read_text() == base_text
PY

# Standalone symbols retain stable rows and never publish a partial ctags result.
SDK_SYMBOLS_HELPER="$sdk/bin/sdk-symbols" SDK_SYMBOLS_SHELL="$sdk/bin/sdk-symbols.sh" SYMBOLS_FIXTURE="$work/symbols-helper" python3 - <<'PY'
import json, os, shutil, subprocess
from pathlib import Path

root = Path(os.environ["SYMBOLS_FIXTURE"])
root.mkdir()
bin_dir = root / "standalone bin"
bin_dir.mkdir()
helper = bin_dir / "sdk-symbols"
shutil.copy2(os.environ["SDK_SYMBOLS_HELPER"], helper)
shell = bin_dir / "sdk-symbols.sh"
shutil.copy2(os.environ["SDK_SYMBOLS_SHELL"], shell)
runner = root / "fake ctags"
runner.write_text('''#!/usr/bin/env python3
import json, os, signal, sys
from pathlib import Path
assert sys.argv[1:6] == ["--output-format=json", "--fields=+Kne", "--extras=+q", "-f", "-"], sys.argv
path = Path(sys.argv[-1])
assert path.is_absolute() and path.is_file()
with open(os.environ["SYMBOLS_RECORD"], "a") as stream:
    stream.write(json.dumps(sys.argv[1:]) + "\\n")
mode = os.environ.get("CTAGS_MODE", "ok")
if mode == "signal":
    os.kill(os.getpid(), signal.SIGTERM)
if mode == "malformed":
    print("not JSON")
    sys.exit(0)
if mode == "record":
    print('{"_type":"tag","kind":123,"name":"bad"}')
    sys.exit(0)
if mode == "unsafe":
    print('{"_type":"tag","kind":"variable","name":"bad;row"}')
    sys.exit(0)
print('{"_type":"ptag","name":"JSON_OUTPUT_VERSION","path":"1.0"}')
for kind, name in [("class", "Thing"), ("variable", "zeta"), ("variable", "zeta"), ("local", "hidden"), ("parameter", "arg"), ("method", "run"), ("method", "Thing.run")]:
    print(json.dumps({"_type": "tag", "kind": kind, "name": name}))
if mode == "fail" or (mode == "late-fail" and path.name == "z.ts"):
    print("fake ctags failure", file=sys.stderr)
    sys.exit(47)
''')
runner.chmod(0o755)
caller = root / "consumer cwd"
(caller / "src" / "nested").mkdir(parents=True)
(caller / "src" / "a.py").write_text("class Thing: pass\n")
module = caller / "src" / "nested" / "module.ts"
module.write_text('''import Default, {
  named as Alias, type Thing as TypeLocal, money as $alias
} from "pkg";
import * as NS from "other";
import "side-effect";
export { Alias as published, Default };
export type { TypeLocal as TypePublic };
export * as facade from "pkg";
''')
(caller / "src" / "nested" / "cycle").symlink_to(caller / "src", target_is_directory=True)
(caller / "src" / ".hidden").mkdir()
(caller / "src" / ".hidden" / "ignored.ts").write_text("ignored")
(caller / "src" / "extensionless").write_text("ignored")
record = root / "invocations.jsonl"
environment = {**os.environ, "SDK_CTAGS": str(runner), "SYMBOLS_RECORD": str(record)}

def invoke(*args, cwd=caller, **env):
    return subprocess.run([str(helper), *map(str, args)], cwd=cwd, env={**environment, **env},
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)

result = invoke()
assert result.returncode == 0, result.stderr
base = [("class", "Thing"), ("method", "Thing.run"), ("variable", "zeta")]
expected = {";".join((name, kind, symbol)) for name in ("src/a.py", "src/nested/module.ts") for kind, symbol in base}
expected.update(";".join(("src/nested/module.ts", "import", name)) for name in ("Default", "Alias", "TypeLocal", "$alias", "NS"))
expected.update(";".join(("src/nested/module.ts", "export", name)) for name in ("published", "Default", "TypePublic", "facade"))
assert result.stdout.decode().splitlines() == sorted(expected), result.stdout
calls = [json.loads(line) for line in record.read_text().splitlines()]
assert len(calls) == 2 and all("ignored" not in row[-1] and "extensionless" not in row[-1] for row in calls)
result = invoke("--ctags", runner, "src", module, SDK_CTAGS="missing-overridden-ctags")
assert result.returncode == 0 and result.stdout.decode().splitlines() == sorted(expected), result.stderr
literal = caller / "source $(touch SYMBOL-PWNED).ts"
literal.write_text("export const zeta = 1;\n")
result = invoke(literal)
assert result.returncode == 0 and literal.name in result.stdout.decode()
assert not (caller / "SYMBOL-PWNED").exists()
for mode, status in (("fail", 47), ("signal", 143), ("malformed", 1), ("record", 1), ("unsafe", 1)):
    result = invoke("src", CTAGS_MODE=mode)
    assert result.returncode == status and result.stdout == b"", (mode, result.stderr, result.stdout)
(caller / "src" / "z.ts").write_text("export const later = true;\n")
result = invoke("src", CTAGS_MODE="late-fail")
assert result.returncode == 47 and result.stdout == b"" and b"fake ctags failure" in result.stderr
count = len(record.read_text().splitlines())
for name in ("bad;row.ts", "bad\nrow.ts"):
    path = caller / name
    path.write_text("fixture")
    assert invoke(path).returncode != 0
    assert len(record.read_text().splitlines()) == count
assert invoke("missing.ts").returncode != 0
assert invoke(caller / "src" / "nested" / "cycle").returncode != 0
assert invoke("src/a.py", SDK_CTAGS=str(root / "missing-ctags")).returncode != 0
bad_utf8 = caller / "bad-utf8.ts"
bad_utf8.write_bytes(b"\xff")
assert invoke(bad_utf8).returncode != 0
empty = root / "empty"
empty.mkdir()
assert invoke(cwd=empty).returncode == 0
assert invoke("--help").returncode == 0
# The compatibility name shares the implementation, CLI and status without a shell loader.
def shellInvoke(*args, binary=shell, legacy=False, **env):
    selected = {**environment, **env}
    if legacy:
        selected.pop("SDK_CTAGS", None)
    return subprocess.run([str(binary), *map(str, args)], cwd=caller, env=selected,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)

for args in (("src/a.py",), (literal,), ("src",), ("--help",)):
    primary = invoke(*args)
    compatibility = shellInvoke(*args)
    assert compatibility.returncode == primary.returncode and compatibility.stdout == primary.stdout
result = shellInvoke("src/a.py", legacy=True, CTAGS=str(runner))
assert result.returncode == 0 and result.stdout == invoke("src/a.py").stdout, result.stderr
assert shellInvoke("src/a.py", CTAGS="missing-legacy-ctags").returncode == 0
assert shellInvoke("src/a.py", SDK_CTAGS="", CTAGS=str(runner)).returncode != 0
assert shellInvoke("--ctags", runner, "src/a.py", SDK_CTAGS="missing", CTAGS="missing").returncode == 0
for mode, status in (("fail", 47), ("signal", 143), ("malformed", 1), ("late-fail", 47)):
    result = shellInvoke("src", CTAGS_MODE=mode)
    assert result.returncode == status and result.stdout == b"", (mode, result)
result = shellInvoke("src/a.py", legacy=True, CTAGS=f"{runner} ; touch SHELL-PWNED")
assert result.returncode != 0 and not result.stdout and not (caller / "SHELL-PWNED").exists()
links = root / "linked bin"
links.mkdir()
link = links / "sdk-symbols.sh"
link.symlink_to(shell)
assert shellInvoke("src/a.py", binary=link).stdout == invoke("src/a.py").stdout
isolated = root / "missing companion"
isolated.mkdir()
shutil.copy2(shell, isolated / shell.name)
result = shellInvoke("src/a.py", binary=isolated / shell.name)
assert result.returncode == 127 and not result.stdout and b"sdk-symbols" in result.stderr
assert not list(root.rglob("tags"))
PY

# Standalone collation uses only Python and caller-relative, read-only inputs.
SDK_COLLATE_HELPER="$sdk/bin/sdk-collate" COLLATE_FIXTURE="$work/collate helper" python3 - <<'PY'
import csv, io, json, os, pathlib, shutil, subprocess
root = pathlib.Path(os.environ["COLLATE_FIXTURE"])
root.mkdir()
helper = root / "sdk-collate"
shutil.copy2(os.environ["SDK_COLLATE_HELPER"], helper)
project = root / "project with spaces"
project.mkdir()

def run(*args, ok=True):
    result = subprocess.run([str(helper), *args], cwd=project, text=True, capture_output=True)
    if ok:
        assert result.returncode == 0, result.stderr
    else:
        assert result.returncode != 0 and not result.stdout, result
        assert "sdk-collate:" in result.stderr
    return result.stdout

header = ["ID", "Source", "Type", "Value", "Translation"]
assert list(csv.reader(io.StringIO(run()))) == [header]
(project / "components/widget").mkdir(parents=True)
(project / "components/widget/a.xml").write_text('<root>Hello   <b>world</b> again &amp; again</root>')
(project / "components/widget/b.xml.paml").write_text('<root>Hello</root>')
(project / "data").mkdir()
(project / "data/menu.json").write_text(json.dumps({"items": [{"label": "Save"}, {"label": "Cancel"}], "names": {"Key": 1}, "direct": "Direct", "punctuated.key": "Literal", "duplicate": "Hello"}))
(project / "data/list.json").write_text('["Array root"]')
(project / "src/data").mkdir(parents=True)
(project / "src/data/collate.json").write_text(json.dumps({"strings": {"common": ["Static", "Hello"]}, "json": {"menu": ["items.*.label", ["names", "."], ["direct", "@"], ["punctuated.key"], "duplicate"], "list": ["0"]}}))
(project / "src/data/string-templates.json").write_text(json.dumps({"colors": ["red", "blue"], "templates": {"color": {"template": "Color: {value}", "values": "colors"}}}))
before = {p: p.read_bytes() for p in project.rglob("*") if p.is_file()}
output = run()
rows = list(csv.reader(io.StringIO(output)))
assert rows[0] == header
assert [r[3] for r in rows[1:]] == ["Hello", "world", "again & again", "Static", "Array root", "Cancel", "Direct", "Key", "Literal", "Save", "red", "blue", "Color: {value}", "color-red", "color-blue"], rows
assert next(r for r in rows if r[3] == "Save")[1] == "menu.items.0.label"
assert next(r for r in rows if r[3] == "Hello")[1] == "widget"
assert next(r for r in rows if r[3] == "color-red")[:3] == ["color-red", "templates.color", "template"]
assert run() == output
assert all(p.read_bytes() == contents for p, contents in before.items())

# Explicit paths do not require the conventional layout; configured strings work without data files.
(project / "custom ; components").mkdir()
(project / "custom ; components/a.xml").write_text('<root>Custom</root>')
(project / "custom config.json").write_text('{"strings":{"group":["Configured"]}}')
(project / "custom templates.json").write_text('{}')
custom = list(csv.reader(io.StringIO(run("--components", "custom ; components", "--data", "absent", "--config", "custom config.json", "--templates", "custom templates.json"))))
assert [r[3] for r in custom[1:]] == ["Custom", "Configured"]
run("--config", "missing.json", ok=False)
(project / "bad config.json").write_text('[]')
run("--config", "bad config.json", ok=False)
(project / "components/widget/z.xml").write_text('<broken>')
run(ok=False)
(project / "components/widget/z.xml").unlink()
(project / "data/z.json").write_text('{broken')
run(ok=False)
(project / "data/z.json").unlink()
(project / "bad config.json").write_text('{"json":{"menu":["items.99.label"]}}')
run("--config", "bad config.json", ok=False)
(project / "bad templates.json").write_text('{"templates":{"bad":{"values":"missing"}}}')
run("--templates", "bad templates.json", ok=False)

def writeCSV(name, rows):
    with (project / name).open("w", newline="", encoding="utf-8") as stream:
        csv.writer(stream).writerows([header, *rows])

writeCSV("one ; not-code.csv", [["*", "x", "text", "Hello", "Bonjour"], ["*", "x", "text", "Empty", ""], ["*", "x", "text", "Line\nquote\"", "Ligne\nété"]])
writeCSV("two.csv", [["*", "x", "text", "Hello", "Salut"], ["*", "x", "text", "Second", "Deux"]])
translations = json.loads(run("one ; not-code.csv", "two.csv"))
assert translations == {"Hello": "Salut", 'Line\nquote"': "Ligne\nété", "Second": "Deux"}
assert json.loads(run("-d", "fallback", "one ; not-code.csv"))["Empty"] == "fallback"
assert json.loads(run("--default", "", "one ; not-code.csv"))["Empty"] == ""
shutil.copyfile(project / "two.csv", project / "-leading.csv")
assert json.loads(run("--", "-leading.csv"))["Second"] == "Deux"
(project / "bad.csv").write_text('wrong,header\n')
run("one ; not-code.csv", "bad.csv", ok=False)
(project / "bad.csv").write_text(','.join(header) + '\nshort,row\n')
run("one ; not-code.csv", "bad.csv", ok=False)
(project / "bad.csv").write_bytes(b'\xff')
run("bad.csv", ok=False)
run("missing.csv", ok=False)
assert all(p.read_bytes() == contents for p, contents in before.items())
PY

# Standalone metadata rewriting never commits, evaluates project configuration or follows source links.
SDK_META_HELPER="$sdk/bin/sdk-meta" META_FIXTURE="$work/meta helper" REAL_GIT="$real_git" SDK_SOURCE="$sdk" python3 - <<'PY'
import os, pathlib, shutil, subprocess
root = pathlib.Path(os.environ["META_FIXTURE"])
root.mkdir()
helper = root / "sdk-meta"
shutil.copy2(os.environ["SDK_META_HELPER"], helper)
project = root / "project with spaces "
project.mkdir()
git = os.environ["REAL_GIT"]
env = {**os.environ, "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_TEMPLATE_DIR": str(root / "no-hooks")}
(root / "no-hooks").mkdir()

def gitRun(*args, cwd=project):
    return subprocess.check_output([git, "-c", "core.hooksPath=/dev/null", "-c", "advice.detachedHead=false", *args], cwd=cwd, env=env)

def run(*args, code=0, cwd=project):
    result = subprocess.run([str(helper), "--git", git, *args], cwd=cwd, env=env, capture_output=True, text=True)
    assert result.returncode == code, result
    return result

gitRun("init", "--quiet")
(project / "Makefile.kmk").write_text('LICENSE ?= "ISC" # a literal, never evaluated\n')
python = project / "a.py"
body = b'print("keep body")\n# License: body text, not metadata\nlast_line = 1'
original = b'#!/usr/bin/env python3\n# Project: Demo\n# Author: Example\n# License: Old\n# Created: 1900-01-01\n# Modified: yesterday\n\n' + body
python.write_bytes(original)
python.chmod(0o751)
(project / "literal[1].py").write_text('# Project: Literal\n\nx = 1\n')
(project / "literal1.py").write_text('# Project: Not selected\n\nx = 2\n')
(project / "name;$(touch injected).kmk").write_text('# Project: Literal argv\n\nVALUE = 1\n')
(project / "script.js").write_bytes(b'#!/usr/bin/env node\r\n// Project: Demo\r\n// Updated: old\r\n\r\nconsole.log("keep");\r\n')
(project / "no-header.py").write_text('print("no metadata")\n')
(project / "empty.kmk").touch()
(project / "ignored.md").write_text('# Project: Markdown\n')
gitRun("add", "--", ".")
(project / "untracked.py").write_text('# Project: Untracked\n')
before = {p: p.read_bytes() for p in project.iterdir() if p.is_file()}
check = run("--check", code=1)
assert not check.stderr and "a.py" in check.stdout
assert all(p.read_bytes() == content for p, content in before.items())
assert not list(project.glob(".sdk-meta-*"))
run("literal[1].py")
assert '# License: ISC' in (project / "literal[1].py").read_text()
assert (project / "literal1.py").read_bytes() == before[project / "literal1.py"]
run()
assert python.read_bytes().endswith(body)
assert python.read_bytes().startswith(b'#!/usr/bin/env python3\n# Project: Demo\n# Author: Example\n# License: ISC\n')
assert b'# Created:' not in python.read_bytes() and b'# Modified:' not in python.read_bytes()
assert python.stat().st_mode & 0o777 == 0o751
assert b'# License: ISC' in (project / "name;$(touch injected).kmk").read_bytes() and not (project / "injected").exists()
assert (project / "script.js").read_bytes() == b'#!/usr/bin/env node\r\n// Project: Demo\r\n// License: ISC\r\n\r\nconsole.log("keep");\r\n'
for name in ("no-header.py", "empty.kmk", "ignored.md", "untracked.py"):
    assert (project / name).read_bytes() == before[project / name]
mtime = python.stat().st_mtime_ns
assert not run().stdout and not run("--check").stdout
assert python.stat().st_mtime_ns == mtime

# License files are authoritative, but an explicit identifier can bypass unsupported text.
(project / "LICENSE").write_text('Permission is hereby granted, free of charge, to any person obtaining a copy')
run("a.py")
assert b'# License: MIT\n' in python.read_bytes()
(project / "LICENSE").write_text('Apache License\nVersion 2.0')
run("a.py")
assert b'# License: Apache-2.0\n' in python.read_bytes()
(project / "LICENSE").write_text('Custom terms')
saved = python.read_bytes()
assert 'supply --license' in run("a.py", code=1).stderr
assert python.read_bytes() == saved
run("--license", "Private", "a.py")
assert b'# License: Private\n' in python.read_bytes()
run("--license", '$(touch injected)', "a.py", code=1)
assert not (project / "injected").exists()
(project / "LICENSE").unlink()

# Validate all selected files before publishing any updates.
python.write_bytes(original)
(project / "z-bad.py").write_bytes(b'# Project: bad\n\xff')
gitRun("add", "--", "z-bad.py")
run(code=1)
assert python.read_bytes() == original
gitRun("rm", "--cached", "--quiet", "--", "z-bad.py")
(project / "z-bad.py").unlink()
external = root / "external.py"
external.write_text('# Project: External\n')
(project / "z-link.py").symlink_to(external)
gitRun("add", "--", "z-link.py")
run(code=1)
assert python.read_bytes() == original and external.read_text() == '# Project: External\n'
gitRun("rm", "--cached", "--quiet", "--", "z-link.py")
(project / "z-link.py").unlink()
os.link(python, project / "z-hard.py")
gitRun("add", "--", "z-hard.py")
run(code=1)
assert python.read_bytes() == original
gitRun("rm", "--cached", "--quiet", "--", "z-hard.py")
(project / "z-hard.py").unlink()
(project / "linked").symlink_to(root, target_is_directory=True)
run("linked", code=1)
run(str(external), code=1)
run("missing.py", code=1)
run("--git", str(root / "missing-git"), code=1)
assert not list(project.rglob(".sdk-meta-*"))
assert subprocess.run([git, "rev-parse", "--verify", "HEAD"], cwd=project, env=env, capture_output=True).returncode != 0

# Existing real history supplies dates; clone locally and never create a commit.
clone = root / "existing history"
gitRun("clone", "--quiet", "--no-hardlinks", "--", os.environ["SDK_SOURCE"], str(clone), cwd=root)
revision = gitRun("rev-parse", "HEAD", cwd=clone)
created = gitRun("log", "--diff-filter=A", "--follow", "--format=%cs", "--", "Makefile.kmk", cwd=clone).decode().splitlines()[-1]
updated = gitRun("log", "-1", "--format=%cs", "--", "Makefile.kmk", cwd=clone).decode().strip()
target = clone / "Makefile.kmk"
target.write_text('# Project: History\n# Author: Example\n# Created: stale\n# Modified: stale\n\nKEEP = "body"\n')
(clone / "subdirectory").mkdir()
run("--license", "MIT", "--check", "../Makefile.kmk", code=1, cwd=clone / "subdirectory")
run("--license", "MIT", "../Makefile.kmk", cwd=clone / "subdirectory")
text = target.read_text()
assert f'# Created: {created}\n# Updated: {updated}\n' in text
assert '# License: MIT\n' in text and '# Modified:' not in text and text.endswith('KEEP = "body"\n')
assert gitRun("rev-parse", "HEAD", cwd=clone) == revision
assert not run("--license", "MIT", "--check", "Makefile.kmk", cwd=clone).stdout
assert not list(clone.rglob(".sdk-meta-*"))

# A failed Git boundary or a simulated concurrent editor cannot replace user content.
wrapper = root / "git wrapper"
wrapper.write_text('#!/usr/bin/env python3\nimport sys\nsys.stderr.write("fixture failure\\n")\nsys.exit(51)\n')
wrapper.chmod(0o755)
saved = target.read_bytes()
run("--git", str(wrapper), "--license", "MIT", "Makefile.kmk", code=1, cwd=clone)
assert target.read_bytes() == saved
marker = root / "edited"
wrapper.write_text('#!/usr/bin/env python3\nimport os,pathlib,sys\n' +
    f'marker=pathlib.Path({str(marker)!r})\n' +
    f'target=pathlib.Path({str(target)!r})\n' +
    'if "log" in sys.argv and not marker.exists():\n target.write_bytes(b"user edit\\n"); marker.touch()\n' +
    f'os.execv({git!r}, [{git!r}, *sys.argv[1:]])\n')
target.write_text('# Project: History\n# License: Old\n\nKEEP = "body"\n')
result = run("--git", str(wrapper), "--license", "MIT", "Makefile.kmk", code=1, cwd=clone)
assert 'source changed' in result.stderr and target.read_bytes() == b'user edit\n'
assert not list(clone.rglob(".sdk-meta-*"))
PY

# Historical ownership cleanup preserves modified outputs and unmanaged content.
mkdir "$work/external-checkout"
printf 'external work\n' > "$work/external-checkout/unrelated.txt"
ln -s "$work/external-checkout" vendor/development
printf 'user-modified output\n' > out/dist/lib/js/library/a.js
printf 'unmanaged\n' > out/dist/unmanaged.txt
kame do clean > "$work/clean.log" 2>&1 || { cat "$work/clean.log"; exit 1; }
[[ $(cat out/dist/lib/js/library/a.js) == 'user-modified output' ]]
[[ -s out/dist/unmanaged.txt && -s user-config && -s .opencode/skills/user-owned ]]
[[ -s vendor/pkg/unrelated.txt && -s out/run/terraform/staging/terraform.tfstate ]]
[[ $(cat "$work/external-checkout/unrelated.txt") == 'external work' ]]

# Real local VCS fixture: reuse an existing commit, never create a commit.
# Only tagging is real and confined to the clone; push and rsync stay fake.
mkdir "$work/no-hooks"
"$real_git" -c core.hooksPath=/dev/null -c advice.detachedHead=false clone --quiet --no-tags --no-hardlinks --template="$work/no-hooks" -- "$sdk" "$work/vcs" > "$work/vcs-clone.log" 2>&1 || { cat "$work/vcs-clone.log"; exit 1; }
cat > "$work/vcs/.fixture.kmk" <<KM
SDK_PATH = "$sdk"
SDK_MODULES = ["release"]
SDK_CONFIGS = []
DIST_ALL = [./dist/release.txt]
RELEASE_DEPLOY_URI = "fake:fixture"
(include $sdk/src/km/sdk.kmk)
./dist/release.txt : ./VERSION ; [shell: kame]
	(str (std-version-text) "\n")
fixture-mutate :
	printf "99.99.99\n" > ./VERSION
KM
rm "$FAKE_BIN/git"
cat > "$FAKE_BIN/git" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf 'real-git-cwd <%s>\n' "\$PWD" >> "\$FAKE_LOG"
if [[ "\${1:-}" == push ]]; then
  printf 'intercepted Git push\n' >> "\$FAKE_LOG"
  exit 0
fi
if [[ "\${1:-}" == status ]]; then
  "$real_git" "\$@" | tee "$work/vcs-status.log"
  exit 0
fi
exec "$real_git" "\$@"
SH
chmod +x "$FAKE_BIN/git"
cd "$work/vcs"
mkdir -p .git/info
printf '/.kame/\n/.fixture.kmk\n' >> .git/info/exclude
# This repository historically committed a live engine lock. Do not weaken
# release validation: hide only that generated fixture entry in this clone.
if "$real_git" ls-files --error-unmatch .kame/outputs/lock >/dev/null 2>&1; then
  "$real_git" update-index --skip-worktree -- .kame/outputs/lock
fi
revision=$("$real_git" rev-parse HEAD)
version=$(cat VERSION)
printf 'pending user work\n' > unrelated.txt
if kame -f ./.fixture.kmk RELEASE_REVISION="$revision" release > "$work/vcs-dirty.log" 2>&1; then exit 1; fi
[[ $(cat unrelated.txt) == 'pending user work' ]]
[[ -z $("$real_git" tag --list) ]]
rm unrelated.txt
cp VERSION "$work/vcs-original-version"
if kame -f ./.fixture.kmk RELEASE_REVISION="$revision" --set 'CHECK_ALL=["fixture-mutate"]' release > "$work/vcs-mutating-gate.log" 2>&1; then exit 1; fi
[[ $(cat VERSION) == 99.99.99 ]]
[[ -z $("$real_git" tag --list) ]]
cp "$work/vcs-original-version" VERSION
kame -f ./.fixture.kmk RELEASE_REVISION="$revision" release > "$work/vcs-release.log" 2>&1 || { cat "$work/vcs-release.log"; exit 1; }
[[ $("$real_git" rev-parse "v$version") == "$revision" ]]
[[ $("$real_git" rev-parse HEAD) == "$revision" ]]
[[ $(cat dist/release.txt) == "$version" ]]
[[ -z $("$real_git" status --porcelain --untracked-files=all) ]]
grep -q 'intercepted Git push' "$FAKE_LOG"

# Provision real local repositories without creating commits or contacting GitHub.
github_install() {
  kame do run --lang kash "$sdk/src/km/sdk/std/process.kash" "$sdk/src/km/sdk/github/install.kash" \
    -c '(github-install! args.0 args.1 args.2 args.3)' -- "$@"
}
mkdir -p "$work/local-remotes/owner" "$work/github-consumer"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TEMPLATE_DIR=$work/no-hooks
"$real_git" clone --quiet --bare --no-hardlinks -- "$sdk" "$work/local-remotes/owner/pkg.git"
"$real_git" -C "$work/local-remotes/owner/pkg.git" tag fixture-pin HEAD
pin=$("$real_git" -C "$work/local-remotes/owner/pkg.git" rev-parse HEAD)
older=$("$real_git" -C "$work/local-remotes/owner/pkg.git" rev-parse 'HEAD^')
cd "$work/github-consumer"
github_install ./deps ./run "$work/local-remotes" owner/pkg@fixture-pin > "$work/github-real.log" 2>&1 || { cat "$work/github-real.log"; exit 1; }
[[ $("$real_git" -C deps/pkg rev-parse HEAD) == "$pin" ]]
if "$real_git" -C deps/pkg symbolic-ref -q HEAD > /dev/null; then exit 1; fi
printf 'dirty fixture\n' >> deps/pkg/VERSION
printf 'untracked fixture\n' > deps/pkg/untracked.txt
before=$("$real_git" -C deps/pkg status --porcelain --untracked-files=all)
github_install ./deps ./run "$work/local-remotes" owner/pkg@fixture-pin > "$work/github-real-repeat.log" 2>&1 || { cat "$work/github-real-repeat.log"; exit 1; }
[[ $("$real_git" -C deps/pkg status --porcelain --untracked-files=all) == "$before" ]]
if github_install ./deps ./run "$work/local-remotes" "owner/pkg@$older" > "$work/github-real-mismatch.log" 2>&1; then exit 1; fi
grep -q 'Preserving checkout' "$work/github-real-mismatch.log"
[[ $("$real_git" -C deps/pkg rev-parse HEAD) == "$pin" ]]
[[ $("$real_git" -C deps/pkg status --porcelain --untracked-files=all) == "$before" ]]
if github_install ./deps ./run "$work/local-remotes" other/pkg > "$work/github-real-conflict.log" 2>&1; then exit 1; fi
grep -q 'Conflicting repository' "$work/github-real-conflict.log"
mv deps/pkg "$work/github-development"
ln -s "$work/github-development" deps/pkg
github_install ./deps ./run "$work/local-remotes" owner/pkg@fixture-pin > "$work/github-real-symlink.log" 2>&1 || { cat "$work/github-real-symlink.log"; exit 1; }
[[ -L deps/pkg && $(cat deps/pkg/untracked.txt) == 'untracked fixture' ]]
if github_install ./missing ./run "$work/local-remotes" owner/pkg@missing-revision > "$work/github-real-missing.log" 2>&1; then exit 1; fi
[[ ! -e missing/pkg && -z $(find missing -name '.sdk-clone.*' -print -quit) ]]
"$real_git" -c advice.detachedHead=false clone --quiet -- "$work/local-remotes/owner/pkg.git" "$work/github-nested"
cd "$work/github-nested"
mkdir -p deps/pkg
if github_install ./deps ./run "$work/local-remotes" owner/pkg > "$work/github-real-nested.log" 2>&1; then exit 1; fi
grep -q 'not a repository root' "$work/github-real-nested.log"
[[ -z $(find deps/pkg -mindepth 1 -print -quit) ]]

# Execute shipped example sources against disposable roots, never this checkout.
for example in hello-python web terraform; do
  mkdir "$work/example-$example"
  cp -a -- "$sdk/examples/$example/src" "$work/example-$example/src"
done
(cd "$work/example-hello-python" && kame -f "$sdk/examples/hello-python/Makefile.kmk" SDK_PATH="$sdk" dist) > "$work/example-python.log" 2>&1 || { cat "$work/example-python.log"; exit 1; }
[[ $(PYTHONPATH="$work/example-hello-python/dist/lib/py" python3 -B -S -m hello) == 'Hello from sdk.km' ]]
(cd "$work/example-web" && kame -f "$sdk/examples/web/Makefile.kmk" SDK_PATH="$sdk" build dist run) > "$work/example-web.log" 2>&1 || { cat "$work/example-web.log"; exit 1; }
[[ -s "$work/example-web/dist/www/index.html" && -s "$work/example-web/dist/www/lib/js/hello.js" ]]
(cd "$work/example-terraform" && kame -f "$sdk/examples/terraform/Makefile.kmk" SDK_PATH="$sdk" tf-plan workspace=demo) > "$work/example-tf.log" 2>&1 || { cat "$work/example-tf.log"; exit 1; }
cmp "$work/example-terraform/src/tf/main.tf" "$work/example-terraform/run/terraform/demo/main.tf"
printf 'All disposable consumer acceptance checks passed.\n'
