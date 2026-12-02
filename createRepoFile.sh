#!/bin/bash

set -euo pipefail

# ============================================================
# CONFIGURATION
# ============================================================

RHEL_VERSION=9
REPO_IP="192.168.0.23"
REPO_PORT=8000
REPO_PROTOCOL="http"
ARCH="x86_64"

# Repository paths
REPO_PATH="/repos/RHEL-${RHEL_VERSION}"
GPG_PATH="/repos/gpg-keys"

# Output file
OUTPUT_FILE="./RHEL-${RHEL_VERSION}.repo"

# ============================================================
# ENABLE / DISABLE REPOSITORIES
# 1 = Enabled
# 0 = Disabled
# ============================================================

ENABLE_BASEOS=1
ENABLE_APPSTREAM=1
ENABLE_CODEREADY=1

ENABLE_EPEL=1

ENABLE_REMI=0
ENABLE_REMI_SAFE=0
ENABLE_REMI_MODULAR=0

ENABLE_RPMFUSION_FREE=0
ENABLE_RPMFUSION_NONFREE=0

# ============================================================
# GPG KEY CONFIGURATION
# ============================================================

GPG_CHECK=1
REPO_GPG_CHECK=0

GPG_REDHAT="RPM-GPG-KEY-redhat-release"
GPG_EPEL="RPM-GPG-KEY-EPEL-${RHEL_VERSION}"

GPG_RPMFUSION_FREE="RPM-GPG-KEY-rpmfusion-free-el-${RHEL_VERSION}"
GPG_RPMFUSION_NONFREE="RPM-GPG-KEY-rpmfusion-nonfree-el-${RHEL_VERSION}"

# Adjust these to match the Remi keys on your mirror
case "$RHEL_VERSION" in
    8)  GPG_REMI="RPM-GPG-KEY-remi2018" ;;
    9)  GPG_REMI="RPM-GPG-KEY-remi2021" ;;
    10) GPG_REMI="RPM-GPG-KEY-remi2024" ;;
    *)
        echo "ERROR: Unsupported RHEL version."
        exit 1
        ;;
esac

# ============================================================
# COLORS
# ============================================================

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# ============================================================
# URL CONFIGURATION
# ============================================================

SERVER="${REPO_PROTOCOL}://${REPO_IP}:${REPO_PORT}"
BASE_URL="${SERVER}${REPO_PATH}"
GPG_URL="${SERVER}${GPG_PATH}"

# ============================================================
# FUNCTIONS
# ============================================================

create_repo() {

    local repo_id="$1"
    local repo_name="$2"
    local repo_dir="$3"
    local enabled="$4"
    local gpg_key="$5"

    cat >> "$OUTPUT_FILE" << EOF

[${repo_id}]
name=${repo_name}
baseurl=${BASE_URL}/${repo_dir}/
enabled=${enabled}
gpgcheck=${GPG_CHECK}
repo_gpgcheck=${REPO_GPG_CHECK}
gpgkey=${GPG_URL}/${gpg_key}
metadata_expire=86400
skip_if_unavailable=0
EOF

    if [[ "$enabled" == "1" ]]; then
        echo -e "${GREEN}[ENABLED]${NC}  ${repo_id}"
    else
        echo -e "${YELLOW}[DISABLED]${NC} ${repo_id}"
    fi
}

# ============================================================
# CREATE REPO FILE
# ============================================================

echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN} RHEL ${RHEL_VERSION} Repository Generator${NC}"
echo -e "${CYAN}========================================${NC}"

echo "Repository URL : ${BASE_URL}"
echo "GPG Key URL    : ${GPG_URL}"
echo "Architecture   : ${ARCH}"
echo "Output File    : ${OUTPUT_FILE}"
echo

cat > "$OUTPUT_FILE" << EOF
# ============================================================
# RHEL ${RHEL_VERSION} Local Repository Configuration
# Generated: $(date '+%Y-%m-%d %H:%M:%S')
# Server: ${SERVER}
# Architecture: ${ARCH}
# ============================================================
EOF

# ============================================================
# RED HAT REPOSITORIES
# ============================================================

create_repo \
    "rhel-${RHEL_VERSION}-for-${ARCH}-baseos-rpms" \
    "RHEL ${RHEL_VERSION} - BaseOS" \
    "rhel-${RHEL_VERSION}-for-${ARCH}-baseos-rpms" \
    "$ENABLE_BASEOS" \
    "$GPG_REDHAT"

create_repo \
    "rhel-${RHEL_VERSION}-for-${ARCH}-appstream-rpms" \
    "RHEL ${RHEL_VERSION} - AppStream" \
    "rhel-${RHEL_VERSION}-for-${ARCH}-appstream-rpms" \
    "$ENABLE_APPSTREAM" \
    "$GPG_REDHAT"

create_repo \
    "codeready-builder-for-rhel-${RHEL_VERSION}-${ARCH}-rpms" \
    "RHEL ${RHEL_VERSION} - CodeReady Builder" \
    "codeready-builder-for-rhel-${RHEL_VERSION}-${ARCH}-rpms" \
    "$ENABLE_CODEREADY" \
    "$GPG_REDHAT"

# ============================================================
# EPEL
# ============================================================

create_repo \
    "epel" \
    "Extra Packages for Enterprise Linux ${RHEL_VERSION}" \
    "epel" \
    "$ENABLE_EPEL" \
    "$GPG_EPEL"

# ============================================================
# REMI REPOSITORIES
# ============================================================

create_repo \
    "remi" \
    "Remi Repository for RHEL ${RHEL_VERSION}" \
    "remi" \
    "$ENABLE_REMI" \
    "$GPG_REMI"

create_repo \
    "remi-safe" \
    "Remi Safe Repository for RHEL ${RHEL_VERSION}" \
    "remi-safe" \
    "$ENABLE_REMI_SAFE" \
    "$GPG_REMI"

create_repo \
    "remi-modular" \
    "Remi Modular Repository for RHEL ${RHEL_VERSION}" \
    "remi-modular" \
    "$ENABLE_REMI_MODULAR" \
    "$GPG_REMI"

# ============================================================
# RPM FUSION REPOSITORIES
# ============================================================

create_repo \
    "rpmfusion-free-updates" \
    "RPM Fusion Free for RHEL ${RHEL_VERSION}" \
    "rpmfusion-free-updates" \
    "$ENABLE_RPMFUSION_FREE" \
    "$GPG_RPMFUSION_FREE"

create_repo \
    "rpmfusion-nonfree-updates" \
    "RPM Fusion Nonfree for RHEL ${RHEL_VERSION}" \
    "rpmfusion-nonfree-updates" \
    "$ENABLE_RPMFUSION_NONFREE" \
    "$GPG_RPMFUSION_NONFREE"

# ============================================================
# COMPLETE
# ============================================================

chmod 644 "$OUTPUT_FILE"

echo
echo -e "${GREEN}Repository file successfully created.${NC}"
echo -e "${GREEN}File: ${OUTPUT_FILE}${NC}"
