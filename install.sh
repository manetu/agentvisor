#!/bin/sh
#
#  Copyright © 2026 Manetu Inc. All rights reserved.
#
# AgentVisor CLI installer
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/manetu/agentvisor/main/install.sh | sh
#
# Environment variables:
#   AGENTVISOR_VERSION      Version to install (default: latest release)
#   AGENTVISOR_INSTALL_DIR  Installation directory (default: /usr/local/bin)
#   AGENTVISOR_NO_VERIFY    Set to 1 to skip SHA256 checksum verification

set -eu

GITHUB_REPO="manetu/agentvisor"
BINARY_NAME="agentvisor"
INSTALL_DIR="${AGENTVISOR_INSTALL_DIR:-/usr/local/bin}"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

check_tool() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Error: '$1' is required but not found. Please install it and try again." >&2
        exit 1
    fi
}

# Compute SHA256 of a file; prints empty string if no tool is available.
compute_sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        echo ""
    fi
}

# ---------------------------------------------------------------------------
# Prerequisites
# ---------------------------------------------------------------------------

check_tool curl
check_tool tar

# ---------------------------------------------------------------------------
# Detect OS and architecture
# ---------------------------------------------------------------------------

case "$(uname -s)" in
    Linux)  OS="linux" ;;
    Darwin) OS="darwin" ;;
    *)
        echo "Error: Unsupported operating system: $(uname -s)" >&2
        exit 1
        ;;
esac

case "$(uname -m)" in
    x86_64)         ARCH="amd64" ;;
    aarch64|arm64)  ARCH="arm64" ;;
    *)
        echo "Error: Unsupported architecture: $(uname -m)" >&2
        exit 1
        ;;
esac

# ---------------------------------------------------------------------------
# Resolve version
# ---------------------------------------------------------------------------

if [ -n "${AGENTVISOR_VERSION:-}" ]; then
    VERSION="${AGENTVISOR_VERSION#v}"
else
    echo "Detecting latest version..."
    LATEST_URL="$(curl -fsSL -o /dev/null -w "%{url_effective}" \
        "https://github.com/${GITHUB_REPO}/releases/latest")"
    VERSION="${LATEST_URL##*/}"
    VERSION="${VERSION#v}"
fi

echo "Installing AgentVisor CLI v${VERSION} (${OS}/${ARCH})..."

# ---------------------------------------------------------------------------
# Temp directory with cleanup
# ---------------------------------------------------------------------------

TMP_DIR=""
cleanup() {
    if [ -n "${TMP_DIR}" ]; then
        rm -rf "${TMP_DIR}"
    fi
}
trap cleanup EXIT
trap 'cleanup; exit 1' INT TERM

TMP_DIR="$(mktemp -d)"

# ---------------------------------------------------------------------------
# Download archive
# ---------------------------------------------------------------------------

ARCHIVE="${BINARY_NAME}-${OS}-${ARCH}-v${VERSION}.tar.gz"
CHECKSUMS="checksums.txt"
BASE_URL="https://github.com/${GITHUB_REPO}/releases/download/v${VERSION}"

echo "Downloading ${ARCHIVE}..."
curl -fsSL -o "${TMP_DIR}/${ARCHIVE}" "${BASE_URL}/${ARCHIVE}"

# ---------------------------------------------------------------------------
# Verify checksum
# ---------------------------------------------------------------------------

if [ "${AGENTVISOR_NO_VERIFY:-0}" = "1" ]; then
    echo "Warning: Skipping checksum verification (AGENTVISOR_NO_VERIFY=1)."
else
    ACTUAL="$(compute_sha256 "${TMP_DIR}/${ARCHIVE}")"
    if [ -z "${ACTUAL}" ]; then
        echo "Warning: No SHA256 tool found (sha256sum or shasum). Skipping verification."
    else
        echo "Downloading checksums..."
        curl -fsSL -o "${TMP_DIR}/${CHECKSUMS}" "${BASE_URL}/${CHECKSUMS}"

        EXPECTED="$(grep -F "${ARCHIVE}" "${TMP_DIR}/${CHECKSUMS}" | awk '{print $1}')"
        if [ -z "${EXPECTED}" ]; then
            echo "Error: Checksum for ${ARCHIVE} not found in checksums file." >&2
            exit 1
        fi

        if [ "${ACTUAL}" != "${EXPECTED}" ]; then
            echo "Error: Checksum mismatch for ${ARCHIVE}." >&2
            echo "  Expected: ${EXPECTED}" >&2
            echo "  Actual:   ${ACTUAL}" >&2
            exit 1
        fi
        echo "Checksum verified."
    fi
fi

# ---------------------------------------------------------------------------
# Extract and install
# ---------------------------------------------------------------------------

echo "Extracting ${BINARY_NAME}..."
tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${TMP_DIR}" "${BINARY_NAME}"
chmod +x "${TMP_DIR}/${BINARY_NAME}"

if [ -w "${INSTALL_DIR}" ]; then
    mv "${TMP_DIR}/${BINARY_NAME}" "${INSTALL_DIR}/${BINARY_NAME}"
else
    echo "Installing to ${INSTALL_DIR} (requires sudo)..."
    sudo mv "${TMP_DIR}/${BINARY_NAME}" "${INSTALL_DIR}/${BINARY_NAME}"
fi

# ---------------------------------------------------------------------------
# Done
# ---------------------------------------------------------------------------

echo ""
echo "AgentVisor CLI v${VERSION} installed to ${INSTALL_DIR}/${BINARY_NAME}"

case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
        echo ""
        echo "Warning: ${INSTALL_DIR} is not in your PATH."
        echo "Add the following to your shell profile (~/.bashrc, ~/.zshrc, etc.):"
        echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
        ;;
esac

echo ""
echo "NOTE: AgentVisor binaries require a valid Manetu license key to run."
echo "Contact Manetu at https://manetu.com/agentvisor for licensing information."
echo ""
echo "Next steps:"
echo "  agentvisor --help"
echo "  agentvisor template create chatbot-agent"
