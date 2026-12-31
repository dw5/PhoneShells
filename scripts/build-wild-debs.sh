#!/bin/bash
# Build Wild OS Mobile's shell and apps as Debian packages, for the `wild` flavor to install.
#   scripts/build-wild-debs.sh        (as root, on arm64 Debian 13: installs build dependencies)
# Writes build/wild-debs.tar. CI runs it in a debian:trixie container.
set -euo pipefail
cd "$(dirname "$0")/.."
commit=53baaea94e7878c29f7b165989f9da66ba758f91
packages="wildos-mobile-branding wild-ui wild-shell wild-keyboard wild-compositor wild-screenrec
    wild-settings wild-files wild-clock wild-photos wild-pim wild-contacts wild-apps wild-store"

export DEBIAN_FRONTEND=noninteractive DEB_BUILD_OPTIONS="nocheck noautodbgsym parallel=$(nproc)"
apt-get update -q
apt-get install -y -q --no-install-recommends git ca-certificates build-essential dpkg-dev debhelper devscripts equivs
src=$(mktemp -d)
git -C "$src" init -q
git -C "$src" fetch -q --depth 1 https://github.com/wildorigins/wildos-mobile "$commit"
git -C "$src" checkout -q FETCH_HEAD
git -C "$src" apply -v "$PWD"/patches/wildos/*.patch

mkdir -p build/wild-debs
rm -f build/wild-debs/*.deb
for package in $packages; do
    echo "== $package"
    cd "$src/packages/$package"
    mk-build-deps -i -r -t 'apt-get -y -q --no-install-recommends' debian/control
    dpkg-buildpackage -b -uc -us
    cd - >/dev/null
done
for package in $packages; do cp "$src/packages/$package"_*.deb build/wild-debs/; done
tar -C build/wild-debs --sort=name --owner=0 --group=0 -cf build/wild-debs.tar .
ls -l build/wild-debs build/wild-debs.tar
