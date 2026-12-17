#!/bin/bash
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: © 2026 m-creations GmbH
# assemble.sh IN SITE: builds the signed apt repository SITE from the
# packages under IN/<owner>/<repository>/. Only packages named in
# packages.txt are taken. The suite of a package is the codename in its
# version (X-1~<codename>1). Needs reprepro and a secret key in gpg.
set -euo pipefail
in=${1:?directory with the packages}
site=${2:?directory of the repository}
here=$(dirname "$(readlink -f "$0")")

rm -rf "$site"; mkdir -p "$site/conf"
cp "$here/conf/distributions" "$site/conf/"
codenames=$(sed -n 's/^Codename: //p' "$here/conf/distributions")

count=0
# a repository without packages leaves an empty directory
shopt -s nullglob
while read -r repo rest; do
  # the patterns are shell patterns for package names, not for files
  read -ra patterns <<< "$rest"
  [ -d "$in/$repo" ] || { echo "no packages of $repo" >&2; continue; }
  for deb in "$in/$repo"/*.deb; do
    name=$(dpkg-deb -f "$deb" Package)
    version=$(dpkg-deb -f "$deb" Version)
    wanted=
    for p in "${patterns[@]}"; do
      # shellcheck disable=SC2254
      case $name in $p) wanted=1 ;; esac
    done
    [ -n "$wanted" ] || continue
    suite=
    for c in $codenames; do
      case $version in *"~$c"*) suite=$c ;; esac
    done
    [ -n "$suite" ] || { echo "$deb: no codename in $version" >&2; exit 1; }
    reprepro -b "$site" includedeb "$suite" "$deb"
    count=$((count + 1))
  done
done < <(grep -v '^#' "$here/packages.txt" | grep .)

[ "$count" -gt 0 ] || { echo "nothing to publish" >&2; exit 1; }
gpg --export > "$site/m-creations.gpg"
gpg --export --armor > "$site/m-creations.asc"
rm -rf "$site/conf" "$site/db"
echo "$count packages"
