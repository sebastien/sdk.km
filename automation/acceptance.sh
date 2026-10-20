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
printf '%s' "$name" >> "$FAKE_LOG"
printf ' <%s>' "$@" >> "$FAKE_LOG"
printf '\n' >> "$FAKE_LOG"
case "$name" in
  uv)
    [[ ${FAIL_PY_PREP:-} != "${1:-}" ]] || exit 22
    [[ ${FAIL_GATE:-} != check || "$*" != *'ruff check'* ]] || exit 12
    [[ ${FAIL_GATE:-} != test || "$*" != *pytest* ]] || exit 13
    printf 'pythonpath <%s>\n' "${PYTHONPATH:-}" >> "$FAKE_LOG"
    ;;
  bun)
    [[ ${FAIL_NODE_PREP:-0} == 0 || ${1:-} != add ]] || exit 23
    [[ ${FAIL_GATE:-} != dist ]] || exit 14
    if [[ ${1:-} == x && ${2:-} == --package && ${3:-} == squint-cljs && ${4:-} == squint ]]; then
      output= extension=mjs source=
      while (( $# )); do
        case "$1" in
          --output-dir) output=$2; shift ;;
          --extension) extension=${2#.}; shift ;;
          *.cljs) source=$1 ;;
        esac
        shift
      done
      relative=${source#*/cljs/}
      target=$output/${relative%.cljs}.$extension
      mkdir -p "$(dirname "$target")"
      printf '// compiled\n' > "$target"
    else
      output= directory= entry=
      for argument do
        case "$argument" in --outdir=*) directory=${argument#*=} ;; --entry-naming=*) entry=${argument#*=} ;; esac
        if [[ ${previous:-} == --outfile ]]; then output=$argument; fi
        previous=$argument
      done
      if [[ -n "$output" ]]; then
        mkdir -p "$(dirname "$output")"
        printf '#!/bin/sh\nexit 0\n' > "$output"
      elif [[ -n "$directory" ]]; then
        mkdir -p "$directory"
        printf '// bundled\n' > "$directory/$entry"
      else printf '// module\n'; fi
    fi
    ;;
  tidy)
    output= source=
    while (( $# )); do
      case "$1" in -o) output=$2; shift ;; *.html) source=$1 ;; esac
      shift
    done
    cp -- "$source" "$output"
    exit "${TIDY_STATUS:-0}"
    ;;
  xsltproc) printf '<html>XML</html>\n' ;;
  terraform) [[ ${FAIL_TF:-0} == 0 ]] || exit 15 ;;
  git)
    case "$1" in
      rev-parse) printf '%040d\n' 1 ;;
      status) [[ ${DIRTY:-0} == 0 ]] || printf ' M unrelated\n' ;;
      remote) printf 'fake://origin\n' ;;
      clone)
        destination=${!#}
        mkdir -p "$destination/.git" "$destination/src/py/pkg"
        printf 'value = 3\n' > "$destination/src/py/pkg/__init__.py"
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
    ;;
  wrangler) [[ ${FAIL_WRANGLER:-0} == 0 ]] || exit 18 ;;
  mise)
    if [[ ${1:-} == x ]]; then shift 2; exec "$@"; fi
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
    output=
    while (( $# )); do
      if [[ "$1" == -o ]]; then output=$2; shift; fi
      shift
    done
    [[ -n "$output" ]] || exit 16
    printf '#!/bin/sh\nexit 0\n' > "$output"
    ;;
esac
SH
chmod +x "$FAKE_BIN/vendor"
for name in uv bun tidy xsltproc terraform git rsync brew curl aws wrangler mise opencode shellcheck custom-shellcheck shfmt; do ln -s vendor "$FAKE_BIN/$name"; done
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
if bash "$sdk/src/sh/archive.sh" ./out/dist "$archive" gz 1 > "$work/archive-empty.log" 2>&1; then exit 1; fi
[[ $(sha256sum "$archive") == "$before" ]]
mkdir "$work/failing-compressor"
printf '#!/bin/sh\nprintf partial\nexit 42\n' > "$work/failing-compressor/gzip"
chmod +x "$work/failing-compressor/gzip"
if PATH="$work/failing-compressor:$PATH" bash "$sdk/src/sh/archive.sh" ./out/dist "$archive" gz 1 lib/py/project/__init__.py > "$work/archive-failure.log" 2>&1; then exit 1; fi
[[ $(sha256sum "$archive") == "$before" ]]
[[ -z $(find out/dist/packages -name 'sample-fixture.tar.gz.*' -print -quit) ]]
ln -s lib/py/project/__init__.py out/dist/rejected-link
if sh "$sdk/src/sh/require-dist-files.sh" ./out/dist rejected-link > "$work/archive-symlink.log" 2>&1; then exit 1; fi
mkdir "$work/publish-external"
printf 'external\n' > "$work/publish-external/data"
ln -s "$work/publish-external" out/dist/rejected-parent
if sh "$sdk/src/sh/require-dist-files.sh" ./out/dist rejected-parent/data > "$work/archive-parent-link.log" 2>&1; then exit 1; fi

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
bash "$sdk/src/sh/link-config.sh" "$sdk/etc/_editorconfig" user-config
[[ $(cat user-config) == owned ]]
printf 'original\n' > config-source
bash "$sdk/src/sh/link-config.sh" ./config-source managed-config
printf 'refreshed\n' > config-source
bash "$sdk/src/sh/link-config.sh" ./config-source managed-config
[[ $(cat managed-config) == refreshed ]]
if bash "$sdk/src/sh/link-config.sh" "$sdk/etc/_editorconfig" managed-config 2>/dev/null; then exit 1; fi
[[ $(cat managed-config) == refreshed ]]
mkdir outside
ln -s outside linked
if bash "$sdk/src/sh/link-config.sh" "$sdk/etc/_editorconfig" linked/config 2>/dev/null; then exit 1; fi
if SECRETS_TEST=data bash "$sdk/src/sh/export-env.sh" linked/secret SECRETS_TEST 2>/dev/null; then exit 1; fi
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
REQUIRE_PREP_MARKER=$PWD/shell-prepared kame --set 'SDK_MODULES=["sh"]' --set 'PREP_ALL=["fixture-shell-prep"]' --set 'TESTS_SH=[]' SHELLCHECK=custom-shellcheck --set 'SHELLCHECK_OPTS=["--severity=warning" "--exclude=SC1091"]' sh-check > "$work/sh-source.log" 2>&1 || { cat "$work/sh-source.log"; exit 1; }
grep -q '^custom-shellcheck <--severity=warning> <--exclude=SC1091> .*<./source/sh/launch.sh>' "$FAKE_LOG"
! grep -q '<./spec/imports.test.sh>' "$FAKE_LOG"
rm shell-prepared
: > "$FAKE_LOG"
REQUIRE_PREP_MARKER=$PWD/shell-prepared kame --set 'SDK_MODULES=["sh"]' --set 'PREP_ALL=["fixture-shell-prep"]' --set 'SH_SOURCES=[]' --set 'SHFMT_OPTS=["-d" "-i" "4"]' sh-fmt sh-audit > "$work/sh-tests-only.log" 2>&1 || { cat "$work/sh-tests-only.log"; exit 1; }
grep -q '^shfmt <-d> <-i> <4> <./spec/imports.test.sh>$' "$FAKE_LOG"
grep -q '^shellcheck <./spec/imports.test.sh>$' "$FAKE_LOG"
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["sh"]' --set 'SH_AUDIT_SOURCES=["./source/sh/launch.sh"]' sh-audit > "$work/sh-audit-override.log" 2>&1 || { cat "$work/sh-audit-override.log"; exit 1; }
grep -q '^shellcheck <./source/sh/launch.sh>$' "$FAKE_LOG"
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["sh"]' --set 'SH_AUDIT_SOURCES=[]' sh-check sh-fmt > "$work/sh-empty.log" 2>&1 || { cat "$work/sh-empty.log"; exit 1; }
! grep -Eq '^(shellcheck|shfmt)' "$FAKE_LOG"
for tool in shellcheck shfmt; do
  if FAIL_SHELL_TOOL=$tool kame --set 'SDK_MODULES=["sh"]' --set 'SH_AUDIT_SOURCES=["./source/sh/launch.sh"]' sh-check sh-fmt > "$work/sh-failure-$tool.log" 2>&1; then exit 1; fi
done

# Package preparation preserves requirement argv and blocks consumers on failure.
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["py" "js"]' py-prep js-prep > "$work/packages-empty.log" 2>&1 || { cat "$work/packages-empty.log"; exit 1; }
! grep -Eq '^(uv|bun)' "$FAKE_LOG"
kame --set 'SDK_MODULES=["py"]' --set 'USE_PYTHON=["fixture[feature]==1.2.3" "other>=2"]' PYTHON_VERSION=3.13 PYTHON=fixture-python py-test > "$work/python-packages.log" 2>&1 || { cat "$work/python-packages.log"; exit 1; }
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
kame --set 'SDK_MODULES=["py"]' PYTHON_VERSION=3.13 --set 'BANDIT_OPTS=["-ll" "--skip" "B101"]' py-check py-typecheck py-fmt py-audit > "$work/python-tools.log" 2>&1 || { cat "$work/python-tools.log"; exit 1; }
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
  EXPECT_MODE=$mode AWS_SESSION_TOKEN=fixture-token AWS_ACCESS_KEY_ID=fixture-key AWS_SECRET_ACCESS_KEY=fixture-secret kame --set 'SDK_MODULES=["aws"]' AWS_CLI=./aws AWS_AUTH_MODE="$mode" AWS_ACCOUNT=123 AWS_ROLE=Admin AWS_REGION=fixture-region AWS_PROFILE=fixture-profile AWS_PROVIDER_URL=http://fixture.invalid --set 'AWS_SHELL=["bash" "./inspect-aws.sh"]' aws-shell > "$work/aws-$mode.log" 2>&1 || { cat "$work/aws-$mode.log"; exit 1; }
done
kame --set 'SDK_MODULES=["aws"]' AWS_CLI=./aws aws-sso-auth account=123 role=Admin > "$work/aws-auth.log" 2>&1 || { cat "$work/aws-auth.log"; exit 1; }
grep -q '^aws <sso> <login> <--profile> <Admin-123>' "$FAKE_LOG"

# Deploy contract uses a fake Wrangler and refuses undeclared directory members.
: > "$FAKE_LOG"
kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' CLOUDFLARE_WRANGLER=wrangler cloudflare-deploy-pages > "$work/cloudflare.log" 2>&1 || { cat "$work/cloudflare.log"; exit 1; }
grep -q '^wrangler <pages> <deploy> <./out/dist/www>' "$FAKE_LOG"
printf 'stale\n' > out/dist/www/undeclared.txt
: > "$FAKE_LOG"
if kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' CLOUDFLARE_WRANGLER=wrangler cloudflare-deploy-pages > "$work/cloudflare-stale.log" 2>&1; then exit 1; fi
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
kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' --set WWW_BUNDLE=:true CLOUDFLARE_WRANGLER=wrangler cloudflare-deploy-pages > "$work/cloudflare-bundle.log" 2>&1 || { cat "$work/cloudflare-bundle.log"; exit 1; }
: > "$FAKE_LOG"
if kame --set 'SDK_MODULES=["js" "www" "cloudflare"]' --set WWW_BUNDLE=:true JS_BUNDLE_OUTPUT=./out/dist/outside-bundle.js CLOUDFLARE_WRANGLER=wrangler cloudflare-deploy-pages > "$work/cloudflare-outside-bundle.log" 2>&1; then exit 1; fi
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
mkdir -p "$work/local-remotes/owner" "$work/github-consumer"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TEMPLATE_DIR=$work/no-hooks
"$real_git" clone --quiet --bare --no-hardlinks -- "$sdk" "$work/local-remotes/owner/pkg.git"
"$real_git" -C "$work/local-remotes/owner/pkg.git" tag fixture-pin HEAD
pin=$("$real_git" -C "$work/local-remotes/owner/pkg.git" rev-parse HEAD)
older=$("$real_git" -C "$work/local-remotes/owner/pkg.git" rev-parse 'HEAD^')
cd "$work/github-consumer"
bash "$sdk/src/sh/github-install.sh" ./deps ./run "$work/local-remotes" owner/pkg@fixture-pin > "$work/github-real.log" 2>&1 || { cat "$work/github-real.log"; exit 1; }
[[ $("$real_git" -C deps/pkg rev-parse HEAD) == "$pin" ]]
if "$real_git" -C deps/pkg symbolic-ref -q HEAD > /dev/null; then exit 1; fi
printf 'dirty fixture\n' >> deps/pkg/VERSION
printf 'untracked fixture\n' > deps/pkg/untracked.txt
before=$("$real_git" -C deps/pkg status --porcelain --untracked-files=all)
bash "$sdk/src/sh/github-install.sh" ./deps ./run "$work/local-remotes" owner/pkg@fixture-pin > "$work/github-real-repeat.log" 2>&1 || { cat "$work/github-real-repeat.log"; exit 1; }
[[ $("$real_git" -C deps/pkg status --porcelain --untracked-files=all) == "$before" ]]
if bash "$sdk/src/sh/github-install.sh" ./deps ./run "$work/local-remotes" "owner/pkg@$older" > "$work/github-real-mismatch.log" 2>&1; then exit 1; fi
grep -q 'Preserving checkout' "$work/github-real-mismatch.log"
[[ $("$real_git" -C deps/pkg rev-parse HEAD) == "$pin" ]]
[[ $("$real_git" -C deps/pkg status --porcelain --untracked-files=all) == "$before" ]]
if bash "$sdk/src/sh/github-install.sh" ./deps ./run "$work/local-remotes" other/pkg > "$work/github-real-conflict.log" 2>&1; then exit 1; fi
grep -q 'Conflicting repository' "$work/github-real-conflict.log"
mv deps/pkg "$work/github-development"
ln -s "$work/github-development" deps/pkg
bash "$sdk/src/sh/github-install.sh" ./deps ./run "$work/local-remotes" owner/pkg@fixture-pin > "$work/github-real-symlink.log" 2>&1 || { cat "$work/github-real-symlink.log"; exit 1; }
[[ -L deps/pkg && $(cat deps/pkg/untracked.txt) == 'untracked fixture' ]]
if bash "$sdk/src/sh/github-install.sh" ./missing ./run "$work/local-remotes" owner/pkg@missing-revision > "$work/github-real-missing.log" 2>&1; then exit 1; fi
[[ ! -e missing/pkg && -z $(find missing -name '.sdk-clone.*' -print -quit) ]]
"$real_git" -c advice.detachedHead=false clone --quiet -- "$work/local-remotes/owner/pkg.git" "$work/github-nested"
cd "$work/github-nested"
mkdir -p deps/pkg
if bash "$sdk/src/sh/github-install.sh" ./deps ./run "$work/local-remotes" owner/pkg > "$work/github-real-nested.log" 2>&1; then exit 1; fi
grep -q 'not a repository root' "$work/github-real-nested.log"
[[ -z $(find deps/pkg -mindepth 1 -print -quit) ]]

# Execute shipped example sources against disposable roots, never this checkout.
for example in hello-python web terraform; do
  mkdir "$work/example-$example"
  cp -a -- "$sdk/examples/$example/src" "$work/example-$example/src"
done
kame -C "$work/example-hello-python" -f "$sdk/examples/hello-python/Makefile.kmk" SDK_PATH="$sdk" dist > "$work/example-python.log" 2>&1 || { cat "$work/example-python.log"; exit 1; }
[[ $(PYTHONPATH="$work/example-hello-python/dist/lib/py" python3 -B -S -m hello) == 'Hello from sdk.km' ]]
kame -C "$work/example-web" -f "$sdk/examples/web/Makefile.kmk" SDK_PATH="$sdk" build dist run > "$work/example-web.log" 2>&1 || { cat "$work/example-web.log"; exit 1; }
[[ -s "$work/example-web/dist/www/index.html" && -s "$work/example-web/dist/www/lib/js/hello.js" ]]
kame -C "$work/example-terraform" -f "$sdk/examples/terraform/Makefile.kmk" SDK_PATH="$sdk" tf-plan workspace=demo > "$work/example-tf.log" 2>&1 || { cat "$work/example-tf.log"; exit 1; }
cmp "$work/example-terraform/src/tf/main.tf" "$work/example-terraform/run/terraform/demo/main.tf"
printf 'All disposable consumer acceptance checks passed.\n'
