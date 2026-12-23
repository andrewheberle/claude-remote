# Runs in the container, with compose.fuse.yaml: dev can mount, read and unmount.
set -euo pipefail

# renovate: datasource=go depName=github.com/hanwen/go-fuse/v2
GO_FUSE_VERSION=v2.12.1

cd "$(mktemp -d)"
mkdir mnt
GOBIN=$PWD go install "github.com/hanwen/go-fuse/v2/example/hello@$GO_FUSE_VERSION"
./hello mnt &
for _ in $(seq 50); do
  [ -e mnt/file.txt ] && break
  sleep 0.1
done
[ "$(cat mnt/file.txt)" = file.txt ]
fusermount3 -u mnt
wait
echo "Mounted, read and unmounted as $(id -un)"
