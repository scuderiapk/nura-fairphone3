# Requirements

## Host computer

- **Linux x86_64.** The build uses loop devices, `mount`, and chroots, so a
  normal Linux install (or a VM with nested virtualisation) is required.
- **~40 GB free disk** (pmbootstrap native chroot, package cache, a ~3.2 GB
  image, and the rootfs it is built from).
- **8 GB RAM** recommended; 4 GB works.
- **Internet access** to the Nura package mirror and to the pmbootstrap git
  remote.

Host packages (names on Debian/Ubuntu; adjust for your distro):

| Need | Package |
|------|---------|
| git | `git` |
| python 3.10+ | `python3` |
| tar, gzip | `tar` |
| sha256sum | `coreutils` |
| losetup, mountpoint | `util-linux` |
| mount/umount | `mount` |
| sudo | `sudo` |
| fastboot (flashing only) | `android-tools` / `android-sdk-platform-tools` |
| ssh/scp (verification only) | `openssh-client` |

`./scripts/setup.sh` checks these and fetches the only external build tool,
[`pmbootstrap`](https://gitlab.postmarketos.org/postMarketOS/pmbootstrap) at
tag `v3.12.1`, into `~/nura-fp3/pmbootstrap`.

## Phone

- Fairphone 3 or 3+ with the supported camera/amplifier variant (see
  `HARDWARE.md`).
- **Unlocked bootloader.**
- The stock `modem`, `vendor` and `persist` partitions must still be present.
  They are *not* written by this repo, but the build assumes them: the modem
  firmware and the sensor calibration live there.
- A USB data cable. (Charge-only cables will not work.)

## Network services used

- `https://mirror.nura.eco/postmarketos/` — binary packages (configured in
  `configs/pmbootstrap_edge.cfg.in`).
- `https://gitlab.postmarketos.org/...` — `pmbootstrap`, and pmaports only if
  you rebuild the kernel.

## Disk layout on the phone

The Fairphone 3 keeps Nura inside the `userdata` partition as a loop image
with two sub-partitions (`/boot`, ext2, and `/`, ext4). The `userdata`
partition is 52,335,451,648 bytes — deliberately **not** a multiple of 4096 —
which is why the image is flashed as a sparse image and why
`fastboot -w`'s attempt to `mke2fs` the raw partition fails harmlessly.
