# Build

## One command

```sh
./scripts/setup.sh     # host check + fetch pmbootstrap v3.12.1
./scripts/build.sh     # build, prints IMAGE=/...
```

Environment overrides (all optional):

| Variable | Default | Meaning |
|----------|---------|---------|
| `WORK` | `~/nura-fp3` | root for pmbootstrap, aports and chroots |
| `PMBOOTSTRAP` | `$WORK/pmbootstrap` | pmbootstrap checkout |
| `EDGE_APORTS` | `$WORK/pmaports-edge` | Nura/pmaports edge tree |
| `EDGE_WORK` | `$WORK/edge` | pmbootstrap work tree for the image |
| `PASSWORD` | `147147` | login password baked into the image |
| `JOBS` | `nproc` | parallel build jobs |
| `KERNEL_REBUILD` | `0` | `1` rebuilds the kernel from the published source |

## What the build actually does

`scripts/build.sh` performs seven steps:

1. **Unpack the pinned pmaports edge snapshot** into `EDGE_APORTS`, make it a
   git repository (pmbootstrap requires a git tree and a
   `postmarketos/main` branch) and verify `channel=edge`.
2. **Select the kernel package.** By default it uses
   `artifacts/linux-postmarketos-qcom-msm8953-7.1.3-r34.apk`, checks its
   sha256 against `artifacts/SHA256SUMS`, and trusts it because
   `keys/pmos@local-6b0aad54.rsa.pub` is copied into the chroot keyring.
3. **Render `configs/pmbootstrap_edge.cfg.in`** with the real paths.
4. **Bootstrap the pmbootstrap work tree and native chroot.** A fresh work
   tree only needs three small marker files (`version` = 8, `channels.cfg`
   copied from the aports, `workdir.cfg`); `pmbootstrap chroot -- true` then
   creates `chroot_native` and mounts the package directory. `abuild` is
   installed inside it and a local signing key is generated once.
5. **Seed the local edge package repository**: copy the kernel package in,
   run `apk index`, sign `APKINDEX.tar.gz` with the local key, and make the
   chroot trust both that key and the kernel package's key.
6. **Install the image** with
   `pmbootstrap install --password "$PASSWORD" --add linux-...=7.1.3-r34`.
   Result: `$EDGE_WORK/chroot_native/home/pmos/rootfs/qcom-msm8953.img`
   (about 3.2 GB, 4096-aligned).
7. **Inject the userspace overlay** with `scripts/inject-overlay.sh`:
   audio UCM profiles and daemons, sensor udev rules and module list, the
   camera VDIG service/timer, and the Sensor Registry daemon (`snsregd` +
   `qrtrconst`), which is what makes the SSC sensors enumerate.

## Why the overlay is needed

The upstream edge image boots but leaves out four Fairphone-specific pieces
that are not (yet) in Nura/pmaports:

- **Sensors.** The ADSP advertises the sensors, but the Sensor Registry
  service is never published, so `smgr`/`sns_smgr` bind no IIO devices.
  `snsregd` answers the registry requests; without it only the two PMIC ADCs
  appear. This is the difference between "no sensors" and a working phone.
- **Call audio.** The mainline `q6voiced` path does not bring up the
  `VoiceMMode1` PCM for this amplifier; `fp3-voiced` + the UCM profiles do.
- **Camera VDIG.** The front sensor's MCLK/VDIG rail is `gpio46`; the
  `fp3-vdig` timer drives it high at boot.
- **UCM card name.** The kernel names the card `F3`, while the UCM profile is
  named `Fairphone_3`; the overlay installs the profile where `alsaucm -c
  Fairphone_3` finds it.

## Manual build (equivalent to the script)

