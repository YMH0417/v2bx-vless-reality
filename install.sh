#!/usr/bin/env bash
set -euo pipefail

# Clean V2bX installer & optional XrayR -> V2bX migrator
# Usage:
#   sudo bash install.sh                    # Fresh install (V2bX v0.4.0)
#   sudo bash install.sh --migrate-xrayr    # Stop/disable XrayR (keeps /etc/XrayR backup) and switch to V2bX
#   V2BX_VERSION=v0.4.0 sudo bash install.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
V2BX_VERSION="${V2BX_VERSION:-v0.4.0}"
MIGRATE_XRAYR=false

for arg in "$@"; do
  case "${arg}" in
    --migrate-xrayr) MIGRATE_XRAYR=true ;;
    *) echo "Unknown argument: ${arg}"; exit 1 ;;
  esac
done

if [ "${EUID}" -ne 0 ]; then
  echo "Please run as root (sudo bash install.sh)."
  exit 1
fi

ARCH_RAW="$(uname -m)"
case "${ARCH_RAW}" in
  x86_64|amd64) ARCH="64" ;;
  aarch64|arm64) ARCH="arm64-v8a" ;;
  *) echo "Unsupported architecture: ${ARCH_RAW}"; exit 1 ;;
esac

export DEBIAN_FRONTEND=noninteractive
command -v curl >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq curl)
command -v unzip >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq unzip)

ZIP_URL="https://github.com/wyx2685/V2bX/releases/download/${V2BX_VERSION}/V2bX-linux-${ARCH}.zip"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "==> Downloading V2bX ${V2BX_VERSION} (${ARCH})..."
curl -fsSL -o "${TMP_DIR}/V2bX.zip" "${ZIP_URL}"
unzip -qo "${TMP_DIR}/V2bX.zip" -d "${TMP_DIR}/pkg"

mkdir -p /usr/local/V2bX /etc/V2bX
cp "${TMP_DIR}/pkg/V2bX" /usr/local/V2bX/V2bX
chmod +x /usr/local/V2bX/V2bX

for dat in geoip.dat geosite.dat; do
  if [ -f "${TMP_DIR}/pkg/${dat}" ]; then
    cp "${TMP_DIR}/pkg/${dat}" "/etc/V2bX/${dat}"
  fi
done

# Install clean routing / outbound / DNS files (never overwriting existing config.json)
cp "${SCRIPT_DIR}/config/route.json" /etc/V2bX/route.json
cp "${SCRIPT_DIR}/config/custom_outbound.json" /etc/V2bX/custom_outbound.json
cp "${SCRIPT_DIR}/config/dns.json" /etc/V2bX/dns.json

if [ ! -f /etc/V2bX/config.json ]; then
  cp "${SCRIPT_DIR}/config/config.example.json" /etc/V2bX/config.json
  echo "==> Created /etc/V2bX/config.json from template. Edit ApiHost, ApiKey, and NodeID before starting!"
  CREATED_NEW_CFG=true
else
  CREATED_NEW_CFG=false
fi

cp "${SCRIPT_DIR}/systemd/V2bX.service" /etc/systemd/system/V2bX.service
systemctl daemon-reload

if [ "${MIGRATE_XRAYR}" = true ]; then
  echo "==> Stopping and disabling XrayR (preserving /etc/XrayR as backup)..."
  systemctl stop XrayR 2>/dev/null || true
  systemctl disable XrayR 2>/dev/null || true
fi

systemctl enable V2bX

if [ "${CREATED_NEW_CFG}" = false ]; then
  systemctl restart V2bX
  sleep 3
  echo "==> V2bX status: $(systemctl is-active V2bX)"
  journalctl -u V2bX -n 15 --no-pager
else
  echo ""
  echo "Next steps:"
  echo "  1. Edit /etc/V2bX/config.json (set ApiHost, ApiKey, NodeID)"
  echo "  2. Run: sudo systemctl start V2bX && sudo journalctl -u V2bX -f"
fi
