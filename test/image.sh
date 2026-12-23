#!/usr/bin/env bash
# Tests a built image through the repo's own compose files, so their settings
# are tested too. Usage: test/image.sh IMAGE
set -euo pipefail

export IMAGE=${1:?usage: test/image.sh IMAGE}
# A project and volumes of its own, whatever .env says, so that a run on a
# machine with a real claude-remote leaves its home volume alone
export WORKSPACE=workspace
unset COMPOSE_FILE COMPOSE_PROFILES
cd "$(dirname "$0")/.."

compose=(docker compose -p "claude-remote-test-$$" -f compose.yaml)
fuse=("${compose[@]}" -f compose.fuse.yaml)
trap '"${compose[@]}" down --volumes --remove-orphans >/dev/null 2>&1' EXIT

run() { # name, then the compose command
  local name=$1
  shift
  echo "== $name"
  "$@" run --rm -T --pull never -v "$PWD/test:/test:ro" claude bash "/test/$name.sh"
}

run tools "${compose[@]}"
run browser "${compose[@]}"
run fuse "${fuse[@]}"
echo "All passed"
