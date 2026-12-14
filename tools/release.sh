#!/usr/bin/env bash
# Publish a stable release: write a signed pointer to one exact AouateOS commit.
#   ./tools/release.sh <version> <commit|main>
# Run it on YOUR machine, inside a clone of this repository, with your signing
# key available to gpg (set AOUATEOS_SIGN_KEY to its fingerprint if you have several).
# Machines on the "stable" channel install only commits named in a pointer
# that verifies against the update key built into AouateOS.
set -euo pipefail
SRC=https://github.com/Aouate3-Dev/AouateOS.git
ver=${1:?usage: release.sh <version> <commit|main>}
ref=${2:?usage: release.sh <version> <commit|main>}
cd "$(dirname "$0")/.."
if [ "$ref" = main ]; then
    ref=$(git ls-remote "$SRC" refs/heads/main | awk 'NR==1{print $1}')
fi
[[ $ref =~ ^[0-9a-f]{40}$ ]] || { echo "need a full 40-character commit id (or 'main')" >&2; exit 1; }
old=0; [ -f channels/stable ] && old=$(sed -n 's/^serial=//p' channels/stable)
serial=$((old + 1))
printf 'version=%s\ncommit=%s\nserial=%s\n' "$ver" "$ref" "$serial" > channels/stable
rm -f channels/stable.sig
key=(); [ -n "${AOUATEOS_SIGN_KEY:-}" ] && key=(--local-user "$AOUATEOS_SIGN_KEY")
gpg --detach-sign "${key[@]}" -o channels/stable.sig channels/stable
echo "Release $ver (#$serial) -> ${ref:0:12}"
git add channels/stable channels/stable.sig
git commit -q -m "Release $ver (#$serial): ${ref:0:12}"
git push origin HEAD
