#!/bin/bash
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: © 2026 m-creations GmbH
# fetch.sh IN: downloads the packages of the newest release of every
# source repository of packages.txt into IN/<repository>/. Needs gh.
set -euo pipefail
in=${1:?directory}
here=$(dirname "$(readlink -f "$0")")
grep -v '^#' "$here/packages.txt" | while read -r repo _; do
  [ -n "$repo" ] || continue
  mkdir -p "$in/$repo"
  # a repository without a release yet is skipped; assemble.sh reports it
  gh release download --repo "$repo" --pattern '*.deb' --dir "$in/$repo" ||
    echo "no release of $repo" >&2
done
