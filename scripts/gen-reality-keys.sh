#!/usr/bin/env bash
set -euo pipefail

# Generate a fresh Reality X25519 keypair + 8-char hex ShortId.
# Prefers local V2bX / xray binary; falls back to openssl x25519 when unavailable.

SHORT_ID="$(openssl rand -hex 4)"

if command -v xray >/dev/null 2>&1; then
  echo "==> Generating Reality X25519 keypair via xray:"
  xray x25519
elif [ -x /usr/local/V2bX/V2bX ] && /usr/local/V2bX/V2bX x25519 >/dev/null 2>&1; then
  echo "==> Generating Reality X25519 keypair via V2bX:"
  /usr/local/V2bX/V2bX x25519
else
  echo "==> Generating Reality X25519 keypair via openssl (URL-safe base64, no padding):"
  PEM="$(openssl genpkey -algorithm X25519 2>/dev/null)"
  PRIV="$(printf '%s\n' "${PEM}" | openssl pkey -outform DER 2>/dev/null | tail -c 32 | base64 | tr '+/' '-_' | tr -d '=\n')"
  PUB="$(printf '%s\n' "${PEM}" | openssl pkey -pubout -outform DER 2>/dev/null | tail -c 32 | base64 | tr '+/' '-_' | tr -d '=\n')"
  echo "Private key: ${PRIV}"
  echo "Public key:  ${PUB}"
fi

echo "Short ID:    ${SHORT_ID}"
