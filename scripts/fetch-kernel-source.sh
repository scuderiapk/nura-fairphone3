#!/bin/bash
# Fetch the pinned r34 kernel source tarball and verify its checksum.
#
# The tarball is the GPL-2.0 corresponding source for the kernel package in
# artifacts/. It is published as a GitHub Release asset.
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
KERNEL=linux-postmarketos-qcom-msm8953
TAG=7.1.3-rear-1080-rot
TARBALL=${KERNEL}-v${TAG}.tar.gz
SHA512=f31c3da116eecd97d4bb8bbaea17ca5aa7d5068e6998fde4260ebbe5140f0039a89abe1a153fb4cebdfe288990587393e3134e68e4656fbaf799afd6dbd5127a
URL=${KERNEL_SOURCE_URL:-https://github.com/scuderiapk/nura-fairphone3/releases/download/kernel-7.1.3-r34/$TARBALL}
OUT=${1:-$REPO/kernel/$TARBALL}

if [ -f "$OUT" ] && printf '%s  %s\n' "$SHA512" "$OUT" | sha512sum -c --status -; then
    printf 'kernel source present and verified: %s\n' "$OUT"
    exit 0
fi

mkdir -p "$(dirname "$OUT")"
printf 'downloading %s\n' "$URL" >&2
curl -fL --retry 3 --retry-delay 2 -o "$OUT.part" "$URL"
printf '%s  %s\n' "$SHA512" "$OUT.part" | sha512sum -c -
mv "$OUT.part" "$OUT"
printf 'kernel source ready: %s\n' "$OUT"
