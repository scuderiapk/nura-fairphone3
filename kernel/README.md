# Kernel (r34) — provenance

The image uses `linux-postmarketos-qcom-msm8953` **7.1.3-r34**
(`_tag=7.1.3-rear-1080-rot`).

## Delta over the base tree

`0001-fp3-r34-golden-state-front-rotation-90-VDIG-gpio46-s.patch` contains the
whole delta over `df130e50e7e4`:

- `arch/arm64/boot/dts/qcom/sdm632-fairphone-fp3.dts`
  - front camera rotation 270 → 90 (upright);
  - `cam_vdig_default` on **gpio46** (front sensor rail).
- `drivers/media/i2c/s5kgm1sp.c`
  - remove the 2000x1500 y-binned mode;
  - add a 1920x1080 mode.
- `drivers/media/i2c/s5kgm1sp_regs.h`
  - register values for the 1920x1080 mode.

## Build recipe

- `APKBUILD` — `pkgrel=34`, `url=https://github.com/msm8953-mainline/linux`.
- `config-postmarketos-qcom-msm8953.aarch64` — the kernel config used.
- Source tarball: `linux-postmarketos-qcom-msm8953-v7.1.3-rear-1080-rot.tar.gz`,
  sha512 `f31c3da116eecd97d4bb8bbaea17ca5aa7d5068e6998fde4260ebbe5140f0039a89abe1a153fb4cebdfe288990587393e3134e68e4656fbaf799afd6dbd5127a`.

## Source

The source is public as a GitHub Release asset:

- <https://github.com/scuderiapk/nura-fairphone3/releases/tag/kernel-7.1.3-r34>
- `linux-postmarketos-qcom-msm8953-v7.1.3-rear-1080-rot.tar.gz`
- sha512 `f31c3da116eecd97d4bb8bbaea17ca5aa7d5068e6998fde4260ebbe5140f0039a89abe1a153fb4cebdfe288990587393e3134e68e4656fbaf799afd6dbd5127a`

`scripts/fetch-kernel-source.sh` downloads it and verifies that checksum.
`KERNEL_REBUILD=1 ./scripts/build.sh` calls the fetcher automatically.

The tree is the r34 state (tag `fp3-milestone-2026-11-28`, `d4734538`). Its base
commit `df130e50e7e4` is not currently reachable in the public msm8953-mainline
repository, so this tarball is the authoritative snapshot. `fetch-source.sh`
remains a maintainer helper for recreating the tarball from the original tree.
