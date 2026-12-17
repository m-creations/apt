#!/bin/bash
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: © 2026 m-creations GmbH
# build-deb.sh SOURCE_DIR OUT_DIR
# Builds the binary packages of the Debian source tree SOURCE_DIR for
# the distribution this runs in and puts them into OUT_DIR. Meant for a
# fresh debian:<codename> or ubuntu:<codename> container, run as root;
# the build itself runs as an unprivileged user.
#
#   PGDG=1        enable the PostgreSQL apt repository first
#   APT_URL=...   enable our apt repository first (with APT_KEY, a file)
#   NOCHECK=1     skip the tests of the package
#   VERSION=X.Y.Z upstream version, when the changelog does not carry it
set -euo pipefail

src=$(readlink -f "${1:?source directory}")
out=$(readlink -f "${2:?output directory}")
export DEBIAN_FRONTEND=noninteractive
codename=$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release)

apt-get update -q
apt-get install -yq --no-install-recommends \
  build-essential devscripts equivs fakeroot ca-certificates

if [ -n "${PGDG:-}" ]; then
  apt-get install -yq --no-install-recommends postgresql-common
  /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y
fi
if [ -n "${APT_URL:-}" ]; then
  install -D -m 0644 "${APT_KEY:?key file of the repository}" \
    /etc/apt/keyrings/build.gpg
  cat > /etc/apt/sources.list.d/build.sources <<EOF
Types: deb
URIs: $APT_URL
Suites: $codename
Components: main
Signed-By: /etc/apt/keyrings/build.gpg
EOF
  apt-get update -q
fi

useradd -m builder 2>/dev/null || true
work=$(mktemp -d)
cp -a "$src" "$work/source"
cd "$work/source"

# one package per PostgreSQL major the distribution offers
if [ -e debian/pgversions ]; then
  apt-get install -yq --no-install-recommends postgresql-server-dev-all
  pg_buildext updatecontrol
fi
mk-build-deps -ir -t 'apt-get -yq --no-install-recommends' debian/control
rm -f ./*build-deps*

export DEBEMAIL=${DEBEMAIL:-information@m-creations.com}
export DEBFULLNAME=${DEBFULLNAME:-m-creations GmbH}
# A release tag gives X.Y-1~<codename>1, any other version gets
# ~<codename>+1 appended (h2o, SBCL): reprepro keeps one pool for all suites.
# VERSION (a release tag) replaces the upstream version of the changelog;
# X.Y.Z-rcN sorts before X.Y.Z as X.Y.Z~rcN.
if [ -n "${VERSION:-}" ]; then
  dch --newversion "${VERSION/-rc/~rc}-1~${codename}1" --distribution "$codename" \
    --force-distribution --force-bad-version "Release $VERSION for $codename."
else
  dch --local "~$codename+" --distribution "$codename" --force-distribution \
    "Build for $codename."
fi
chown -R builder: "$work"
profiles=${NOCHECK:+nocheck}
su builder -c "cd '$work/source' && DEB_BUILD_OPTIONS='${profiles}' \
  dpkg-buildpackage -us -uc -b ${profiles:+-P$profiles}"

mkdir -p "$out"
cp "$work"/*.deb "$out"/
ls -l "$out"
