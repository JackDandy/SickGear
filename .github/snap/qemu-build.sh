#!/bin/bash
# Builds the SickGear snap of release $TAG up to prime inside an emulated Ubuntu 24.04 container, with the snapcraft
# tools from /cache/tools.tar, and copies the prime tree to /out/prime. /snap/core24/current holds the core24
# dpkg.list, so snapcraft leaves out the stage packages the base already has.
set -eux
export DEBIAN_FRONTEND=noninteractive
start=$(date +%s)
apt-get -q update
apt-get -q -y install git python3 python3-venv python3-dev python3-apt build-essential libffi-dev libssl-dev \
  libxml2-dev libxslt1-dev libyaml-dev pkg-config squashfs-tools sudo >/dev/null
# a SickGear requirement without a riscv64 wheel may need Rust for its source build, see qemu-tools.sh
if [ riscv64 = "$(uname -m)" ]; then
  apt-get -q -y install rustc-1.89 cargo-1.89 >/dev/null
  ln -sf /usr/bin/rustc-1.89 /usr/local/bin/rustc
  ln -sf /usr/bin/cargo-1.89 /usr/local/bin/cargo
fi
tar xf /cache/tools.tar -C /
ldconfig
# the part scriptlets call craftctl, which pip puts in the venv
export PATH="/opt/snapcraft/bin:$PATH"
python -c "import apt, pygit2; print('pygit2', pygit2.__version__, 'libgit2', pygit2.LIBGIT2_VERSION)"
snapcraft --version

git clone -q --depth 1 --branch "$TAG" https://github.com/SickGear/SickGear.git /src
# a release made before the core24 snap folder was on main takes the snap folder of dev
if ! grep -q '^base: core24' /src/snap/snapcraft.yaml; then
  echo "the release has the old snap folder, using the one of dev"
  git clone -q --depth 1 --branch dev https://github.com/SickGear/SickGear.git /dev-src
  rm -rf /src/snap && cp -R /dev-src/snap /src/snap
fi
head -1 /src/CHANGES.md
cd /src
snapcraft prime --destructive-mode --verbosity=brief
cp -a /src/prime /out/prime
echo "*** prime ready after $(( $(date +%s) - start )) s"
