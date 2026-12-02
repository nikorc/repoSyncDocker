#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
source ./reposync.conf
version=${1:-$RHEL_VERSION}
case "$version" in 8|9|10) ;; *) echo 'Use RHEL 8, 9 or 10' >&2; exit 1;; esac
mkdir -p "$REPO_ROOT"
podman build --build-arg RHEL_VERSION="$version" -t "rhel-reposync:$version" .
podman run --rm \
  -e ENABLE_EPEL="$ENABLE_EPEL" -e ENABLE_REMI="$ENABLE_REMI" \
  -e ENABLE_RPMFUSION_FREE="$ENABLE_RPMFUSION_FREE" \
  -e ENABLE_RPMFUSION_NONFREE="$ENABLE_RPMFUSION_NONFREE" \
  -v "$REPO_ROOT:/repo:Z" "rhel-reposync:$version"
