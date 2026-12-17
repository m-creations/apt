<!--
SPDX-FileCopyrightText: © 2026 m-creations GmbH
SPDX-License-Identifier: MIT
-->

# apt repository of m-creations GmbH

Builds and publishes the Debian and Ubuntu packages of our open-source
projects at `https://apt.m-creations.net`: suites `bookworm`, `trixie`,
`noble` and `resolute`, architectures amd64 and arm64.

## Using it

```sh
install -d /etc/apt/keyrings
curl -fsSL -o /etc/apt/keyrings/m-creations.gpg https://apt.m-creations.net/m-creations.gpg
cat > /etc/apt/sources.list.d/m-creations.sources <<EOF
Types: deb
URIs: https://apt.m-creations.net
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: main
Signed-By: /etc/apt/keyrings/m-creations.gpg
EOF
apt-get update
```

The key has the fingerprint
`CEC2 70AC A078 F7BD CFEF  7E31 21A7 7575 F231 E65C`; `m-creations.asc`
is a copy of it. The packages `postgresql-<major>-binary-jsonb` need
the repository of apt.postgresql.org as well.

## How it works

- A source repository builds its packages with the reusable workflow
  `.github/workflows/build-deb.yml`, which runs `build-deb.sh` in a
  container of every suite, and attaches them to the release of its
  tag.
- `.github/workflows/publish.yml` downloads the packages of the newest
  release of every repository in `packages.txt` (`fetch.sh`), builds
  the signed repository with reprepro (`assemble.sh`) and deploys it.
  It keeps no state: every run builds the whole repository.
- `packages.txt` names the repositories and, for each, the binary
  packages that are published.

`Dockerfile.local` and `Dockerfile.assemble` run the same scripts on a
developer's machine.

## Licence

MIT; see `LICENSES/MIT.txt`.
