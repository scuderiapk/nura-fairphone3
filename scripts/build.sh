#!/bin/bash
# Build the Nura image for the Fairphone 3.
#
#   ./scripts/setup.sh         # once: host check + fetch pmbootstrap
#   WORK=$HOME/nura-fp3 ./scripts/build.sh
#
# Supported path (default): assemble the OS image from the pinned pmaports
# snapshot, the pinned kernel package, and the userspace overlay.
# Optional: KERNEL_REBUILD=1 rebuilds the kernel from source. The pinned
# source tarball is fetched from the project's GitHub release and verified
# (see kernel/README.md).
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK:-$HOME/nura-fp3}
PMBOOTSTRAP=${PMBOOTSTRAP:-$WORK/pmbootstrap}
EDGE_APORTS=${EDGE_APORTS:-$WORK/pmaports-edge}
EDGE_WORK=${EDGE_WORK:-$WORK/edge}
QCOM_APORTS=${QCOM_APORTS:-$WORK/pmaports-v26.06}
QCOM_WORK=${QCOM_WORK:-$WORK/v26.06}

DEVICE=qcom-msm8953
KERNEL=linux-postmarketos-qcom-msm8953
KREL=7.1.3-r34
KSRC_TARBALL=$KERNEL-v7.1.3-rear-1080-rot.tar.gz
PASSWORD=${PASSWORD:-147147}
JOBS=${JOBS:-$(nproc)}
KERNEL_REBUILD=${KERNEL_REBUILD:-0}

PMBIN=(python3 "$PMBOOTSTRAP/pmbootstrap.py")

