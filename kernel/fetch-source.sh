#!/bin/bash
# Maintainer helper: recreate the r34 kernel source tarball from the private
# Gitea repository. This is NOT part of the public build path.
#
#   FP3_KERNEL_GIT=<url> ./fetch-source.sh
#
# The resulting tarball is what APKBUILD's `source=` expects; after running,
# update the sha512sums entry in APKBUILD (or run `abuild checksum`).
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
SRC=$D/src
: "${FP3_KERNEL_GIT:?set FP3_KERNEL_GIT to the kernel git URL}"
TAG=${FP3_KERNEL_TAG:-fp3-milestone-2026-11-28}

[ -d "$SRC/.git" ] || git clone "$FP3_KERNEL_GIT" "$SRC"
git -C "$SRC" fetch --all --tags -q
git -C "$SRC" checkout -q "$TAG"
git -C "$SRC" archive --format=tar.gz --prefix=linux-7.1.3-rear-1080-rot/ \
    -o "$D/linux-postmarketos-qcom-msm8953-v7.1.3-rear-1080-rot.tar.gz" HEAD
sha512sum "$D/linux-postmarketos-qcom-msm8953-v7.1.3-rear-1080-rot.tar.gz"
