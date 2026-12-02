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
if [[ "$ENABLE_EPEL" == "1" ]]; then

    echo "=== Configuring EPEL ${V} ==="

    dnf install -y \
        "https://dl.fedoraproject.org/pub/epel/epel-release-latest-${V}.noarch.rpm"

    rpm --import "/etc/pki/rpm-gpg/RPM-GPG-KEY-EPEL-${V}"

    repos+=("epel")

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

# ============================================================
# IMPORT AND EXPORT REQUIRED GPG KEYS
# ============================================================

GPG_DIR="/etc/pki/rpm-gpg"
GPG_DEST="/repo/gpg-keys"

mkdir -p "$GPG_DEST"

import_key() {

    local key="$1"

    if [[ ! -f "${GPG_DIR}/${key}" ]]; then
        echo "ERROR: GPG key not found: ${key}" >&2
        exit 1
    fi

    echo "Importing: ${key}"

    if ! rpm --import "${GPG_DIR}/${key}"; then
        echo "ERROR: Failed to import ${key}" >&2
        exit 1
    fi

    cp -L "${GPG_DIR}/${key}" "${GPG_DEST}/${key}"
    chmod 644 "${GPG_DEST}/${key}"

}

echo "=== Importing Repository GPG Keys ==="

# Red Hat
import_key "RPM-GPG-KEY-redhat-release"

# EPEL
if [[ "${ENABLE_EPEL:-0}" == "1" ]]; then
    import_key "RPM-GPG-KEY-EPEL-${V}"
fi

# Remi
if [[ "${ENABLE_REMI:-0}" == "1" ]]; then

    case "$V" in
        8)  REMI_KEY="RPM-GPG-KEY-remi2018" ;;
        9)  REMI_KEY="RPM-GPG-KEY-remi2021" ;;
        10) REMI_KEY="RPM-GPG-KEY-remi2024" ;;
        *)
            echo "ERROR: Unsupported RHEL version: $V"
            exit 1
            ;;
    esac

    import_key "$REMI_KEY"

fi

# RPM Fusion Free
if [[ "${ENABLE_RPMFUSION_FREE:-0}" == "1" ]]; then
    import_key "RPM-GPG-KEY-rpmfusion-free-el-${V}"
fi

# RPM Fusion Nonfree
if [[ "${ENABLE_RPMFUSION_NONFREE:-0}" == "1" ]]; then
    import_key "RPM-GPG-KEY-rpmfusion-nonfree-el-${V}"
fi

echo "=== Installed GPG Keys ==="

rpm -qa 'gpg-pubkey*'

echo "=== GPG Key Import Complete ==="

# ============================================================
# EXPORT GPG KEYS
# ============================================================

GPG_DEST="/repo/gpg-keys"

mkdir -p "$GPG_DEST"

for key in /etc/pki/rpm-gpg/RPM-GPG-KEY-*; do

    [[ -f "$key" ]] || continue

    cp -L "$key" "$GPG_DEST/"

done

chmod 755 "$GPG_DEST"
chmod 644 "$GPG_DEST"/RPM-GPG-KEY-*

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
