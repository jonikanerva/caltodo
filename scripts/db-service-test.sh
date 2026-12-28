#!/usr/bin/env bash
# Test of the container tool check of scripts/db.sh with stubs of `container`
# and `docker` on PATH. No real container starts, and the real tools get no
# call.
#
# This file is the same in caltodo, mastofeed, and spot-price.
#
# 1. A running service: no start.
# 2. A stopped service: the script starts it with
#    `container system start --enable-kernel-install`, without a question,
#    and goes on.
# 3. A service that a sandbox blocks: no start, and the failure names the
#    sandbox.
# 4. A start that fails: the failure shows the output of the start.
# 5. Without `container`: the script uses Docker.
# 6. A Docker that does not answer: the failure shows its output.
# 7. No container tool: the failure names both tools.
#
# Each case runs for `setup` and for `require_container`, the check of every
# other command.
set -euo pipefail

SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
DB_ENV="$(sed -n 's/^DB_ENV=//p' "$SCRIPTS/db-project.sh")"
image_var="${DB_ENV}_PG_IMAGE"
export "$image_var=${!image_var:-postgres:18}"

if [ "${1:-}" = require ]; then
  # shellcheck source=scripts/db.sh
  . "$SCRIPTS/db.sh"
  require_container
  echo "require_container passed" >&2
  exit 0
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/db-service-test.XXXXXX")"
trap 'rm -r -f "$work"' EXIT
mkdir "$work/bin"
log="$work/calls.log"
out="$work/out.log"

# The stub `container`. STUB_SERVICE is the state of the service: `running`,
# `stopped` until a `system start` (the stub then writes STUB_STARTED),
# `blocked` by a sandbox, or `broken` (the start fails).
cat >"$work/bin/container" <<'STUB'
#!/bin/sh
echo "container $*" >>"$STUB_LOG"
case $1 in
  --version) echo "container CLI version 1.0.0 (build: release)" ;;
  system)
    case ${STUB_SERVICE:-running} in
      blocked)
        echo "Error: The operation couldn’t be completed. Operation not permitted" >&2
        exit 1
        ;;
      stopped | broken)
        if [ "$2" = start ]; then
          # A start that reads an answer would get it from here.
          if read -r _; then echo "stub: the start got an answer" >&2; exit 1; fi
          [ "$STUB_SERVICE" = stopped ] || { echo "stub: no kernel" >&2; exit 1; }
          : >"$STUB_STARTED"
          exit 0
        fi
        [ -e "$STUB_STARTED" ] || { echo "Error: the service is not running" >&2; exit 1; }
        ;;
    esac
    ;;
esac
exit 0
STUB
# The stub `docker`. STUB_SERVICE is `running` or `broken`.
mkdir "$work/docker" "$work/tools"
cat >"$work/docker/docker" <<'STUB'
#!/bin/sh
echo "docker $*" >>"$STUB_LOG"
[ "$STUB_SERVICE" = running ] || { echo "stub: no daemon" >&2; exit 1; }
[ "$1" != version ] || echo 29.0.0
STUB
chmod +x "$work/bin/container" "$work/docker/docker"
# The PATH of the cases without `container`: only the tools of the script, so
# that an installed `container` stays out of sight.
for tool in bash cut dirname env git sed shasum; do
  ln -s "$(command -v "$tool")" "$work/tools/$tool"
done

failed=0
fail() {
  echo "db-service-test: FAIL: $*" >&2
  cat "$out" >&2
  failed=1
}

# $1 = setup | require, $2 = state of the service, $3 = PATH; the status of
# the run.
run() {
  : >"$log"
  rm -f "$work/started"
  local command=("$SCRIPTS/db.sh" setup)
  [ "$1" = setup ] || command=("$0" require)
  # Standard input has text: a start that waits for an answer fails the stub.
  PATH="${3:-$work/bin:$PATH}" STUB_LOG="$log" STUB_SERVICE="$2" STUB_STARTED="$work/started" \
    "${command[@]}" >"$out" 2>&1 <<<"y"
}

for entry in setup require; do
  case "$entry" in
    setup) passed='image ready' ;;
    *) passed='require_container passed' ;;
  esac

  run "$entry" running || fail "$entry, running service: the command failed"
  if grep -q 'system start' "$log"; then fail "$entry, running service: the script started it"; fi

  run "$entry" stopped || fail "$entry, stopped service: the command failed"
  grep -q '^container system start --enable-kernel-install$' "$log" ||
    fail "$entry, stopped service: no start without a question"
  grep -q "$passed" "$out" || fail "$entry, stopped service: the command did not continue after the start"

  if run "$entry" blocked; then fail "$entry, blocked service: the command passed"; fi
  if grep -q 'system start' "$log"; then fail "$entry, blocked service: the script tried a start"; fi
  grep -q 'sandbox blocks' "$out" || fail "$entry, blocked service: the failure does not name the sandbox"
  if grep -q "$passed" "$out"; then fail "$entry, blocked service: the command continued"; fi

  if run "$entry" broken; then fail "$entry, failed start: the command passed"; fi
  grep -q "start --enable-kernel-install' failed: stub: no kernel" "$out" ||
    fail "$entry, failed start: the failure does not show the output of the start"
  if grep -q 'sandbox blocks' "$out"; then fail "$entry, failed start: the failure names the sandbox"; fi

  run "$entry" running "$work/docker:$work/tools" || fail "$entry, Docker: the command failed"
  grep -q '^docker version' "$log" || fail "$entry, Docker: the script did not use Docker"
  grep -q "$passed" "$out" || fail "$entry, Docker: the command did not continue"

  if run "$entry" broken "$work/docker:$work/tools"; then fail "$entry, broken Docker: the command passed"; fi
  grep -q 'Docker does not answer: stub: no daemon' "$out" ||
    fail "$entry, broken Docker: the failure does not show its output"

  if run "$entry" running "$work/tools"; then fail "$entry, no tool: the command passed"; fi
  grep -q 'Apple container.*Docker' "$out" || fail "$entry, no tool: the failure does not name both tools"
done

[ "$failed" = 0 ] || exit 1
echo "db-service-test: 14 cases passed"