log() { printf '\n== %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
need_sudo() { command -v sudo >/dev/null || die "sudo is required"; sudo -v; }

render_cfg() { # <aports> <work> <template> <out>
    sed -e "s|@APORTS@|$1|g" -e "s|@WORK@|$2|g" -e "s|@JOBS@|$JOBS|g" "$3" > "$4"
}

[ -f "$PMBOOTSTRAP/pmbootstrap.py" ] || die "pmbootstrap not found at $PMBOOTSTRAP (run scripts/setup.sh)"
[ -f "$REPO/pmaports/pmaports-main.tar.gz" ] || die "missing pmaports/pmaports-main.tar.gz"
need_sudo

EDGE_CFG=$WORK/edge.cfg
QCOM_CFG=$WORK/qcom.cfg

# --------------------------------------------------------------------------
log "1/7 edge pmaports"
mkdir -p "$EDGE_APORTS"
if [ ! -f "$EDGE_APORTS/pmaports.cfg" ]; then
    tar -xzf "$REPO/pmaports/pmaports-main.tar.gz" -C "$EDGE_APORTS" --strip-components=1
    (
        cd "$EDGE_APORTS"
        git init -q
        git remote add origin https://gitlab.nura.eco/nura/pmaports 2>/dev/null || true
        git remote add postmarketos https://gitlab.postmarketos.org/postMarketOS/pmaports.git 2>/dev/null || true
        git add -A
        git -c user.name=nura -c user.email=nura@local commit -qm "pinned edge snapshot"
        git branch postmarketos/main 2>/dev/null || true
    )
fi
grep -q '^channel=edge' "$EDGE_APORTS/pmaports.cfg" || die "unexpected pmaports channel in $EDGE_APORTS"

# --------------------------------------------------------------------------
log "2/7 kernel package ($KREL)"
if [ "$KERNEL_REBUILD" = 1 ]; then
    "$REPO/scripts/fetch-kernel-source.sh"
    [ -f "$REPO/kernel/$KSRC_TARBALL" ] || die "missing kernel/$KSRC_TARBALL after fetch"
    [ -d "$QCOM_APORTS" ] || git clone --depth 1 -b v26.06 \
        https://gitlab.postmarketos.org/postMarketOS/pmaports.git "$QCOM_APORTS"
    mkdir -p "$QCOM_APORTS/device/community/$KERNEL"
    cp "$REPO/kernel/APKBUILD" "$REPO/kernel/config-postmarketos-qcom-msm8953.aarch64" "$REPO/kernel/$KSRC_TARBALL" \
       "$QCOM_APORTS/device/community/$KERNEL/"
    render_cfg "$QCOM_APORTS" "$QCOM_WORK" "$REPO/configs/pmbootstrap_qcom.cfg.in" "$QCOM_CFG"
    "${PMBIN[@]}" -y -c "$QCOM_CFG" build --force "$KERNEL"
    APK=$QCOM_WORK/packages/v26.06/aarch64/$KERNEL-$KREL.apk
    [ -f "$APK" ] || die "kernel build did not produce $APK"
else
    APK=$REPO/artifacts/$KERNEL-$KREL.apk
    [ -f "$APK" ] || die "missing $APK"
    ( cd "$REPO" && sha256sum -c artifacts/SHA256SUMS >/dev/null ) || die "kernel package checksum mismatch"
fi

# --------------------------------------------------------------------------
log "3/7 pmbootstrap config"
render_cfg "$EDGE_APORTS" "$EDGE_WORK" "$REPO/configs/pmbootstrap_edge.cfg.in" "$EDGE_CFG"

# --------------------------------------------------------------------------
log "4/7 bootstrap edge work tree + native chroot"
mkdir -p "$EDGE_WORK"
[ -f "$EDGE_WORK/version" ] || printf 8 > "$EDGE_WORK/version"
[ -f "$EDGE_WORK/channels.cfg" ] || cp "$EDGE_APORTS/channels.cfg" "$EDGE_WORK/channels.cfg"
[ -f "$EDGE_WORK/workdir.cfg" ] || printf '[chroot-init-dates]\n\n[chroot-channels]\n' > "$EDGE_WORK/workdir.cfg"
# Creates chroot_native and mounts $EDGE_WORK/packages at /mnt/pmbootstrap/packages.
"${PMBIN[@]}" -c "$EDGE_CFG" chroot -- true
sudo chroot "$EDGE_WORK/chroot_native" /bin/sh -c "apk add --no-cache abuild >/dev/null"
sudo chroot "$EDGE_WORK/chroot_native" su pmos -c \
    'ls ~/.abuild/*.rsa >/dev/null 2>&1 || abuild-keygen -a -n >/dev/null'

# --------------------------------------------------------------------------
log "5/7 seed + sign the local edge package repo"
PKGDIR=$EDGE_WORK/packages/edge/aarch64
PKGMNT=$EDGE_WORK/chroot_native/mnt/pmbootstrap/packages
sudo mkdir -p "$PKGDIR"
sudo cp -f "$APK" "$PKGDIR/"
sudo chown -R 12345:12345 "$EDGE_WORK/packages/edge"
# apk must trust (a) the pinned kernel package and (b) our index signing key.
sudo cp -f "$REPO"/keys/*.pub "$EDGE_WORK/config_apk_keys/"
PRIV=$(sudo find "$EDGE_WORK/config_abuild" -maxdepth 1 -name '*.rsa' | head -1)
[ -n "$PRIV" ] || die "no abuild signing key generated"
sudo cp -f "$PRIV.pub" "$EDGE_WORK/config_apk_keys/"
# A fresh chroot has ~/.abuild as a symlink to the mounted abuild-config, so
# the key is already visible. A reused chroot may have a real ~/.abuild; copy
# the key in so abuild-sign finds it either way.
ABUILD=$EDGE_WORK/chroot_native/home/pmos/.abuild
if [ ! -L "$ABUILD" ]; then
    sudo mkdir -p "$ABUILD"
    sudo cp -f "$PRIV" "$ABUILD/"
    sudo chown -R 12345:12345 "$ABUILD"
fi

BOUND=0
if ! grep -q " $PKGMNT " /proc/mounts; then
    sudo mount --bind "$EDGE_WORK/packages" "$PKGMNT"
    BOUND=1
fi
INNER=/mnt/pmbootstrap/packages/edge/aarch64
sudo chroot "$EDGE_WORK/chroot_native" /bin/sh -c \
    "cd $INNER && rm -f APKINDEX.tar.gz_ && apk index --output APKINDEX.tar.gz_ --description nura-edge *.apk"
sudo chown 12345:12345 "$PKGDIR/APKINDEX.tar.gz_"
KEY=/home/pmos/.abuild/$(basename "$PRIV")
sudo chroot "$EDGE_WORK/chroot_native" su pmos -c \
    "cd $INNER && abuild-sign -k $KEY APKINDEX.tar.gz_ && mv APKINDEX.tar.gz_ APKINDEX.tar.gz"
[ "$BOUND" = 0 ] || sudo umount "$PKGMNT"

# --------------------------------------------------------------------------
log "6/7 install the image"
"${PMBIN[@]}" -y -c "$EDGE_CFG" install --password "$PASSWORD" --add "$KERNEL=$KREL"
IMG=$EDGE_WORK/chroot_native/home/pmos/rootfs/$DEVICE.img
[ -f "$IMG" ] || die "install did not produce $IMG"

# --------------------------------------------------------------------------
log "7/7 inject userspace overlay"
"$REPO/scripts/inject-overlay.sh" "$IMG" "$REPO/overlay"

printf '\nIMAGE=%s\n' "$IMG"
printf 'Flash it with: %s/scripts/flash.sh %s\n' "$REPO" "$IMG"
