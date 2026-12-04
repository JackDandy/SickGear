#!/bin/bash
# Start test of a built SickGear snap, as snapd would run it: the core24 base of the snap's architecture as the
# container root, the snap at /snap/sickgear/current, the app command and environment of meta/snap.yaml.
# Not a snap install: confinement and the install hook do not run.
# Usage: start-test.sh <snap file> <docker platform> <library triplet> <store arch>
set -eu
snap=$1; platform=$2; triplet=$3; arch=$4
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
[ -s core24.snap ] || UBUNTU_STORE_ARCH=$arch snap download core24 --basename=core24 >/dev/null
sudo unsquashfs -n -d "$work/core24" core24.snap >/dev/null
sudo tar -C "$work/core24" -c . | docker import --platform "$platform" - "core24-test:$arch" >/dev/null
sudo unsquashfs -n -d "$work/snap" "$snap" >/dev/null
docker run --rm --platform "$platform" -e TRIPLET="$triplet" -v "$work/snap:/snap/sickgear/current:ro" \
  -v "$here/start-inner.sh:/start-inner.sh:ro" "core24-test:$arch" /bin/bash /start-inner.sh
