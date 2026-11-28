# Nura for Fairphone 3

A reproducible build of **Nura** (the postmarketOS project, renamed) for the
Fairphone 3, tuned so the hardware that Nura upstream does not yet drive
properly works: the cameras, the call audio and the sensors.

This repository builds a complete system image on your own computer and flashes
it to the phone. It does not require any files from the machine that made the
original image — everything needed (apart from `pmbootstrap` and the Nura
package mirror) is in this repo or fetched by `scripts/setup.sh`.

**Write-up:** [A Fairphone 3 that finally does what it promised](https://ttlehto.com/p/nura-fairphone-3)
— the story behind this repository, and an honest account of what still does
not work.

> **Scope.** Fairphone 3 / 3+ with the Qualcomm SDM632, the Samsung
> S5KGM1SP rear camera, the S5K4H7YX front camera and the AW8898 audio
> amplifier. Other camera/amplifier variants are not supported. The stock
> `modem`, `vendor` and `persist` partitions must be intact; they are never
> written by this repo.

## What works

Verified on the reference device after a clean flash:

| Area | State |
|------|-------|
| Display / touch | works |
| Wi-Fi, Bluetooth | works |
| Phone calls, SMS, mobile data | works (stock `modem` intact) |
| Audio playback | works (`F3` card, UCM `HiFi`) |
| Call audio (earpiece/mic) | works (`VoiceMMode1`, `fp3-voiced`, `fp3-mic-select`) |
| Rear camera | 4000x3000, plus 1920x1080 mode |
| Front camera | 1440x1080, upright (VDIG / gpio46) |
| Accelerometer, gyroscope, magnetometer, proximity/light | works (`qcom-smgr-*`) |
| Charging / battery reporting | works |

## Quick start

You need a Linux computer, ~40 GB of free disk, an internet connection, and a
Fairphone 3 with an unlocked bootloader.

```sh
# 1. host check, fetch pmbootstrap
./scripts/setup.sh

# 2. build the image (prints IMAGE=...)
./scripts/build.sh

# 3. put the phone in fastboot, then wipe + flash
./scripts/flash.sh <the IMAGE path printed above>

# 4. after it boots, run the acceptance test over USB
./scripts/verify.sh
```

The build takes roughly 10–20 minutes on a recent machine; the flash takes a
few minutes; the first boot a few more.

### Default password

The image is built with the default user `user` and the password **`147147`**.
This is the value passed to `pmbootstrap install --password` by
`scripts/build.sh` (override with `PASSWORD=...`). Change it after the first
boot with `passwd`.

## Documentation

- [`docs/REQUIREMENTS.md`](docs/REQUIREMENTS.md) — host, phone and network
  requirements, and every dependency.
- [`docs/BUILD.md`](docs/BUILD.md) — what the build does, step by step, and
  what each input is.
- [`docs/INSTALL.md`](docs/INSTALL.md) — flashing, first boot, recovery.
- [`docs/VERIFY.md`](docs/VERIFY.md) — the acceptance test and what it checks.
- [`docs/HARDWARE.md`](docs/HARDWARE.md) — the supported hardware variant.
- [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) — common failures.

## Repository layout

```
configs/      pmbootstrap configuration templates
pmaports/     pinned Nura/pmaports edge snapshot (source of the OS packages)
kernel/       the r34 kernel APKBUILD, config and patch (provenance)
artifacts/    the pinned, signed r34 kernel package + sha256
keys/         public key that signed that kernel package
overlay/      FP3 userspace fixes (audio UCM, sensors, camera VDIG, snsregd)
scripts/      setup / build / flash / verify / overlay injection
accept/       on-device acceptance test
```

## What is pinned, and what is not

- **Pinned:** the pmaports snapshot, the kernel package (sha256 in
  `artifacts/SHA256SUMS`), the overlay, and the configuration.
- **Fetched:** `pmbootstrap` (tag `v3.12.1`) and the binary packages from the
  Nura mirror. The mirror is a rolling edge snapshot, so package *versions*
  pulled at build time can move.
- **Kernel source:** the r34 source tarball is published as a GitHub Release
  asset (`kernel-7.1.3-r34`), with its sha512 checked by
  `scripts/fetch-kernel-source.sh`. The default build installs the pinned
  kernel package; set `KERNEL_REBUILD=1` to build the kernel from that public
  source (`docs/BUILD.md`).

## Licence and credits

The build scripts and FP3 overlay are GPL-3.0-or-later. The kernel is
GPL-2.0-only and is derived from the msm8953-mainline tree and Nura/pmaports.
The Sensor Registry daemon is a Python re-implementation of Yassine Oudjana's
`sns-reg` (GPL-3.0-or-later). See `LICENSE` and `NOTICE`.
