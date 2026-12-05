#!/bin/bash
# Builds snapcraft 9.2.2 into /opt/snapcraft inside an emulated Ubuntu 24.04 container and saves it with the libgit2
# it needs to /cache/tools.tar. snapd cannot run under QEMU, so snapcraft comes from pip.
set -eux
export DEBIAN_FRONTEND=noninteractive
start=$(date +%s)
apt-get -q update
apt-get -q -y install git python3 python3-venv python3-pip python3-dev python3-apt build-essential \
  libffi-dev libssl-dev libxml2-dev libxslt1-dev libyaml-dev pkg-config cmake zlib1g-dev curl >/dev/null
# PyPI has no riscv64 wheels for some snapcraft needs (cryptography, ...) and rustup has no riscv64 toolchain for
# their source builds, so they are built with Ubuntu's Rust
if [ riscv64 = "$(uname -m)" ]; then
  apt-get -q -y install rustc-1.89 cargo-1.89 >/dev/null
  ln -sf /usr/bin/rustc-1.89 /usr/local/bin/rustc
  ln -sf /usr/bin/cargo-1.89 /usr/local/bin/cargo
  rustc --version
fi

# snapcraft 9.2.2 needs pygit2 1.18, which needs libgit2 1.9; Ubuntu 24.04 has 1.7, and the ppc64le pygit2 wheel misses
# its bundled libssl, so libgit2 and pygit2 are built from source
curl -sL https://github.com/libgit2/libgit2/archive/refs/tags/v1.9.1.tar.gz | tar xz -C /tmp
cmake -S /tmp/libgit2-1.9.1 -B /tmp/libgit2-build -DCMAKE_INSTALL_PREFIX=/usr/local -DBUILD_TESTS=OFF \
  -DBUILD_CLI=OFF -DUSE_SSH=OFF >/dev/null
cmake --build /tmp/libgit2-build -j "$(nproc)" >/dev/null
cmake --install /tmp/libgit2-build >/dev/null
echo "*** libgit2 ready after $(( $(date +%s) - start )) s"

# craft-parts reads stage packages through python-apt, which comes from Ubuntu, not pip
python3 -m venv --system-site-packages /opt/snapcraft
/opt/snapcraft/bin/pip install -q --upgrade pip wheel
LIBGIT2=/usr/local /opt/snapcraft/bin/pip install -q --no-binary pygit2 "pygit2>=1.18.2,<1.19.0"
/opt/snapcraft/bin/pip install -q "snapcraft @ git+https://github.com/canonical/snapcraft@9.2.2"
tar cf /cache/tools.tar /opt/snapcraft /usr/local/lib /usr/local/include
echo "*** tools ready after $(( $(date +%s) - start )) s"