```sh
WORK=$HOME/nura-fp3
mkdir -p "$WORK/pmaports-edge"
tar -xzf pmaports/pmaports-main.tar.gz -C "$WORK/pmaports-edge" --strip-components=1
( cd "$WORK/pmaports-edge"
  git init -q && git add -A
  git -c user.name=nura -c user.email=nura@local commit -qm snapshot
  git branch postmarketos/main )

sed -e "s|@APORTS@|$WORK/pmaports-edge|g" \
    -e "s|@WORK@|$WORK/edge|g" \
    -e "s|@JOBS@|$(nproc)|g" \
    configs/pmbootstrap_edge.cfg.in > "$WORK/edge.cfg"

mkdir -p "$WORK/edge"
printf 8 > "$WORK/edge/version"
cp "$WORK/pmaports-edge/channels.cfg" "$WORK/edge/channels.cfg"
printf '[chroot-init-dates]\n\n[chroot-channels]\n' > "$WORK/edge/workdir.cfg"

python3 "$WORK/pmbootstrap/pmbootstrap.py" -c "$WORK/edge.cfg" chroot -- true
sudo chroot "$WORK/edge/chroot_native" sh -c 'apk add --no-cache abuild'
sudo chroot "$WORK/edge/chroot_native" su pmos -c 'abuild-keygen -a -n'

mkdir -p "$WORK/edge/packages/edge/aarch64"
cp artifacts/linux-postmarketos-qcom-msm8953-7.1.3-r34.apk "$WORK/edge/packages/edge/aarch64/"
sudo chown -R 12345:12345 "$WORK/edge/packages/edge"
cp keys/*.pub "$WORK/edge/config_apk_keys/"
cp "$WORK/edge/config_abuild"/*.rsa.pub "$WORK/edge/config_apk_keys/"

D=/mnt/pmbootstrap/packages/edge/aarch64
sudo chroot "$WORK/edge/chroot_native" sh -c \
  "cd $D && apk index --output APKINDEX.tar.gz_ --description nura-edge *.apk"
sudo chown 12345:12345 "$WORK/edge/packages/edge/aarch64/APKINDEX.tar.gz_"
KEY=/home/pmos/.abuild/$(basename "$(ls "$WORK/edge/config_abuild"/*.rsa | head -1)")
sudo chroot "$WORK/edge/chroot_native" su pmos -c \
  "cd $D && abuild-sign -k $KEY APKINDEX.tar.gz_ && mv APKINDEX.tar.gz_ APKINDEX.tar.gz"

python3 "$WORK/pmbootstrap/pmbootstrap.py" -y -c "$WORK/edge.cfg" install \
  --password 147147 --add linux-postmarketos-qcom-msm8953=7.1.3-r34
./scripts/inject-overlay.sh \
  "$WORK/edge/chroot_native/home/pmos/rootfs/qcom-msm8953.img" overlay
```

## Kernel: provenance and rebuild

The kernel is `7.1.3-r34` (`_tag=7.1.3-rear-1080-rot`). Its delta over the
base tree is three files:

- `sdm632-fairphone-fp3.dts` — front-camera rotation 90 and the
  `cam_vdig_default` pin (gpio46);
- `s5kgm1sp.c` — drop the 2000x1500 y-binned mode, add 1920x1080;
- `s5kgm1sp_regs.h` — registers for that mode.

`kernel/0001-*.patch` is that delta; `kernel/APKBUILD` and
`kernel/config-postmarketos-qcom-msm8953.aarch64` are the recipe.

The source tarball is published as a GitHub Release asset:

- release: <https://github.com/scuderiapk/nura-fairphone3/releases/tag/kernel-7.1.3-r34>
- file: `linux-postmarketos-qcom-msm8953-v7.1.3-rear-1080-rot.tar.gz`
- sha512: `f31c3da116eecd97d4bb8bbaea17ca5aa7d5068e6998fde4260ebbe5140f0039a89abe1a153fb4cebdfe288990587393e3134e68e4656fbaf799afd6dbd5127a`

The base commit named in the patch (`df130e50e7e4`) is not currently reachable
in the public msm8953-mainline repository, so the tarball is the authoritative
source snapshot. `KERNEL_REBUILD=1` fetches it with
`scripts/fetch-kernel-source.sh` (which verifies the sha512 above), then:

```sh
KERNEL_REBUILD=1 ./scripts/build.sh
```

This clones a stable (`v26.06`) pmaports tree if needed, builds the kernel there
(its `abuild` 2.x handles the source correctly, unlike edge's `abuild` 3.x), and
uses the freshly built package for the image.

## Reproducibility notes

- The pmaports edge snapshot and the kernel package are pinned. The overlay
  and configs are in the repo.
- Binary packages come from `mirror.nura.eco`, which is a rolling edge
  snapshot; rebuilds at different times can pick up different versions. The
  set that was verified is the one recorded in `docs/VERIFIED.md`.
- The build is not bit-for-bit reproducible: apk package timestamps and the
  generated signing key differ per run.
