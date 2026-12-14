#!/usr/bin/env bash
# Publish a stable release: write a signed pointer to one exact AouateOS commit.
#   AOUATEOS_SIGN_KEY=/path/to/private-key.pem ./tools/release.sh <version> <commit|main>
# Run it on YOUR machine, inside a clone of this repository. The private key
# never leaves your machine. Machines on the "stable" channel install only
# commits named in a pointer that verifies against the public key built into
# AouateOS (/etc/aouateos/update-key.pem).
set -euo pipefail
SRC=https://github.com/Aouate3-Dev/AouateOS.git
ver=${1:?usage: release.sh <version> <commit|main>}
ref=${2:?usage: release.sh <version> <commit|main>}
key=${AOUATEOS_SIGN_KEY:?set AOUATEOS_SIGN_KEY to the path of your private key (PEM)}
cd "$(dirname "$0")/.."
if [ "$ref" = main ]; then
    ref=$(git ls-remote "$SRC" refs/heads/main | awk 'NR==1{print $1}')
fi
[[ $ref =~ ^[0-9a-f]{40}$ ]] || { echo "need a full 40-character commit id (or 'main')" >&2; exit 1; }
old=0; [ -f channels/stable ] && old=$(sed -n 's/^serial=//p' channels/stable)
serial=$((old + 1))
printf 'version=%s\ncommit=%s\nserial=%s\n' "$ver" "$ref" "$serial" > channels/stable
openssl dgst -sha256 -sign "$key" -out channels/stable.sig channels/stable
# Check the signature against the key published in AouateOS before pushing.
pub=$(mktemp); trap 'rm -f "$pub"' EXIT
openssl pkey -in "$key" -pubout -out "$pub"
openssl dgst -sha256 -verify "$pub" -signature channels/stable.sig channels/stable >/dev/null
if command -v curl >/dev/null; then
    live=$(curl -fsSL https://raw.githubusercontent.com/Aouate3-Dev/AouateOS/main/packaging/aouateos-base/etc/aouateos/update-key.pem || true)
    if [ -n "$live" ] && [ "$live" != "$(cat "$pub")" ]; then
        echo "WARNING: this private key does not match the public key in the AouateOS repository." >&2
        echo "Machines will reject this release. Not pushing." >&2
        git checkout -q channels/stable channels/stable.sig 2>/dev/null || true
        exit 1
    fi
fi
echo "Release $ver (#$serial) -> ${ref:0:12}"
git add channels/stable channels/stable.sig
git commit -q -m "Release $ver (#$serial): ${ref:0:12}"
git push origin HEAD
