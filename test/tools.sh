# Runs in the container: every tool starts, and dev can't become root.
set -euo pipefail

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

check() {
  local out
  out=$("$@" 2>&1) || fail "$*: $out"
  printf '%-16s %s\n' "$1" "${out%%$'\n'*}"
}

check claude --version # installed by the entrypoint
check go version
check golangci-lint --version
check goreleaser --version
check node --version
check npm --version
check pnpm --version
check bun --version
check bunx --version
check gh --version
check git-lfs --version
check rg --version
check fd --version
check jq --version
check shellcheck --version
check sqlite3 --version
check tmux -V
check python3 --version
check gdb --version
check stress-ng --version
check fusermount3 --version
[ -e /usr/include/sys/acl.h ] || fail "no sys/acl.h, which stress-ng jobs compile against"

[ "$(id -un)" = dev ] || fail "running as $(id -un)"
[ -w /workspace ] || fail "/workspace isn't writable"
! command -v sudo || fail "sudo is installed"
