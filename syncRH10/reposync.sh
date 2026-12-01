#!/usr/bin/env bash
set -euo pipefail
V=${RHEL_VERSION:-9}
case "$V" in 8|9|10) ;; *) exit 1;; esac
ARCH=$(uname -m)
DEST="/repo/RHEL-$V"
mkdir -p "$DEST/gpg-keys"
exec 9>"$DEST/.sync.lock"
flock -n 9 || { echo 'Another sync is running'; exit 1; }
base="rhel-$V-for-$ARCH-baseos-rpms"
app="rhel-$V-for-$ARCH-appstream-rpms"
crb="codeready-builder-for-rhel-$V-$ARCH-rpms"
repos=("$base" "$app" "$crb")
dnf --releasever="$V" repolist --all
install_release() {
  dnf -y --releasever="$V" --disablerepo='*' \
    --enablerepo="$base" --enablerepo="$app" --enablerepo="$crb" install "$1"
}
if [[ ${ENABLE_EPEL:-0} == 1 || ${ENABLE_REMI:-0} == 1 || ${ENABLE_RPMFUSION_FREE:-0} == 1 || ${ENABLE_RPMFUSION_NONFREE:-0} == 1 ]]; then
  install_release "https://dl.fedoraproject.org/pub/epel/epel-release-latest-$V.noarch.rpm"
  repos+=(epel)
fi
if [[ ${ENABLE_REMI:-0} == 1 ]]; then
  install_release "https://rpms.remirepo.net/enterprise/remi-release-$V.rpm"
  repos+=(remi-safe remi)
  [[ $V != 8 && $V != 9 ]] || repos+=(remi-modular)
fi
if [[ ${ENABLE_RPMFUSION_FREE:-0} == 1 || ${ENABLE_RPMFUSION_NONFREE:-0} == 1 ]]; then
  install_release "https://mirrors.rpmfusion.org/free/el/rpmfusion-free-release-$V.noarch.rpm"
  repos+=(rpmfusion-free-updates)
fi
if [[ ${ENABLE_RPMFUSION_NONFREE:-0} == 1 ]]; then
  install_release "https://mirrors.rpmfusion.org/nonfree/el/rpmfusion-nonfree-release-$V.noarch.rpm"
  repos+=(rpmfusion-nonfree-updates)
fi
for repo in "${repos[@]}"; do

    echo "=== Syncing $repo ==="

    if ! dnf --releasever="$V" \
        reposync \
        --repoid="$repo" \
        --download-path="$DEST" \
        --newest-only \
        --delete \
        --download-metadata \
        --gpgcheck; then

        echo "ERROR: Failed to sync $repo" >&2
        exit 1
    fi

    echo "=== Updating metadata for $repo ==="

    createrepo_c \
        --update \
        --keep-all-metadata \
        "$DEST/$repo"

done
cp -a /etc/pki/rpm-gpg/. "$DEST/gpg-keys/"
echo "Sync complete: $DEST"
